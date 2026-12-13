import { Hono } from 'hono';
import { cors } from 'hono/cors';

import {
  extractBearerToken,
  hashPassword,
  SessionPayload,
  signSessionToken,
  verifyPassword,
  verifySessionToken,
} from './auth';

type WorkerEnv = Env & {
  SESSION_SECRET?: string;
};

type AppEnv = {
  Bindings: WorkerEnv;
  Variables: {
    session: SessionPayload | null;
  };
};

interface UserRow {
  id: string;
  full_name: string;
  email: string;
  password_hash: string;
  role: 'customer' | 'admin';
  customer_tag: string | null;
}

const app = new Hono<AppEnv>();

function getSigningSecret(env: WorkerEnv): string {
  if (env.SESSION_SECRET && env.SESSION_SECRET.length >= 16) {
    return env.SESSION_SECRET;
  }
  if (env.APP_ENV === 'development') {
    return 'mmr-local-dev-only-session-key-change-via-wrangler-secret';
  }
  throw new Error('SESSION_SECRET Wrangler secret must be configured in production.');
}

app.use(
  '/api/*',
  cors({
    origin: '*',
    allowMethods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
    allowHeaders: ['Content-Type', 'Authorization', 'X-File-Name'],
  }),
);

// Structured JSON logger middleware
app.use('/api/*', async (c, next) => {
  const startedAt = Date.now();
  await next();
  console.log(
    JSON.stringify({
      event: 'http_request',
      method: c.req.method,
      path: c.req.path,
      status: c.res.status,
      durationMs: Date.now() - startedAt,
    }),
  );
});

// Optional Bearer token verification attached to request context
app.use('/api/*', async (c, next) => {
  const token = extractBearerToken(c.req.header('authorization'));
  if (token) {
    const payload = await verifySessionToken(token, getSigningSecret(c.env));
    c.set('session', payload);
  } else {
    c.set('session', null);
  }
  await next();
});

app.get('/api/health', (c) => {
  return c.json({
    ok: true,
    service: 'mmr-printing-api',
    location: c.env.STUDIO_LOCATION,
    env: c.env.APP_ENV,
  });
});

// ---------------------------------------------------------------------------
// Auth: Sign In, Sign Up, and Session Restore (/api/auth/me)
// ---------------------------------------------------------------------------
app.post('/api/auth/sign-in', async (c) => {
  const body = await c.req.json<{ email?: string; password?: string }>();
  const email = (body.email ?? '').trim().toLowerCase();
  const password = body.password ?? '';

  if (!email) {
    return c.json({ error: 'Email is required.' }, 400);
  }

  const user = await c.env.DB.prepare(
    'SELECT id, full_name, email, password_hash, role, customer_tag FROM users WHERE lower(email) = ?',
  )
    .bind(email)
    .first<UserRow>();

  if (!user) {
    return c.json(
      { error: 'Account not found. Try signing up or using michael@example.com.' },
      401,
    );
  }

  const valid = await verifyPassword(
    password,
    user.password_hash,
    c.env.APP_ENV === 'development',
  );
  if (!valid) {
    return c.json({ error: 'Invalid email or password.' }, 401);
  }

  const token = await signSessionToken(
    {
      sub: user.id,
      email: user.email,
      fullName: user.full_name,
      role: user.role,
      customerTag: user.customer_tag ?? 'Customer',
    },
    getSigningSecret(c.env),
  );

  return c.json({
    token,
    user: {
      id: user.id,
      full_name: user.full_name,
      email: user.email,
      role: user.role,
      customer_tag: user.customer_tag ?? 'Customer',
    },
  });
});

app.post('/api/auth/sign-up', async (c) => {
  const body = await c.req.json<{
    fullName?: string;
    email?: string;
    password?: string;
  }>();
  const fullName = (body.fullName ?? '').trim();
  const email = (body.email ?? '').trim().toLowerCase();
  const password = body.password ?? '';

  if (!fullName || !email || password.length < 6) {
    return c.json(
      { error: 'Full name, valid email, and password (6+ chars) are required.' },
      400,
    );
  }

  const id = `usr_${crypto.randomUUID().slice(0, 8)}`;
  const passwordHash = await hashPassword(password);

  try {
    await c.env.DB.prepare(
      'INSERT INTO users (id, full_name, email, password_hash, role, customer_tag) VALUES (?, ?, ?, ?, ?, ?)',
    )
      .bind(id, fullName, email, passwordHash, 'customer', 'New customer')
      .run();
  } catch {
    return c.json({ error: 'An account with this email already exists.' }, 409);
  }

  const token = await signSessionToken(
    {
      sub: id,
      email,
      fullName,
      role: 'customer',
      customerTag: 'New customer',
    },
    getSigningSecret(c.env),
  );

  return c.json(
    {
      token,
      user: {
        id,
        full_name: fullName,
        email,
        role: 'customer',
        customer_tag: 'New customer',
      },
    },
    201,
  );
});

app.get('/api/auth/me', (c) => {
  const session = c.get('session');
  if (!session) {
    return c.json({ error: 'Not authenticated.' }, 401);
  }
  return c.json({
    user: {
      id: session.sub,
      full_name: session.fullName,
      email: session.email,
      role: session.role,
      customer_tag: session.customerTag,
    },
  });
});

// ---------------------------------------------------------------------------
// Single-Call Bootstrap Hydration (Shop + Designs + Orders + Messages)
// ---------------------------------------------------------------------------
app.get('/api/bootstrap', async (c) => {
  const session = c.get('session');
  const userId = session?.sub ?? c.req.query('userId') ?? 'usr_michael';

  const [shopRes, designsRes, ordersRes, messagesRes] = await c.env.DB.batch([
    c.env.DB.prepare(
      'SELECT * FROM shop_products WHERE is_live = 1 ORDER BY created_at DESC',
    ),
    c.env.DB.prepare(
      'SELECT * FROM saved_designs WHERE user_id = ? ORDER BY created_at DESC',
    ).bind(userId),
    c.env.DB.prepare('SELECT * FROM orders ORDER BY updated_at DESC'),
    c.env.DB.prepare('SELECT * FROM order_messages ORDER BY created_at ASC'),
  ]);

  return c.json({
    user: session
      ? {
          id: session.sub,
          full_name: session.fullName,
          email: session.email,
          role: session.role,
          customer_tag: session.customerTag,
        }
      : null,
    shopProducts: shopRes.results,
    designs: designsRes.results,
    orders: ordersRes.results,
    messages: messagesRes.results,
  });
});

// ---------------------------------------------------------------------------
// Ready-Made Shop Catalog & Checkout
// ---------------------------------------------------------------------------
app.get('/api/shop/products', async (c) => {
  const service = c.req.query('service');
  const category = c.req.query('category');
  const query = c.req.query('q');

  const clauses = ['is_live = 1'];
  const binds: unknown[] = [];

  if (service && service !== 'all') {
    clauses.push('service_type = ?');
    binds.push(service);
  }
  if (category && category !== 'All designs') {
    clauses.push('category = ?');
    binds.push(category);
  }
  if (query && query.trim().length > 0) {
    clauses.push(
      '(lower(title) LIKE ? OR lower(category) LIKE ? OR lower(material_spec) LIKE ?)',
    );
    const pattern = `%${query.trim().toLowerCase()}%`;
    binds.push(pattern, pattern, pattern);
  }

  const sql = `SELECT * FROM shop_products WHERE ${clauses.join(' AND ')} ORDER BY created_at DESC`;
  const result = await c.env.DB.prepare(sql).bind(...binds).all();
  return c.json({ items: result.results });
});

app.post('/api/shop/checkout', async (c) => {
  const session = c.get('session');
  const body = await c.req.json<{
    items?: Array<{ productId: string; quantity: number }>;
    customerName?: string;
  }>();

  const items = body.items ?? [];
  if (items.length === 0) {
    return c.json({ error: 'Cart items are required.' }, 400);
  }

  const allProducts = await c.env.DB.prepare(
    'SELECT * FROM shop_products WHERE is_live = 1',
  ).all<{
    id: string;
    title: string;
    service_type: string;
    price_php: number;
  }>();
  const productMap = new Map(allProducts.results.map((p) => [p.id, p]));

  let totalQty = 0;
  let totalPhp = 0;
  let firstProduct: {
    id: string;
    title: string;
    service_type: string;
    price_php: number;
  } | null = null;

  for (const item of items) {
    const product = productMap.get(item.productId);
    if (!product) continue;
    const qty = Math.max(1, Math.round(item.quantity));
    firstProduct ??= product;
    totalQty += qty;
    totalPhp += product.price_php * qty;
  }

  if (!firstProduct || totalQty === 0) {
    return c.json({ error: 'No valid products found in checkout bag.' }, 400);
  }

  const numericCode = String(250 + Math.floor(Math.random() * 700));
  const id = `ord_${crypto.randomUUID().slice(0, 8)}`;
  const orderCode = `MMR-${numericCode}`;
  const title =
    totalQty === 1
      ? firstProduct.title
      : `${firstProduct.title} + ${totalQty - 1} more`;
  const userId = session?.sub ?? 'usr_michael';
  const customerName = session?.fullName ?? body.customerName ?? 'Michael A.';

  await c.env.DB.batch([
    c.env.DB.prepare(
      `INSERT INTO orders (
        id, order_code, user_id, customer_name, customer_badge, title, service_type,
        spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'quoted', 'Quoted', 'Ready-made order received · Apokon pickup', ?)`,
    ).bind(
      id,
      orderCode,
      userId,
      customerName,
      session?.customerTag ?? 'Repeat buyer',
      title,
      firstProduct.service_type,
      `${totalQty} ${totalQty === 1 ? 'item' : 'items'} · Ready-made shop`,
      totalQty,
      totalPhp,
      `#${numericCode}`,
    ),
    c.env.DB.prepare(
      `INSERT INTO order_messages (id, order_id, sender_role, sender_name, body)
       VALUES (?, ?, 'studio', 'MMR Printing', ?)`,
    ).bind(
      `msg_${crypto.randomUUID().slice(0, 8)}`,
      id,
      `Thanks for ordering ${title} (₱${totalPhp})! We will message you when your items are ready for Apokon pickup.`,
    ),
  ]);

  const created = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(id)
    .first();
  return c.json({ item: created }, 201);
});

app.post('/api/admin/shop/products', async (c) => {
  const body = await c.req.json<{
    title?: string;
    serviceType?: string;
    category?: string;
    materialSpec?: string;
    pricePhp?: number;
    photoPreset?: string;
  }>();

  if (
    !body.title?.trim() ||
    !body.category?.trim() ||
    !body.pricePhp ||
    body.pricePhp <= 0
  ) {
    return c.json(
      { error: 'Design title, category, and positive price are required.' },
      400,
    );
  }

  const id = `prod_${crypto.randomUUID().slice(0, 8)}`;
  const serviceType =
    body.serviceType === '3d_printing' ? '3d_printing' : 'tshirt_printing';

  await c.env.DB.prepare(
    `INSERT INTO shop_products
      (id, title, service_type, category, material_spec, price_php, rating, review_count, photo_preset, is_live)
     VALUES (?, ?, ?, ?, ?, ?, 5.0, 1, ?, 1)`,
  )
    .bind(
      id,
      body.title.trim(),
      serviceType,
      body.category.trim(),
      (body.materialSpec ?? 'Standard print').trim(),
      Math.round(body.pricePhp),
      body.photoPreset ?? 'anime_tee',
    )
    .run();

  const created = await c.env.DB.prepare(
    'SELECT * FROM shop_products WHERE id = ?',
  )
    .bind(id)
    .first();
  return c.json({ item: created }, 201);
});

// ---------------------------------------------------------------------------
// Saved Designs & Streaming R2 File Uploads
// ---------------------------------------------------------------------------
app.get('/api/designs', async (c) => {
  const session = c.get('session');
  const userId = session?.sub ?? c.req.query('userId') ?? 'usr_michael';
  const result = await c.env.DB.prepare(
    'SELECT * FROM saved_designs WHERE user_id = ? ORDER BY created_at DESC',
  )
    .bind(userId)
    .all();
  return c.json({ items: result.results });
});

app.post('/api/designs', async (c) => {
  const session = c.get('session');
  const body = await c.req.json<{
    userId?: string;
    title?: string;
    serviceType?: string;
    fileFormat?: string;
    specSummary?: string;
    materialOrFabric?: string;
    dimensionsOrDpi?: string;
    fileSizeLabel?: string;
    colorOption?: string;
    placement?: string;
    notes?: string;
    deliveryMode?: string;
    polishGoals?: string[];
  }>();

  if (!body.title?.trim()) {
    return c.json({ error: 'Design name is required.' }, 400);
  }

  const id = `des_${crypto.randomUUID().slice(0, 8)}`;
  const serviceType =
    body.serviceType === 'design_polish'
      ? 'design_polish'
      : body.serviceType === 'tshirt_printing'
        ? 'tshirt_printing'
        : '3d_printing';
  const isPolish = serviceType === 'design_polish';
  const is3d = serviceType === '3d_printing' || isPolish;
  const deliveryMode =
    body.deliveryMode === 'digital_only' ? 'digital_only' : 'polish_and_print';
  const polishGoalsJson = JSON.stringify(
    Array.isArray(body.polishGoals) ? body.polishGoals : [],
  );

  await c.env.DB.prepare(
    `INSERT INTO saved_designs (
      id, user_id, title, service_type, file_format, spec_summary, material_or_fabric,
      dimensions_or_dpi, file_size_label, color_option, placement, notes,
      verified_label, verified_subtitle, delivery_mode, polish_goals_json
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
  )
    .bind(
      id,
      session?.sub ?? body.userId ?? 'usr_michael',
      body.title.trim(),
      serviceType,
      body.fileFormat ?? (isPolish ? 'BLEND' : is3d ? 'STL' : 'PNG'),
      body.specSummary ??
        (isPolish
          ? 'BLEND · Polish + 3D Print'
          : is3d
            ? 'STL · 96 × 72 × 84 mm'
            : 'PNG · 300 DPI · DTF Print'),
      body.materialOrFabric ??
        (isPolish ? 'Blender Prep + PLA+' : is3d ? 'PLA+' : '100% Cotton'),
      body.dimensionsOrDpi ??
        (isPolish
          ? 'Blender scene · Studio prep queued'
          : is3d
            ? '96 × 72 × 84 mm'
            : '300 DPI · Transparent background'),
      body.fileSizeLabel ?? '3.8 MB',
      body.colorOption ?? (is3d ? 'Ice Blue PLA' : 'Jet Black'),
      body.placement ?? (is3d ? null : 'Chest'),
      body.notes ?? '',
      isPolish
        ? 'Blender source (.blend)'
        : is3d
          ? 'Manifold mesh'
          : 'High-res artwork',
      isPolish
        ? 'Apokon Studio refines & sends live 3D proof'
        : is3d
          ? 'Ready for slicing'
          : '300 DPI · Ready for print',
      deliveryMode,
      polishGoalsJson,
    )
    .run();

  const created = await c.env.DB.prepare(
    'SELECT * FROM saved_designs WHERE id = ?',
  )
    .bind(id)
    .first();
  return c.json({ item: created }, 201);
});

app.put('/api/designs/:id/file', async (c) => {
  const id = c.req.param('id');
  const contentType =
    c.req.header('content-type') ?? 'application/octet-stream';
  const rawName = c.req.header('x-file-name') ?? 'upload.bin';
  const safeName = rawName.replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 80);
  const key = `designs/${id}/${crypto.randomUUID().slice(0, 8)}-${safeName}`;

  if (!c.req.raw.body) {
    return c.json({ error: 'File stream body is required.' }, 400);
  }

  // Stream request body directly into R2 without buffering in Worker memory
  await c.env.DESIGN_BUCKET.put(key, c.req.raw.body, {
    httpMetadata: { contentType },
  });

  await c.env.DB.prepare(
    'UPDATE saved_designs SET r2_object_key = ? WHERE id = ?',
  )
    .bind(key, id)
    .run();

  return c.json({ ok: true, key, fileUrl: `/api/files/${key}` });
});

app.get('/api/files/:key{.+}', async (c) => {
  const key = c.req.param('key');
  const object = await c.env.DESIGN_BUCKET.get(key);
  if (!object) {
    return c.json({ error: 'File not found.' }, 404);
  }

  const headers = new Headers();
  object.writeHttpMetadata(headers);
  headers.set('etag', object.httpEtag);
  headers.set('cache-control', 'public, max-age=3600');
  headers.set('access-control-allow-origin', '*');
  return new Response(object.body, { headers });
});

// ---------------------------------------------------------------------------
// Orders, Quote Requests & Admin Workflow Stages
// ---------------------------------------------------------------------------
app.get('/api/orders', async (c) => {
  const status = c.req.query('status');
  const userId = c.req.query('userId');

  const clauses: string[] = [];
  const binds: unknown[] = [];

  if (status && status !== 'all') {
    clauses.push('status = ?');
    binds.push(status);
  }
  if (userId) {
    clauses.push('user_id = ?');
    binds.push(userId);
  }

  const where = clauses.length > 0 ? `WHERE ${clauses.join(' AND ')}` : '';
  const result = await c.env.DB.prepare(
    `SELECT * FROM orders ${where} ORDER BY updated_at DESC`,
  )
    .bind(...binds)
    .all();

  return c.json({ items: result.results });
});

app.post('/api/orders', async (c) => {
  const session = c.get('session');
  const body = await c.req.json<{
    userId?: string;
    customerName?: string;
    title?: string;
    serviceType?: string;
    specSummary?: string;
    quantity?: number;
    pricePhp?: number;
    initialMessage?: string;
    deliveryMode?: string;
    polishGoals?: string[];
    customerFileName?: string;
  }>();

  if (!body.title?.trim()) {
    return c.json({ error: 'Order title is required.' }, 400);
  }

  const numericCode = String(245 + Math.floor(Math.random() * 700));
  const id = `ord_${crypto.randomUUID().slice(0, 8)}`;
  const orderCode = `MMR-${numericCode}`;
  const quantity = Math.max(1, Math.round(body.quantity ?? 1));
  const serviceType =
    body.serviceType === 'design_polish'
      ? 'design_polish'
      : body.serviceType === '3d_printing'
        ? '3d_printing'
        : 'tshirt_printing';
  const isPolish = serviceType === 'design_polish';
  const deliveryMode =
    body.deliveryMode === 'digital_only' ? 'digital_only' : 'polish_and_print';
  const polishGoalsJson = JSON.stringify(
    Array.isArray(body.polishGoals) ? body.polishGoals : [],
  );
  const pricePhp = Math.round(
    body.pricePhp ??
      (isPolish
        ? deliveryMode === 'digital_only'
          ? 350
          : 549 * quantity
        : serviceType === '3d_printing'
          ? 299 * quantity
          : 349 * quantity),
  );
  const customerName = session?.fullName ?? body.customerName ?? 'Michael A.';
  const initialStatus = isPolish ? 'proof_review' : 'quoted';
  const initialStatusLabel = isPolish ? 'Proof ready' : 'Quoted';
  const initialEta = isPolish
    ? 'Blender file received · Studio refining model'
    : 'Awaiting studio quote review';

  await c.env.DB.prepare(
    `INSERT INTO orders (
      id, order_code, user_id, customer_name, customer_badge, title, service_type,
      spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code,
      delivery_mode, polish_goals_json, customer_file_name
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
  )
    .bind(
      id,
      orderCode,
      session?.sub ?? body.userId ?? 'usr_michael',
      customerName,
      session?.customerTag ?? 'Repeat buyer',
      body.title.trim(),
      serviceType,
      body.specSummary ?? `${quantity}× Custom Print`,
      quantity,
      pricePhp,
      initialStatus,
      initialStatusLabel,
      initialEta,
      `#${numericCode}`,
      deliveryMode,
      polishGoalsJson,
      body.customerFileName ?? null,
    )
    .run();

  if (body.initialMessage?.trim()) {
    await c.env.DB.prepare(
      `INSERT INTO order_messages (
        id, order_id, sender_role, sender_name, body, card_kind,
        proof_card_title, proof_card_subtitle, attachment_file_name
      ) VALUES (?, ?, 'customer', ?, ?, ?, ?, ?, ?)`,
    )
      .bind(
        `msg_${crypto.randomUUID().slice(0, 8)}`,
        id,
        customerName,
        body.initialMessage.trim(),
        isPolish ? 'blend_source' : null,
        isPolish ? (body.customerFileName ?? `${body.title.trim()}.blend`) : null,
        isPolish ? body.specSummary ?? deliveryMode : null,
        body.customerFileName ?? null,
      )
      .run();
  }

  const created = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(id)
    .first();
  return c.json({ item: created }, 201);
});

// Stream customer .blend source, studio 3D revision (.stl/.obj), or final 3D model into R2
app.put('/api/orders/:id/files/:kind', async (c) => {
  const orderId = c.req.param('id');
  const kind = c.req.param('kind');
  if (kind !== 'source' && kind !== 'revision' && kind !== 'final') {
    return c.json({ error: 'Invalid file kind. Expected source, revision, or final.' }, 400);
  }
  if (!c.req.raw.body) {
    return c.json({ error: 'File stream body is required.' }, 400);
  }

  const contentType =
    c.req.header('content-type') ?? 'application/octet-stream';
  const rawName = c.req.header('x-file-name') ?? `${kind}.bin`;
  const safeName = rawName.replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 90);
  const key = `orders/${orderId}/${kind}/${crypto.randomUUID().slice(0, 8)}-${safeName}`;

  await c.env.DESIGN_BUCKET.put(key, c.req.raw.body, {
    httpMetadata: { contentType },
  });

  if (kind === 'source') {
    await c.env.DB.prepare(
      `UPDATE orders SET customer_file_name = ?, customer_file_key = ?, updated_at = datetime('now') WHERE id = ?`,
    )
      .bind(safeName, key, orderId)
      .run();
  } else if (kind === 'revision') {
    await c.env.DB.prepare(
      `UPDATE orders
       SET revised_file_name = ?, revised_file_key = ?,
           revision_number = revision_number + 1,
           proof_version = 'Rev v' || (revision_number + 1),
           agreement_signed = 0,
           status = 'proof_review', status_label = 'Proof ready',
           updated_at = datetime('now')
       WHERE id = ?`,
    )
      .bind(safeName, key, orderId)
      .run();
  } else {
    await c.env.DB.prepare(
      `UPDATE orders SET final_delivery_file_name = ?, final_delivery_file_key = ?, updated_at = datetime('now') WHERE id = ?`,
    )
      .bind(safeName, key, orderId)
      .run();
  }

  return c.json({ ok: true, kind, key, fileName: safeName, fileUrl: `/api/files/${key}` });
});

app.post('/api/orders/:id/agreement', async (c) => {
  const session = c.get('session');
  const orderId = c.req.param('id');
  const body = await c.req.json<{ note?: string; revisionNumber?: number }>();
  const rev = typeof body.revisionNumber === 'number' ? body.revisionNumber : 1;

  await c.env.DB.batch([
    c.env.DB.prepare(
      `UPDATE orders
       SET agreement_signed = 1,
           eta_or_note = 'Design agreed · Ready for final 3D delivery',
           updated_at = datetime('now')
       WHERE id = ?`,
    ).bind(orderId),
    c.env.DB.prepare(
      'UPDATE order_messages SET proof_approved = 1 WHERE order_id = ? AND proof_card_title IS NOT NULL',
    ).bind(orderId),
    c.env.DB.prepare(
      `INSERT INTO order_messages (
        id, order_id, sender_role, sender_name, body,
        card_kind, proof_card_title, proof_card_subtitle, proof_approved, revision_number
      ) VALUES (?, ?, 'customer', ?, ?, 'agreement', ?, ?, 1, ?)`,
    ).bind(
      `msg_${crypto.randomUUID().slice(0, 8)}`,
      orderId,
      session?.fullName ?? 'Michael A.',
      `Design Agreement confirmed for Rev v${rev}.${body.note ? ` Note: ${body.note}` : ''}`,
      `Design Agreement Confirmed · Rev v${rev}`,
      'Approved by customer · Ready for final 3D model delivery',
      rev,
    ),
  ]);

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(orderId)
    .first();
  return c.json({ item: updated });
});

app.post('/api/orders/:id/deliver-model', async (c) => {
  const orderId = c.req.param('id');
  const body = await c.req.json<{
    fileName?: string;
    alsoStartPrinting?: boolean;
  }>();
  const fileName = body.fileName?.trim() || 'Final_3D_Model.stl';
  const nextStatus = body.alsoStartPrinting ? 'printing' : 'completed';
  const nextLabel = body.alsoStartPrinting ? 'Printing' : 'Picked up';
  const nextEta = body.alsoStartPrinting
    ? 'Final 3D model delivered · Queued for printing'
    : 'Final 3D model delivered digitally';

  await c.env.DB.batch([
    c.env.DB.prepare(
      `UPDATE orders
       SET final_model_delivered = 1,
           final_delivery_file_name = ?,
           agreement_signed = 1,
           status = ?, status_label = ?, eta_or_note = ?,
           updated_at = datetime('now')
       WHERE id = ?`,
    ).bind(fileName, nextStatus, nextLabel, nextEta, orderId),
    c.env.DB.prepare(
      `INSERT INTO order_messages (
        id, order_id, sender_role, sender_name, body,
        card_kind, proof_card_title, proof_card_subtitle, proof_approved, attachment_file_name
      ) VALUES (?, ?, 'studio', 'MMR Printing', ?, 'final_delivery', ?, ?, 1, ?)`,
    ).bind(
      `msg_${crypto.randomUUID().slice(0, 8)}`,
      orderId,
      `Your final print-ready 3D model (${fileName}) is ready! Download it directly below or inspect it in 3D.`,
      `Final 3D Model Ready · ${fileName}`,
      'Print-ready 3D delivery from Apokon Studio',
      fileName,
    ),
  ]);

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(orderId)
    .first();
  return c.json({ item: updated });
});

app.patch('/api/orders/:id/status', async (c) => {
  const id = c.req.param('id');
  const body = await c.req.json<{
    status?: string;
    assignedStation?: string;
    printSubstage?: string;
    printProgressPct?: number;
    layerProgressLabel?: string;
    proofNote?: string;
    preflightChecks?: boolean[];
    qcChecks?: boolean[];
  }>();

  const statusLabels: Record<string, string> = {
    quoted: 'Quoted',
    proof_review: 'Proof ready',
    printing: 'Printing',
    pickup_ready: 'Pickup ready',
    completed: 'Picked up',
  };

  const nextStatus =
    body.status && statusLabels[body.status] ? body.status : undefined;

  const updates: string[] = ["updated_at = datetime('now')"];
  const binds: unknown[] = [];

  if (nextStatus) {
    updates.push('status = ?', 'status_label = ?');
    binds.push(nextStatus, statusLabels[nextStatus]);
  }
  if (body.assignedStation) {
    updates.push('assigned_station = ?');
    binds.push(body.assignedStation);
  }
  if (body.printSubstage) {
    updates.push('print_substage = ?');
    binds.push(body.printSubstage);
  }
  if (typeof body.printProgressPct === 'number') {
    updates.push('print_progress_pct = ?');
    binds.push(Math.max(0, Math.min(100, Math.round(body.printProgressPct))));
  }
  if (typeof body.layerProgressLabel === 'string') {
    updates.push('layer_progress_label = ?');
    binds.push(body.layerProgressLabel);
  }
  if (typeof body.proofNote === 'string') {
    updates.push('proof_note = ?');
    binds.push(body.proofNote);
  }
  if (Array.isArray(body.preflightChecks)) {
    updates.push('preflight_checks_json = ?');
    binds.push(JSON.stringify(body.preflightChecks));
  }
  if (Array.isArray(body.qcChecks)) {
    updates.push('qc_checks_json = ?');
    binds.push(JSON.stringify(body.qcChecks));
  }

  binds.push(id);
  await c.env.DB.prepare(`UPDATE orders SET ${updates.join(', ')} WHERE id = ?`)
    .bind(...binds)
    .run();

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(id)
    .first();
  if (!updated) {
    return c.json({ error: 'Order not found.' }, 404);
  }
  return c.json({ item: updated });
});

// ---------------------------------------------------------------------------
// Order Chat Messages & Proof Approvals
// ---------------------------------------------------------------------------
app.get('/api/orders/:id/messages', async (c) => {
  const id = c.req.param('id');
  const result = await c.env.DB.prepare(
    'SELECT * FROM order_messages WHERE order_id = ? ORDER BY created_at ASC',
  )
    .bind(id)
    .all();
  return c.json({ items: result.results });
});

app.post('/api/orders/:id/messages', async (c) => {
  const session = c.get('session');
  const orderId = c.req.param('id');
  const body = await c.req.json<{
    senderRole?: 'customer' | 'studio';
    senderName?: string;
    body?: string;
  }>();

  if (!body.body?.trim()) {
    return c.json({ error: 'Message text is required.' }, 400);
  }

  const id = `msg_${crypto.randomUUID().slice(0, 8)}`;
  const senderRole = body.senderRole === 'studio' ? 'studio' : 'customer';
  const senderName =
    body.senderName?.trim() ||
    (senderRole === 'studio' ? 'MMR Printing' : session?.fullName ?? 'Michael A.');

  await c.env.DB.prepare(
    `INSERT INTO order_messages (id, order_id, sender_role, sender_name, body)
     VALUES (?, ?, ?, ?, ?)`,
  )
    .bind(id, orderId, senderRole, senderName, body.body.trim())
    .run();

  const created = await c.env.DB.prepare(
    'SELECT * FROM order_messages WHERE id = ?',
  )
    .bind(id)
    .first();
  return c.json({ item: created }, 201);
});

app.post('/api/orders/:id/approve-proof', async (c) => {
  const orderId = c.req.param('id');

  await c.env.DB.batch([
    c.env.DB.prepare(
      "UPDATE orders SET status = 'printing', status_label = 'Printing', updated_at = datetime('now') WHERE id = ?",
    ).bind(orderId),
    c.env.DB.prepare(
      'UPDATE order_messages SET proof_approved = 1 WHERE order_id = ? AND proof_card_title IS NOT NULL',
    ).bind(orderId),
    c.env.DB.prepare(
      `INSERT INTO order_messages (id, order_id, sender_role, sender_name, body)
       VALUES (?, ?, 'studio', 'MMR Printing', 'Proof approved! Your order has moved into the printing queue.')`,
    ).bind(`msg_${crypto.randomUUID().slice(0, 8)}`, orderId),
  ]);

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(orderId)
    .first();
  return c.json({ item: updated });
});

export default app;

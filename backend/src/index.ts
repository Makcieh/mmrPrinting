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

type WorkerEnv = Omit<Env, 'APP_ENV'> & {
  APP_ENV: string;
  DESIGN_BUCKET?: R2Bucket;
  SESSION_SECRET?: string;
  GEMINI_API_KEY?: string;
};

async function storeBinaryFile(
  env: WorkerEnv,
  key: string,
  req: Request,
  contentType: string,
): Promise<{ storage: 'r2' | 'd1'; error?: string }> {
  if (env.DESIGN_BUCKET) {
    if (!req.body) return { storage: 'r2', error: 'File stream body is required.' };
    await env.DESIGN_BUCKET.put(key, req.body, {
      httpMetadata: { contentType },
    });
    return { storage: 'r2' };
  }

  const buffer = await req.arrayBuffer();
  if (buffer.byteLength === 0) {
    return { storage: 'd1', error: 'File body is empty.' };
  }
  if (buffer.byteLength > 1_500_000) {
    return {
      storage: 'd1',
      error:
        'Files over 1.5 MB require R2 storage. Enable R2 in the Cloudflare Dashboard to stream up to 50 MB.',
    };
  }
  await env.DB.prepare(
    'INSERT OR REPLACE INTO design_files (object_key, content_type, data) VALUES (?, ?, ?)',
  )
    .bind(key, contentType, new Uint8Array(buffer))
    .run();
  return { storage: 'd1' };
}

async function readBinaryFile(
  env: WorkerEnv,
  key: string,
): Promise<{ body: BodyInit; contentType: string; etag?: string } | null> {
  if (env.DESIGN_BUCKET) {
    const object = await env.DESIGN_BUCKET.get(key);
    if (object) {
      return {
        body: object.body,
        contentType:
          object.httpMetadata?.contentType ?? 'application/octet-stream',
        etag: object.httpEtag,
      };
    }
  }

  const row = await env.DB.prepare(
    'SELECT content_type, data FROM design_files WHERE object_key = ?',
  )
    .bind(key)
    .first<{ content_type: string; data: ArrayBuffer | number[] }>();
  if (!row) return null;

  const bytes =
    row.data instanceof ArrayBuffer
      ? new Uint8Array(row.data)
      : new Uint8Array(row.data);
  return {
    body: bytes,
    contentType: row.content_type || 'application/octet-stream',
  };
}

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

interface StudioSettingsRow {
  id: string;
  studio_name: string;
  studio_address: string;
  studio_hours: string;
  contact_phone: string;
  gcash_account_name: string;
  gcash_number: string;
  gcash_qr_key: string | null;
  facebook_url?: string | null;
  instagram_url?: string | null;
  tiktok_url?: string | null;
  messenger_url?: string | null;
  social_handle?: string | null;
}

async function getStudioConfig(db: D1Database) {
  const row = await db
    .prepare('SELECT * FROM studio_settings WHERE id = ?')
    .bind('default')
    .first<StudioSettingsRow>();
  const qrKey = row?.gcash_qr_key ?? null;
  return {
    studioName: row?.studio_name ?? 'MMR Printing',
    studioAddress: row?.studio_address ?? 'Apokon, Tagum City',
    studioHours: row?.studio_hours ?? 'Open 9:00 AM – 6:00 PM',
    contactPhone: row?.contact_phone ?? '0917 842 1904',
    gcashAccountName: row?.gcash_account_name ?? 'MMR PRINTING TAGUM',
    gcashNumber: row?.gcash_number ?? '0917 842 1904',
    gcashQrUrl: qrKey ? `/api/files/${qrKey}` : null,
    facebookUrl: row?.facebook_url ?? 'https://facebook.com/mmrprintingtagum',
    instagramUrl: row?.instagram_url ?? 'https://instagram.com/mmrprinting.tagum',
    tiktokUrl: row?.tiktok_url ?? 'https://tiktok.com/@mmrprintingtagum',
    messengerUrl: row?.messenger_url ?? 'https://m.me/mmrprintingtagum',
    socialHandle: row?.social_handle ?? '@mmrprinting.tagum',
  };
}

async function checkOrderAccess(
  db: D1Database,
  orderId: string,
  session: SessionPayload,
): Promise<'ok' | 'not_found' | 'forbidden'> {
  if (session.role === 'admin') return 'ok';
  const row = await db
    .prepare('SELECT user_id FROM orders WHERE id = ?')
    .bind(orderId)
    .first<{ user_id: string }>();
  if (!row) return 'not_found';
  return row.user_id === session.sub ? 'ok' : 'forbidden';
}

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
    storage: c.env.DESIGN_BUCKET ? 'r2' : 'd1_fallback',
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
      { error: 'Invalid email or password.' },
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

app.post('/api/auth/change-password', async (c) => {
  const session = c.get('session');
  if (!session) {
    return c.json({ error: 'Authentication required.' }, 401);
  }
  const body = await c.req.json<{
    currentPassword?: string;
    newPassword?: string;
  }>();
  const currentPassword = body.currentPassword ?? '';
  const newPassword = body.newPassword ?? '';
  if (newPassword.length < 8) {
    return c.json(
      { error: 'New password must be at least 8 characters.' },
      400,
    );
  }

  const user = await c.env.DB.prepare(
    'SELECT id, password_hash FROM users WHERE id = ?',
  )
    .bind(session.sub)
    .first<{ id: string; password_hash: string }>();
  if (!user) {
    return c.json({ error: 'Account not found.' }, 404);
  }

  const valid = await verifyPassword(
    currentPassword,
    user.password_hash,
    c.env.APP_ENV === 'development',
  );
  if (!valid) {
    return c.json({ error: 'Current password is incorrect.' }, 401);
  }

  const nextHash = await hashPassword(newPassword);
  await c.env.DB.prepare('UPDATE users SET password_hash = ? WHERE id = ?')
    .bind(nextHash, user.id)
    .run();

  return c.json({ ok: true, message: 'Password updated successfully.' });
});

// ---------------------------------------------------------------------------
// Studio Settings (Public Read, Strict Admin Write + Demo Reset)
// ---------------------------------------------------------------------------
app.get('/api/studio/config', async (c) => {
  const config = await getStudioConfig(c.env.DB);
  return c.json({ studioConfig: config });
});

app.put('/api/admin/studio/config', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }

  const body = await c.req.json<{
    studioName?: string;
    studioAddress?: string;
    studioHours?: string;
    contactPhone?: string;
    gcashAccountName?: string;
    gcashNumber?: string;
    facebookUrl?: string;
    instagramUrl?: string;
    tiktokUrl?: string;
    messengerUrl?: string;
    socialHandle?: string;
  }>();

  const current = await getStudioConfig(c.env.DB);
  await c.env.DB.prepare(
    `INSERT INTO studio_settings (
      id, studio_name, studio_address, studio_hours, contact_phone,
      gcash_account_name, gcash_number, facebook_url, instagram_url,
      tiktok_url, messenger_url, social_handle, updated_at
    ) VALUES ('default', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
    ON CONFLICT(id) DO UPDATE SET
      studio_name = excluded.studio_name,
      studio_address = excluded.studio_address,
      studio_hours = excluded.studio_hours,
      contact_phone = excluded.contact_phone,
      gcash_account_name = excluded.gcash_account_name,
      gcash_number = excluded.gcash_number,
      facebook_url = excluded.facebook_url,
      instagram_url = excluded.instagram_url,
      tiktok_url = excluded.tiktok_url,
      messenger_url = excluded.messenger_url,
      social_handle = excluded.social_handle,
      updated_at = datetime('now')`,
  )
    .bind(
      body.studioName?.trim() || current.studioName,
      body.studioAddress?.trim() || current.studioAddress,
      body.studioHours?.trim() || current.studioHours,
      body.contactPhone?.trim() || current.contactPhone,
      body.gcashAccountName?.trim() || current.gcashAccountName,
      body.gcashNumber?.trim() || current.gcashNumber,
      body.facebookUrl?.trim() || current.facebookUrl,
      body.instagramUrl?.trim() || current.instagramUrl,
      body.tiktokUrl?.trim() || current.tiktokUrl,
      body.messengerUrl?.trim() || current.messengerUrl,
      body.socialHandle?.trim() || current.socialHandle,
    )
    .run();

  const updated = await getStudioConfig(c.env.DB);
  return c.json({ ok: true, studioConfig: updated });
});

app.put('/api/admin/studio/gcash-qr', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }

  const contentType = c.req.header('content-type') ?? 'image/png';
  const rawName = c.req.header('x-file-name') ?? 'gcash_qr.png';
  const safeName = rawName.replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 80);
  const key = `studio/gcash-qr-${crypto.randomUUID().slice(0, 8)}-${safeName}`;

  const stored = await storeBinaryFile(c.env, key, c.req.raw, contentType);
  if (stored.error) {
    return c.json({ error: stored.error }, 400);
  }

  await c.env.DB.prepare(
    `INSERT INTO studio_settings (id, gcash_qr_key, updated_at)
     VALUES ('default', ?, datetime('now'))
     ON CONFLICT(id) DO UPDATE SET gcash_qr_key = excluded.gcash_qr_key, updated_at = datetime('now')`,
  )
    .bind(key)
    .run();

  const updated = await getStudioConfig(c.env.DB);
  return c.json({ ok: true, key, studioConfig: updated });
});

app.post('/api/admin/reset-demo-data', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }

  await c.env.DB.batch([
    c.env.DB.prepare(
      `DELETE FROM order_messages
       WHERE order_id IN ('ord_0241','ord_0243','ord_0238','ord_0235','ord_0229','ord_0244','ord_0239')`,
    ),
    c.env.DB.prepare(
      `DELETE FROM orders
       WHERE id IN ('ord_0241','ord_0243','ord_0238','ord_0235','ord_0229','ord_0244','ord_0239')`,
    ),
    c.env.DB.prepare(
      `DELETE FROM saved_designs
       WHERE id IN ('des_wave','des_campus_tee','des_keycap','des_sensor','des_rover_blend')`,
    ),
    c.env.DB.prepare(
      `DELETE FROM users
       WHERE id IN ('usr_michael','usr_carla','usr_joshua') AND role != 'admin'`,
    ),
  ]);

  return c.json({
    ok: true,
    message:
      'Sample demo accounts, designs, and orders cleared. Your Admin account, shop catalog, and studio settings were preserved.',
  });
});

// ---------------------------------------------------------------------------
// Single-Call Bootstrap Hydration (Role-Scoped: Guest gets Public Catalog Only)
// ---------------------------------------------------------------------------
app.get('/api/bootstrap', async (c) => {
  const session = c.get('session');

  const [shopRes, studioConfig] = await Promise.all([
    c.env.DB.prepare(
      'SELECT * FROM shop_products WHERE is_live = 1 ORDER BY created_at DESC',
    ).all(),
    getStudioConfig(c.env.DB),
  ]);

  // Unauthenticated / Guest sessions receive only the public Ready-Made Shop catalog & studio info.
  if (!session) {
    return c.json({
      user: null,
      studioConfig,
      shopProducts: shopRes.results,
      designs: [],
      orders: [],
      messages: [],
    });
  }

  const isAdmin = session.role === 'admin';
  const [designsRes, ordersRes, messagesRes] = isAdmin
    ? await c.env.DB.batch([
        c.env.DB.prepare(
          'SELECT * FROM saved_designs WHERE user_id = ? ORDER BY created_at DESC',
        ).bind(session.sub),
        c.env.DB.prepare('SELECT * FROM orders ORDER BY updated_at DESC'),
        c.env.DB.prepare('SELECT * FROM order_messages ORDER BY created_at ASC'),
      ])
    : await c.env.DB.batch([
        c.env.DB.prepare(
          'SELECT * FROM saved_designs WHERE user_id = ? ORDER BY created_at DESC',
        ).bind(session.sub),
        c.env.DB.prepare(
          'SELECT * FROM orders WHERE user_id = ? ORDER BY updated_at DESC',
        ).bind(session.sub),
        c.env.DB.prepare(
          `SELECT * FROM order_messages
           WHERE order_id IN (SELECT id FROM orders WHERE user_id = ?)
           ORDER BY created_at ASC`,
        ).bind(session.sub),
      ]);

  return c.json({
    user: {
      id: session.sub,
      full_name: session.fullName,
      email: session.email,
      role: session.role,
      customer_tag: session.customerTag,
    },
    studioConfig,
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
  if (!session) {
    return c.json({ error: 'Please sign in to place an order.' }, 401);
  }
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

  const is3dShop = firstProduct.service_type === '3d_printing';
  await c.env.DB.batch([
    c.env.DB.prepare(
      `INSERT INTO orders (
        id, order_code, user_id, customer_name, customer_badge, title, service_type,
        spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code,
        assigned_station, print_substage, layer_progress_label, proof_note
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'quoted', 'Quoted', 'Ready-made order received · Apokon pickup', ?, ?, ?, ?, ?)`,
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
      is3dShop ? 'Bambu Lab P1S · Bay 02' : 'DTF Heat Press · Station A',
      is3dShop ? 'Slicing' : 'Pre-Press',
      is3dShop ? 'Queued for 3D slicing' : 'Queued for heat-press setup',
      is3dShop
        ? 'Ready-made 3D template verified for slicing.'
        : 'Ready-made apparel template verified for DTF pressing.',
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
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }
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
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const result = await c.env.DB.prepare(
    'SELECT * FROM saved_designs WHERE user_id = ? ORDER BY created_at DESC',
  )
    .bind(session.sub)
    .all();
  return c.json({ items: result.results });
});

app.post('/api/designs', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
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
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const id = c.req.param('id');
  const designRow = await c.env.DB.prepare(
    'SELECT user_id FROM saved_designs WHERE id = ?',
  )
    .bind(id)
    .first<{ user_id: string }>();
  if (!designRow) return c.json({ error: 'Design not found.' }, 404);
  if (session.role !== 'admin' && designRow.user_id !== session.sub) {
    return c.json({ error: 'Access denied.' }, 403);
  }
  const contentType =
    c.req.header('content-type') ?? 'application/octet-stream';
  const rawName = c.req.header('x-file-name') ?? 'upload.bin';
  const safeName = rawName.replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 80);
  const key = `designs/${id}/${crypto.randomUUID().slice(0, 8)}-${safeName}`;

  const stored = await storeBinaryFile(c.env, key, c.req.raw, contentType);
  if (stored.error) {
    return c.json({ error: stored.error }, 400);
  }

  await c.env.DB.prepare(
    'UPDATE saved_designs SET r2_object_key = ? WHERE id = ?',
  )
    .bind(key, id)
    .run();

  return c.json({
    ok: true,
    key,
    storage: stored.storage,
    fileUrl: `/api/files/${key}`,
  });
});

app.get('/api/files/:key{.+}', async (c) => {
  const key = c.req.param('key');
  const file = await readBinaryFile(c.env, key);
  if (!file) {
    return c.json({ error: 'File not found.' }, 404);
  }

  const headers = new Headers();
  headers.set('content-type', file.contentType);
  if (file.etag) headers.set('etag', file.etag);
  headers.set('cache-control', 'public, max-age=3600');
  headers.set('access-control-allow-origin', '*');
  return new Response(file.body, { headers });
});

// ---------------------------------------------------------------------------
// Orders, Quote Requests & Admin Workflow Stages
// ---------------------------------------------------------------------------
app.get('/api/orders', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const status = c.req.query('status');

  const clauses: string[] = [];
  const binds: unknown[] = [];

  if (status && status !== 'all') {
    clauses.push('status = ?');
    binds.push(status);
  }
  if (session.role !== 'admin') {
    clauses.push('user_id = ?');
    binds.push(session.sub);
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
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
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

  const is3dOrder = serviceType === '3d_printing' || serviceType === 'design_polish';
  const defaultStation = is3dOrder
    ? 'Bambu Lab P1S · Bay 02'
    : 'DTF Heat Press · Station A';
  const defaultSubstage = is3dOrder ? 'Slicing' : 'Pre-Press';
  const defaultLayerLabel = isPolish
    ? 'In Blender studio refinement'
    : is3dOrder
      ? 'Queued for 3D slicing'
      : 'Queued for apparel artwork pre-press';
  const defaultProofNote = isPolish
    ? 'Download the .blend file, polish in Blender, and upload a revised .stl for live 3D review.'
    : is3dOrder
      ? 'Checking mesh manifold integrity, wall thickness, and filament dimensions.'
      : 'Checking 300 DPI artwork resolution, shirt color, and print placement.';

  await c.env.DB.prepare(
    `INSERT INTO orders (
      id, order_code, user_id, customer_name, customer_badge, title, service_type,
      spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code,
      assigned_station, print_substage, layer_progress_label, proof_note,
      delivery_mode, polish_goals_json, customer_file_name
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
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
      defaultStation,
      defaultSubstage,
      defaultLayerLabel,
      defaultProofNote,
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

// Stream customer .blend/artwork source, studio 3D revision (.stl/.obj), final 3D model,
// or Counter Release pickup picture proof into R2/D1 storage.
app.put('/api/orders/:id/files/:kind', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const orderId = c.req.param('id');
  const kind = c.req.param('kind');
  if (
    kind !== 'source' &&
    kind !== 'revision' &&
    kind !== 'final' &&
    kind !== 'pickup_proof'
  ) {
    return c.json(
      { error: 'Invalid file kind. Expected source, revision, final, or pickup_proof.' },
      400,
    );
  }
  if (
    (kind === 'revision' || kind === 'final' || kind === 'pickup_proof') &&
    session.role !== 'admin'
  ) {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }
  const access = await checkOrderAccess(c.env.DB, orderId, session);
  if (access === 'not_found') return c.json({ error: 'Order not found.' }, 404);
  if (access === 'forbidden') return c.json({ error: 'Access denied.' }, 403);
  const contentType =
    c.req.header('content-type') ?? 'application/octet-stream';
  const rawName = c.req.header('x-file-name') ?? `${kind}.bin`;
  const safeName = rawName.replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 90);
  const key = `orders/${orderId}/${kind}/${crypto.randomUUID().slice(0, 8)}-${safeName}`;

  const stored = await storeBinaryFile(c.env, key, c.req.raw, contentType);
  if (stored.error) {
    return c.json({ error: stored.error }, 400);
  }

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
  } else if (kind === 'pickup_proof') {
    await c.env.DB.prepare(
      `UPDATE orders
       SET pickup_proof_key = ?,
           pickup_verified_via = CASE WHEN pickup_qr_verified = 1 THEN 'QR + Photo Proof' ELSE 'Photo Proof' END,
           updated_at = datetime('now')
       WHERE id = ?`,
    )
      .bind(key, orderId)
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
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const orderId = c.req.param('id');
  const access = await checkOrderAccess(c.env.DB, orderId, session);
  if (access === 'not_found') return c.json({ error: 'Order not found.' }, 404);
  if (access === 'forbidden') return c.json({ error: 'Access denied.' }, 403);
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
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }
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
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }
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
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const id = c.req.param('id');
  const access = await checkOrderAccess(c.env.DB, id, session);
  if (access === 'not_found') return c.json({ error: 'Order not found.' }, 404);
  if (access === 'forbidden') return c.json({ error: 'Access denied.' }, 403);
  const result = await c.env.DB.prepare(
    'SELECT * FROM order_messages WHERE order_id = ? ORDER BY created_at ASC',
  )
    .bind(id)
    .all();
  return c.json({ items: result.results });
});

app.post('/api/orders/:id/messages', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const orderId = c.req.param('id');
  const access = await checkOrderAccess(c.env.DB, orderId, session);
  if (access === 'not_found') return c.json({ error: 'Order not found.' }, 404);
  if (access === 'forbidden') return c.json({ error: 'Access denied.' }, 403);
  const body = await c.req.json<{
    senderRole?: 'customer' | 'studio';
    senderName?: string;
    body?: string;
  }>();

  if (!body.body?.trim()) {
    return c.json({ error: 'Message text is required.' }, 400);
  }

  const id = `msg_${crypto.randomUUID().slice(0, 8)}`;
  // Derive senderRole strictly from verified session role (prevents spoofing studio messages)
  const senderRole = session.role === 'admin' ? 'studio' : 'customer';
  const senderName =
    senderRole === 'studio' ? 'MMR Printing' : session.fullName;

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
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  const orderId = c.req.param('id');
  const access = await checkOrderAccess(c.env.DB, orderId, session);
  if (access === 'not_found') return c.json({ error: 'Order not found.' }, 404);
  if (access === 'forbidden') return c.json({ error: 'Access denied.' }, 403);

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

// ---------------------------------------------------------------------------
// Counter Release Verification (Paid Status, QR Scan Verification & Release)
// ---------------------------------------------------------------------------
app.patch('/api/orders/:id/payment', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }
  const orderId = c.req.param('id');
  const body = await c.req.json<{ paymentStatus?: string }>();
  const nextPayment = body.paymentStatus?.trim() || 'Paid · GCash';

  await c.env.DB.prepare(
    `UPDATE orders SET payment_status = ?, updated_at = datetime('now') WHERE id = ?`,
  )
    .bind(nextPayment, orderId)
    .run();

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(orderId)
    .first();
  if (!updated) return c.json({ error: 'Order not found.' }, 404);
  return c.json({ item: updated });
});

app.post('/api/orders/:id/verify-pickup', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }
  const orderId = c.req.param('id');
  const body = await c.req.json<{
    scannedPayload?: string;
    completeRelease?: boolean;
    verifiedVia?: string;
  }>();

  const order = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(orderId)
    .first<{
      id: string;
      order_code: string;
      pickup_code: string;
      payment_status: string;
      pickup_qr_verified: number;
      pickup_proof_key: string | null;
    }>();
  if (!order) return c.json({ error: 'Order not found.' }, 404);

  const isPaid = order.payment_status.toLowerCase().includes('paid');
  let qrVerified = order.pickup_qr_verified === 1;

  if (body.scannedPayload && body.scannedPayload.trim().length > 0) {
    const raw = body.scannedPayload.trim().toUpperCase();
    const matchesOrder =
      raw.includes(order.order_code.toUpperCase()) ||
      raw.includes(order.pickup_code.toUpperCase()) ||
      raw === order.id.toUpperCase();
    if (!matchesOrder) {
      return c.json(
        {
          error: `QR/code does not match order ${order.order_code} (${order.pickup_code}).`,
        },
        400,
      );
    }
    if (!isPaid) {
      return c.json(
        {
          error: `Order ${order.order_code} is NOT marked paid yet (${order.payment_status}). Confirm payment before release.`,
        },
        402,
      );
    }
    qrVerified = true;
  }

  const verifiedVia =
    body.verifiedVia?.trim() ||
    (qrVerified && order.pickup_proof_key
      ? 'QR + Photo Proof'
      : qrVerified
        ? 'Paid QR Verified'
        : order.pickup_proof_key
          ? 'Photo Proof'
          : 'Counter Verified');

  if (body.completeRelease) {
    if (!isPaid) {
      return c.json(
        { error: 'Payment must be verified as Paid before releasing this order.' },
        402,
      );
    }
    await c.env.DB.batch([
      c.env.DB.prepare(
        `UPDATE orders
         SET status = 'completed',
             status_label = 'Picked up',
             eta_or_note = 'Released & picked up at Apokon Studio',
             pickup_qr_verified = ?,
             pickup_verified_via = ?,
             released_at = datetime('now'),
             updated_at = datetime('now')
         WHERE id = ?`,
      ).bind(qrVerified ? 1 : 0, verifiedVia, orderId),
      c.env.DB.prepare(
        `INSERT INTO order_messages (id, order_id, sender_role, sender_name, body)
         VALUES (?, ?, 'studio', 'MMR Printing', ?)`,
      ).bind(
        `msg_${crypto.randomUUID().slice(0, 8)}`,
        orderId,
        `Order ${order.order_code} verified (${verifiedVia}) and released at Apokon Studio. Thank you for printing with MMR Printing!`,
      ),
    ]);
  } else {
    await c.env.DB.prepare(
      `UPDATE orders
       SET pickup_qr_verified = ?,
           pickup_verified_via = ?,
           updated_at = datetime('now')
       WHERE id = ?`,
    )
      .bind(qrVerified ? 1 : 0, verifiedVia, orderId)
      .run();
  }

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?')
    .bind(orderId)
    .first();
  return c.json({
    ok: true,
    isPaid,
    qrVerified,
    verifiedVia,
    item: updated,
  });
});

// ---------------------------------------------------------------------------
// Admin Detailed Sales Analytics & Ledger (/api/admin/sales)
// ---------------------------------------------------------------------------
app.get('/api/admin/sales', async (c) => {
  const session = c.get('session');
  if (!session) return c.json({ error: 'Authentication required.' }, 401);
  if (session.role !== 'admin') {
    return c.json({ error: 'Admin Studio privileges required.' }, 403);
  }

  const ordersRes = await c.env.DB.prepare(
    'SELECT * FROM orders ORDER BY created_at DESC',
  ).all<{
    id: string;
    order_code: string;
    customer_name: string;
    title: string;
    service_type: string;
    quantity: number;
    price_php: number;
    status: string;
    payment_status: string;
    pickup_verified_via: string | null;
    created_at: string;
    updated_at: string;
  }>();

  const rows = ordersRes.results;
  let grossRevenuePhp = 0;
  let paidRevenuePhp = 0;
  let unpaidRevenuePhp = 0;
  let totalUnits = 0;
  let completedOrders = 0;
  let gcashRevenuePhp = 0;
  let cashRevenuePhp = 0;

  const byService: Record<string, { revenuePhp: number; orders: number; units: number }> = {
    '3d_printing': { revenuePhp: 0, orders: 0, units: 0 },
    tshirt_printing: { revenuePhp: 0, orders: 0, units: 0 },
    design_polish: { revenuePhp: 0, orders: 0, units: 0 },
  };
  const byStage: Record<string, number> = {
    quoted: 0,
    proof_review: 0,
    printing: 0,
    pickup_ready: 0,
    completed: 0,
  };

  for (const r of rows) {
    const price = Number(r.price_php) || 0;
    const qty = Number(r.quantity) || 1;
    grossRevenuePhp += price;
    totalUnits += qty;
    if (r.status === 'completed') completedOrders++;
    if (byStage[r.status] !== undefined) byStage[r.status]++;

    const pay = (r.payment_status || '').toLowerCase();
    if (pay.includes('paid')) {
      paidRevenuePhp += price;
      if (pay.includes('cash') && !pay.includes('gcash')) {
        cashRevenuePhp += price;
      } else {
        gcashRevenuePhp += price;
      }
    } else {
      unpaidRevenuePhp += price;
    }

    const bucket = byService[r.service_type] ?? byService['tshirt_printing'];
    bucket.revenuePhp += price;
    bucket.orders += 1;
    bucket.units += qty;
  }

  return c.json({
    summary: {
      grossRevenuePhp,
      paidRevenuePhp,
      unpaidRevenuePhp,
      gcashRevenuePhp,
      cashRevenuePhp,
      totalOrders: rows.length,
      completedOrders,
      totalUnits,
      averageOrderValuePhp:
        rows.length > 0 ? Math.round(grossRevenuePhp / rows.length) : 0,
      completionRatePct:
        rows.length > 0 ? Math.round((completedOrders / rows.length) * 100) : 0,
    },
    byService,
    byStage,
    ledger: rows,
  });
});

// ---------------------------------------------------------------------------
// MMR AI Studio Assistant (/api/ai/assistant)
// Uses Gemini 2.5 Flash if GEMINI_API_KEY Wrangler secret is configured,
// with seamless D1-grounded local studio intelligence fallback.
// ---------------------------------------------------------------------------
app.post('/api/ai/assistant', async (c) => {
  const session = c.get('session');
  const body = await c.req.json<{
    prompt?: string;
    history?: Array<{ role: string; text: string }>;
  }>();
  const prompt = (body.prompt ?? '').trim();
  if (!prompt) {
    return c.json({ error: 'Prompt is required.' }, 400);
  }

  const [studioConfig, productsRes, userOrdersRes] = await Promise.all([
    getStudioConfig(c.env.DB),
    c.env.DB.prepare(
      'SELECT title, service_type, category, material_spec, price_php FROM shop_products WHERE is_live = 1 LIMIT 12',
    ).all<{
      title: string;
      service_type: string;
      category: string;
      material_spec: string;
      price_php: number;
    }>(),
    session
      ? (session.role === 'admin'
          ? c.env.DB.prepare(
              'SELECT order_code, title, status, price_php, payment_status, customer_name FROM orders ORDER BY updated_at DESC LIMIT 8',
            ).all()
          : c.env.DB.prepare(
              'SELECT order_code, title, status, price_php, payment_status, pickup_code FROM orders WHERE user_id = ? ORDER BY updated_at DESC LIMIT 5',
            )
              .bind(session.sub)
              .all())
      : Promise.resolve({ results: [] as Record<string, unknown>[] }),
  ]);

  const catalogLines = productsRes.results
    .map(
      (p) =>
        `- ${p.title} (${p.service_type === '3d_printing' ? '3D Print' : 'T-Shirt'}, ${p.category}, ${p.material_spec}) — ₱${p.price_php}`,
    )
    .join('\n');

  const orderLines = userOrdersRes.results
    .map((o) => `- ${o.order_code}: ${o.title} (${o.status}, ₱${o.price_php}, ${o.payment_status})`)
    .join('\n');

  // If GEMINI_API_KEY secret is set, call Gemini 2.5 Flash with live studio context
  if (c.env.GEMINI_API_KEY && c.env.GEMINI_API_KEY.length > 10) {
    try {
      const systemPrompt = [
        `You are MMR AI, the helpful studio assistant for ${studioConfig.studioName} in ${studioConfig.studioAddress} (${studioConfig.studioHours}, Contact: ${studioConfig.contactPhone}).`,
        'Services: 1) Custom 3D Printing (STL/OBJ/3MF, PLA+/PETG/Resin, starting ~₱279), 2) Custom T-Shirt Printing (DTF/Screen Print, 300 DPI PNG/PDF, starting ~₱349), 3) 3D Design & Polish (Customer sends .blend -> Studio edits in Blender -> Live 3D proof & Design Agreement -> Final 3D model delivery ₱350 digital or ₱549 polish+print), 4) Ready-Made Shop.',
        `GCash: ${studioConfig.gcashAccountName} (${studioConfig.gcashNumber}). Social: ${studioConfig.socialHandle}.`,
        `Live Shop Catalog:\n${catalogLines || 'Standard catalog'}`,
        orderLines ? `Relevant Orders:\n${orderLines}` : 'No active user orders.',
        'Keep answers concise, warm, accurate, and formatted cleanly with short bullets when helpful.',
      ].join('\n\n');

      const geminiRes = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${encodeURIComponent(c.env.GEMINI_API_KEY)}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            system_instruction: { parts: [{ text: systemPrompt }] },
            contents: [{ role: 'user', parts: [{ text: prompt }] }],
          }),
        },
      );

      if (geminiRes.ok) {
        const data = (await geminiRes.json()) as {
          candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
        };
        const text = data.candidates?.[0]?.content?.parts?.[0]?.text?.trim();
        if (text) {
          return c.json({ reply: text, source: 'gemini' });
        }
      }
    } catch (_) {
      // Fall through cleanly to local studio intelligence
    }
  }

  // Deterministic live D1-grounded MMR Studio Assistant
  const q = prompt.toLowerCase();
  let reply: string;

  if (q.includes('price') || q.includes('how much') || q.includes('cost') || q.includes('quote')) {
    reply =
      `Here are MMR Printing's starting rates in ${studioConfig.studioAddress}:\n` +
      `• **Custom 3D Printing (STL/OBJ/3MF):** starts at ₱279/unit (PLA+, PETG, Resin)\n` +
      `• **Custom T-Shirt Printing (DTF / Screen Print):** starts at ₱349/shirt (100% Cotton, 300 DPI)\n` +
      `• **3D Design & Polish (.blend):** ₱350 digital 3D file only, or ₱549 Polish + 3D Print\n` +
      `• **Ready-Made Shop:** ${productsRes.results.length} live designs starting around ₱${productsRes.results.reduce((m, p) => Math.min(m, p.price_php), 349)}\n\n` +
      `Tap **Start New Print** anytime to get a custom quote!`;
  } else if (q.includes('blend') || q.includes('blender') || q.includes('polish') || q.includes('3d')) {
    reply =
      `For **3D Printing & Blender Polish**:\n` +
      `• Ready-to-print models: upload **.STL, .OBJ, or .3MF** under *3D Printing* (PLA+ for crisp prototypes, PETG for tough heat-resistant parts).\n` +
      `• Need modeling tweaks or repairs? Choose **3D Design & Polish** and send your **.blend** file — our Apokon Studio artist polishes it in Blender, sends an interactive 3D revision in Order Chat for your Design Agreement, and delivers the final print-ready 3D model!`;
  } else if (q.includes('shirt') || q.includes('tee') || q.includes('apparel') || q.includes('dtf')) {
    reply =
      `For **Custom T-Shirt Printing**:\n` +
      `• Best file: **300 DPI PNG with transparent background** (or vector PDF).\n` +
      `• Placement options: **Chest (10×10 cm)**, **Full Front**, or **Back** on Jet Black, Off-White, Charcoal, or Navy 100% Cotton tees.\n` +
      `• You'll receive a studio mockup proof in Order Chat before we heat-press your order!`;
  } else if (q.includes('order') || q.includes('status') || q.includes('track') || q.includes('sales')) {
    if (session?.role === 'admin') {
      const totalRev = userOrdersRes.results.reduce(
        (sum, o) => sum + (Number(o.price_php) || 0),
        0,
      );
      reply =
        `Studio Ops Snapshot (latest ${userOrdersRes.results.length} orders · ₱${totalRev}):\n` +
        `${orderLines || 'No orders in queue yet.'}\n\n` +
        `Open the **Admin Dashboard** tab for full revenue charts, payment split, and CSV sales export.`;
    } else if (orderLines) {
      reply =
        `Here are your latest MMR Printing orders:\n${orderLines}\n\n` +
        `Open **Orders** to view your live tracker, inspect proofs, or grab your Apokon Pickup Pass QR!`;
    } else {
      reply =
        `You don't have an active order yet. Browse our **Ready-Made Shop** or tap **Print** to upload a 3D model, Blender file, or T-shirt artwork!`;
    }
  } else if (q.includes('pay') || q.includes('gcash') || q.includes('pickup') || q.includes('hour') || q.includes('where') || q.includes('location')) {
    reply =
      `**Studio Pickup & Payment Info:**\n` +
      `• **Location:** ${studioConfig.studioAddress}\n` +
      `• **Hours:** ${studioConfig.studioHours}\n` +
      `• **Phone:** ${studioConfig.contactPhone}\n` +
      `• **GCash:** ${studioConfig.gcashAccountName} (${studioConfig.gcashNumber})\n\n` +
      `Once your order is marked **Pickup ready**, show your **Pickup Pass QR** at the counter so our staff can scan & verify your paid order!`;
  } else if (q.includes('social') || q.includes('facebook') || q.includes('instagram') || q.includes('tiktok') || q.includes('follow')) {
    reply =
      `Follow **${studioConfig.studioName}** (${studioConfig.socialHandle}) for print timelapses, new anime tee drops, and capstone 3D builds:\n` +
      `• Facebook: ${studioConfig.facebookUrl}\n` +
      `• Instagram: ${studioConfig.instagramUrl}\n` +
      `• TikTok: ${studioConfig.tiktokUrl}`;
  } else {
    reply =
      `Hi! I'm **MMR AI** for ${studioConfig.studioName} (${studioConfig.studioAddress}). I can help you with:\n` +
      `• **Instant pricing** for 3D Printing, T-Shirts, and Blender 3D Polish\n` +
      `• **File prep tips** (STL/OBJ/BLEND mesh checks & 300 DPI PNG artwork)\n` +
      `• **Live order tracking**, GCash payment details & Apokon pickup hours\n` +
      `• **Ready-Made Shop recommendations** (${productsRes.results.length} designs live)\n\n` +
      `What are you planning to print today?`;
  }

  return c.json({ reply, source: 'studio_ai' });
});

export default app;

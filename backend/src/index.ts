import { Hono } from 'hono';
import { cors } from 'hono/cors';

type AppEnv = {
  Bindings: Env;
};

const app = new Hono<AppEnv>();

app.use(
  '/api/*',
  cors({
    origin: '*',
    allowMethods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
    allowHeaders: ['Content-Type', 'Authorization'],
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

app.get('/api/health', (c) => {
  return c.json({
    ok: true,
    service: 'mmr-printing-api',
    location: c.env.STUDIO_LOCATION,
    env: c.env.APP_ENV,
  });
});

// ---------------------------------------------------------------------------
// Auth (Lightweight session flow ready for production JWT/Passkey upgrade)
// ---------------------------------------------------------------------------
app.post('/api/auth/sign-in', async (c) => {
  const body = await c.req.json<{ email?: string; password?: string }>();
  const email = (body.email ?? '').trim().toLowerCase();
  if (!email) {
    return c.json({ error: 'Email is required.' }, 400);
  }

  const user = await c.env.DB.prepare(
    'SELECT id, full_name, email, role, customer_tag FROM users WHERE lower(email) = ?',
  )
    .bind(email)
    .first();

  if (!user) {
    return c.json({ error: 'Account not found. Try signing up or using a demo account.' }, 401);
  }

  return c.json({
    token: `mmr_${crypto.randomUUID()}`,
    user,
  });
});

app.post('/api/auth/sign-up', async (c) => {
  const body = await c.req.json<{ fullName?: string; email?: string; password?: string }>();
  const fullName = (body.fullName ?? '').trim();
  const email = (body.email ?? '').trim().toLowerCase();
  const password = body.password ?? '';

  if (!fullName || !email || password.length < 6) {
    return c.json({ error: 'Full name, valid email, and password (6+ chars) are required.' }, 400);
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

  return c.json(
    {
      token: `mmr_${crypto.randomUUID()}`,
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

// ---------------------------------------------------------------------------
// Ready-Made Shop Catalog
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
    clauses.push('(lower(title) LIKE ? OR lower(category) LIKE ? OR lower(material_spec) LIKE ?)');
    const pattern = `%${query.trim().toLowerCase()}%`;
    binds.push(pattern, pattern, pattern);
  }

  const sql = `SELECT * FROM shop_products WHERE ${clauses.join(' AND ')} ORDER BY created_at DESC`;
  const result = await c.env.DB.prepare(sql).bind(...binds).all();
  return c.json({ items: result.results });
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

  if (!body.title?.trim() || !body.category?.trim() || !body.pricePhp || body.pricePhp <= 0) {
    return c.json({ error: 'Design title, category, and positive price are required.' }, 400);
  }

  const id = `prod_${crypto.randomUUID().slice(0, 8)}`;
  const serviceType = body.serviceType === '3d_printing' ? '3d_printing' : 'tshirt_printing';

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

  const created = await c.env.DB.prepare('SELECT * FROM shop_products WHERE id = ?').bind(id).first();
  return c.json({ item: created }, 201);
});

// ---------------------------------------------------------------------------
// Saved Designs & R2 File Uploads
// ---------------------------------------------------------------------------
app.get('/api/designs', async (c) => {
  const userId = c.req.query('userId') ?? 'usr_michael';
  const result = await c.env.DB.prepare(
    'SELECT * FROM saved_designs WHERE user_id = ? ORDER BY created_at DESC',
  )
    .bind(userId)
    .all();
  return c.json({ items: result.results });
});

app.post('/api/designs', async (c) => {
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
  }>();

  if (!body.title?.trim()) {
    return c.json({ error: 'Design name is required.' }, 400);
  }

  const id = `des_${crypto.randomUUID().slice(0, 8)}`;
  const serviceType = body.serviceType === 'tshirt_printing' ? 'tshirt_printing' : '3d_printing';
  const is3d = serviceType === '3d_printing';

  await c.env.DB.prepare(
    `INSERT INTO saved_designs (
      id, user_id, title, service_type, file_format, spec_summary, material_or_fabric,
      dimensions_or_dpi, file_size_label, color_option, placement, notes, verified_label, verified_subtitle
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
  )
    .bind(
      id,
      body.userId ?? 'usr_michael',
      body.title.trim(),
      serviceType,
      body.fileFormat ?? (is3d ? 'STL' : 'PNG'),
      body.specSummary ?? (is3d ? 'STL · 96 × 72 × 84 mm' : 'PNG · 300 DPI · DTF Print'),
      body.materialOrFabric ?? (is3d ? 'PLA+' : '100% Cotton'),
      body.dimensionsOrDpi ?? (is3d ? '96 × 72 × 84 mm' : '300 DPI · Transparent background'),
      body.fileSizeLabel ?? '3.8 MB',
      body.colorOption ?? (is3d ? 'Ice Blue PLA' : 'Jet Black'),
      body.placement ?? (is3d ? null : 'Chest'),
      body.notes ?? '',
      is3d ? 'Manifold mesh' : 'High-res artwork',
      is3d ? 'Ready for slicing' : '300 DPI · Ready for print',
    )
    .run();

  const created = await c.env.DB.prepare('SELECT * FROM saved_designs WHERE id = ?').bind(id).first();
  return c.json({ item: created }, 201);
});

app.put('/api/designs/:id/file', async (c) => {
  const id = c.req.param('id');
  const contentType = c.req.header('content-type') ?? 'application/octet-stream';
  const key = `designs/${id}/${crypto.randomUUID()}`;

  // Stream request body directly into R2 without buffering in Worker memory
  if (!c.req.raw.body) {
    return c.json({ error: 'File stream body is required.' }, 400);
  }

  await c.env.DESIGN_BUCKET.put(key, c.req.raw.body, {
    httpMetadata: { contentType },
  });

  await c.env.DB.prepare('UPDATE saved_designs SET r2_object_key = ? WHERE id = ?')
    .bind(key, id)
    .run();

  return c.json({ ok: true, key });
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
  const result = await c.env.DB.prepare(`SELECT * FROM orders ${where} ORDER BY updated_at DESC`)
    .bind(...binds)
    .all();

  return c.json({ items: result.results });
});

app.post('/api/orders', async (c) => {
  const body = await c.req.json<{
    userId?: string;
    customerName?: string;
    title?: string;
    serviceType?: string;
    specSummary?: string;
    quantity?: number;
    pricePhp?: number;
    initialMessage?: string;
  }>();

  if (!body.title?.trim()) {
    return c.json({ error: 'Order title is required.' }, 400);
  }

  const numericCode = String(245 + Math.floor(Math.random() * 700));
  const id = `ord_${crypto.randomUUID().slice(0, 8)}`;
  const orderCode = `MMR-${numericCode}`;
  const quantity = Math.max(1, Math.round(body.quantity ?? 1));
  const serviceType = body.serviceType === '3d_printing' ? '3d_printing' : 'tshirt_printing';
  const pricePhp = Math.round(body.pricePhp ?? (serviceType === '3d_printing' ? 299 * quantity : 349 * quantity));

  await c.env.DB.prepare(
    `INSERT INTO orders (
      id, order_code, user_id, customer_name, customer_badge, title, service_type,
      spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'quoted', 'Quoted', 'Awaiting studio quote review', ?)`,
  )
    .bind(
      id,
      orderCode,
      body.userId ?? 'usr_michael',
      body.customerName ?? 'Michael A.',
      'Repeat buyer',
      body.title.trim(),
      serviceType,
      body.specSummary ?? `${quantity}× Custom Print`,
      quantity,
      pricePhp,
      `#${numericCode}`,
    )
    .run();

  if (body.initialMessage?.trim()) {
    await c.env.DB.prepare(
      `INSERT INTO order_messages (id, order_id, sender_role, sender_name, body)
       VALUES (?, ?, 'customer', ?, ?)`,
    )
      .bind(`msg_${crypto.randomUUID().slice(0, 8)}`, id, body.customerName ?? 'Michael A.', body.initialMessage.trim())
      .run();
  }

  const created = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(id).first();
  return c.json({ item: created }, 201);
});

app.patch('/api/orders/:id/status', async (c) => {
  const id = c.req.param('id');
  const body = await c.req.json<{
    status?: string;
    assignedStation?: string;
    printSubstage?: string;
    printProgressPct?: number;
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

  const nextStatus = body.status && statusLabels[body.status] ? body.status : undefined;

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
  await c.env.DB.prepare(`UPDATE orders SET ${updates.join(', ')} WHERE id = ?`).bind(...binds).run();

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(id).first();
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
  const senderName = body.senderName?.trim() || (senderRole === 'studio' ? 'MMR Printing' : 'Michael A.');

  await c.env.DB.prepare(
    `INSERT INTO order_messages (id, order_id, sender_role, sender_name, body)
     VALUES (?, ?, ?, ?, ?)`,
  )
    .bind(id, orderId, senderRole, senderName, body.body.trim())
    .run();

  const created = await c.env.DB.prepare('SELECT * FROM order_messages WHERE id = ?').bind(id).first();
  return c.json({ item: created }, 201);
});

app.post('/api/orders/:id/approve-proof', async (c) => {
  const orderId = c.req.param('id');

  await c.env.DB.prepare(
    "UPDATE orders SET status = 'printing', status_label = 'Printing', updated_at = datetime('now') WHERE id = ?",
  )
    .bind(orderId)
    .run();

  await c.env.DB.prepare(
    'UPDATE order_messages SET proof_approved = 1 WHERE order_id = ? AND proof_card_title IS NOT NULL',
  )
    .bind(orderId)
    .run();

  await c.env.DB.prepare(
    `INSERT INTO order_messages (id, order_id, sender_role, sender_name, body)
     VALUES (?, ?, 'studio', 'MMR Printing', 'Proof approved! Your order has moved into the printing queue.')`,
  )
    .bind(`msg_${crypto.randomUUID().slice(0, 8)}`, orderId)
    .run();

  const updated = await c.env.DB.prepare('SELECT * FROM orders WHERE id = ?').bind(orderId).first();
  return c.json({ item: updated });
});

async function hashPassword(password: string): Promise<string> {
  const data = new TextEncoder().encode(password);
  const digest = await crypto.subtle.digest('SHA-256', data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

export default app;

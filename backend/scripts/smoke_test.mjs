import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';

const PORT = 8791;
const BASE = `http://127.0.0.1:${PORT}`;

const server = spawn(
  process.platform === 'win32' ? 'npx.cmd' : 'npx',
  ['wrangler', 'dev', '--local', '--port', String(PORT)],
  {
    cwd: 'g:/Projects/mmrPrinting/backend',
    stdio: ['ignore', 'pipe', 'pipe'],
    shell: process.platform === 'win32',
  },
);

let logs = '';
server.stdout.on('data', (d) => (logs += d.toString()));
server.stderr.on('data', (d) => (logs += d.toString()));

async function waitForHealth(timeoutMs = 25000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    try {
      const res = await fetch(`${BASE}/api/health`);
      if (res.ok) return await res.json();
    } catch {}
    await new Promise((r) => setTimeout(r, 500));
  }
  throw new Error(`Worker did not start in time.\nLogs:\n${logs}`);
}

try {
  // 1. Health
  const health = await waitForHealth();
  assert.equal(health.ok, true);
  assert.equal(health.location, 'Apokon, Tagum City');
  console.log('PASS 1/7: GET /api/health');

  // 2. Sign up (PBKDF2 password hash + HMAC-SHA256 Bearer token)
  const testEmail = `test_${Date.now()}@mmrprinting.ph`;
  const signUpRes = await fetch(`${BASE}/api/auth/sign-up`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      fullName: 'Tagum Smoke Test',
      email: testEmail,
      password: 'password123',
    }),
  });
  assert.equal(signUpRes.status, 201);
  const signUp = await signUpRes.json();
  assert.ok(signUp.token && signUp.token.includes('.'));
  console.log('PASS 2/7: POST /api/auth/sign-up (PBKDF2 + signed token)');

  // 3. Verify token via /api/auth/me
  const meRes = await fetch(`${BASE}/api/auth/me`, {
    headers: { Authorization: `Bearer ${signUp.token}` },
  });
  assert.equal(meRes.status, 200);
  const me = await meRes.json();
  assert.equal(me.user.email, testEmail);
  console.log('PASS 3/7: GET /api/auth/me (Bearer HMAC verification)');

  // 4. Bootstrap live D1 hydration
  const bootRes = await fetch(`${BASE}/api/bootstrap`, {
    headers: { Authorization: `Bearer ${signUp.token}` },
  });
  assert.equal(bootRes.status, 200);
  const boot = await bootRes.json();
  assert.ok(boot.shopProducts.length >= 8);
  assert.ok(boot.orders.length >= 6);
  console.log(
    `PASS 4/7: GET /api/bootstrap (${boot.shopProducts.length} products, ${boot.orders.length} orders)`,
  );

  // 5. Create design + upload real binary bytes into R2 + fetch back from R2
  const designRes = await fetch(`${BASE}/api/designs`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${signUp.token}`,
    },
    body: JSON.stringify({
      title: 'Smoke Test Crest',
      serviceType: 'tshirt_printing',
      fileFormat: 'PNG',
      colorOption: 'Jet Black',
      placement: 'Chest',
    }),
  });
  assert.equal(designRes.status, 201);
  const design = (await designRes.json()).item;

  const sampleBytes = new TextEncoder().encode('MMR-R2-BINARY-VERIFY-OK');
  const uploadRes = await fetch(`${BASE}/api/designs/${design.id}/file`, {
    method: 'PUT',
    headers: {
      'Content-Type': 'application/octet-stream',
      'X-File-Name': 'crest.png',
      Authorization: `Bearer ${signUp.token}`,
    },
    body: sampleBytes,
  });
  assert.equal(uploadRes.status, 200);
  const uploaded = await uploadRes.json();
  assert.ok(uploaded.fileUrl.startsWith('/api/files/'));

  const fetchedFileRes = await fetch(`${BASE}${uploaded.fileUrl}`);
  assert.equal(fetchedFileRes.status, 200);
  const fetchedText = await fetchedFileRes.text();
  assert.equal(fetchedText, 'MMR-R2-BINARY-VERIFY-OK');
  console.log('PASS 5/7: POST /api/designs + PUT/GET R2 binary round-trip');

  // 6. Ready-made shop checkout
  const checkoutRes = await fetch(`${BASE}/api/shop/checkout`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${signUp.token}`,
    },
    body: JSON.stringify({
      items: [{ productId: 'prod_cyber_ronin', quantity: 2 }],
    }),
  });
  assert.equal(checkoutRes.status, 201);
  const checkoutOrder = (await checkoutRes.json()).item;
  assert.equal(checkoutOrder.price_php, 798);
  console.log(
    `PASS 6/7: POST /api/shop/checkout (${checkoutOrder.order_code} · ₱${checkoutOrder.price_php})`,
  );

  // 7. Approve proof transitions order into printing
  const approveRes = await fetch(
    `${BASE}/api/orders/${checkoutOrder.id}/approve-proof`,
    {
      method: 'POST',
      headers: { Authorization: `Bearer ${signUp.token}` },
    },
  );
  assert.equal(approveRes.status, 200);
  const approvedOrder = (await approveRes.json()).item;
  assert.equal(approvedOrder.status, 'printing');
  console.log('PASS 7/7: POST /api/orders/:id/approve-proof -> printing');

  console.log('\nALL 7 LIVE CLOUDFLARE WORKER (D1 + R2) API CHECKS PASSED!');
} finally {
  if (process.platform === 'win32' && server.pid) {
    spawn('taskkill', ['/pid', String(server.pid), '/f', '/t']);
  } else {
    server.kill('SIGTERM');
  }
}

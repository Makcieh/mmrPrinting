# MMR Printing — Full-Stack Flutter + Cloudflare App

Full-stack mobile & web application built from the **MMR Printing** Google Stitch project (`Apokon, Tagum City`).

## Workspace Structure
- `app/` — Flutter application (all 20 Customer, Auth & Admin Studio screens, `go_router`, Stitch Craft System with bundled `Inter` fonts, rotatable 3D CAD & live T-Shirt mockup canvases, real browser file uploads to R2, and `localStorage` session persistence)
- `backend/` — Cloudflare Workers TypeScript API (`Hono` + **D1** SQLite + **R2** design file bucket + Web Crypto PBKDF2 & HMAC-SHA256 Bearer auth)
- `docs/DESIGN_SYSTEM.md` — Exported **Stitch Craft System** design specification
- `docs/HANDOFF_DESIGN_SYSTEM.md` — Design System & Animations architecture map

## Run Locally (Full Stack: Flutter + Live Cloudflare D1 & R2)

### 1. Start the Cloudflare Workers Backend
```powershell
cd backend
npm install
npm run db:migrate:local
npm run dev
```
The local Worker runs at `http://127.0.0.1:8787` (`GET /api/health`).

### 2. Run the Flutter App Connected to Local Cloudflare
In Antigravity IDE / VS Code, press **F5** and pick **MMR Printing (Chrome + Local Cloudflare API)**, or run:
```powershell
cd app
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8787
```
You can also switch or sync live Worker URLs anytime inside the app via **Home → Avatar Menu → Cloudflare Sync**.

## Deploy to Production Cloudflare
```powershell
cd backend
npx wrangler login
npx wrangler d1 create mmr_printing_db
npx wrangler r2 bucket create mmr-printing-designs
# Paste the returned D1 database_id into backend/wrangler.jsonc
npx wrangler d1 migrations apply mmr_printing_db --remote
npx wrangler secret put SESSION_SECRET
npm run deploy
```
Then build or run Flutter pointing at your deployed Worker URL:
```powershell
cd app
flutter build web --no-wasm-dry-run --dart-define=API_BASE_URL=https://mmr-printing-api.<your-subdomain>.workers.dev
```

## Verification Suite
```powershell
# 1. Live Cloudflare Worker + local D1 + R2 end-to-end API smoke test (7 checks)
node backend/scripts/smoke_test.mjs

# 2. Cloudflare Worker types & TypeScript check
cd backend
npm run types
npm run typecheck

# 3. Flutter static analysis, widget tests, and web build
cd ../app
flutter analyze
flutter test
flutter build web --no-wasm-dry-run
```

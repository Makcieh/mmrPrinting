# MMR Printing — Flutter + Cloudflare Monorepo

Full-stack mobile/web application scaffold generated from the **MMR Printing** Google Stitch project (`Apokon, Tagum City`).

## Workspace Structure
- `app/` — Flutter application (all 20 Customer, Auth & Admin Studio screens, `go_router`, reactive `MmrStore`, Cloudflare HTTP client)
- `backend/` — Cloudflare Workers TypeScript API (`Hono` + **D1** SQLite + **R2** design file bucket)
- `docs/DESIGN_SYSTEM.md` — Exported **Stitch Craft System** design specification
- `docs/HANDOFF_DESIGN_SYSTEM.md` — Phase 2 handoff map for Design System & Animations polish (Claude Opus 5.5)

## Quick Start

### 1. Run the Cloudflare Workers Backend (Local D1 + R2)
```powershell
cd backend
npm install
npm run db:migrate:local
npm run dev
```
The local Worker starts at `http://127.0.0.1:8787` (health check: `GET /api/health`).

### 2. Run the Flutter App
```powershell
cd app
flutter pub get
flutter run
```
To connect the Flutter app directly to your local or deployed Cloudflare Worker:
```powershell
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8787
```

## Verification Commands
```powershell
# Flutter static analysis & widget tests
cd app
flutter analyze
flutter test

# Cloudflare Worker types & TypeScript check
cd backend
npm run types
npm run typecheck
```

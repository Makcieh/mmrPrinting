-- MMR Printing D1 Migration 0007:
-- 1. Counter Release verification: pickup photo proof key, QR verified flag, verified method, released timestamp
-- 2. Studio Social Media promotion links in studio_settings

ALTER TABLE orders ADD COLUMN pickup_proof_key TEXT;
ALTER TABLE orders ADD COLUMN pickup_qr_verified INTEGER NOT NULL DEFAULT 0;
ALTER TABLE orders ADD COLUMN pickup_verified_via TEXT;
ALTER TABLE orders ADD COLUMN released_at TEXT;

ALTER TABLE studio_settings ADD COLUMN facebook_url TEXT NOT NULL DEFAULT 'https://facebook.com/mmrprintingtagum';
ALTER TABLE studio_settings ADD COLUMN instagram_url TEXT NOT NULL DEFAULT 'https://instagram.com/mmrprinting.tagum';
ALTER TABLE studio_settings ADD COLUMN tiktok_url TEXT NOT NULL DEFAULT 'https://tiktok.com/@mmrprintingtagum';
ALTER TABLE studio_settings ADD COLUMN messenger_url TEXT NOT NULL DEFAULT 'https://m.me/mmrprintingtagum';
ALTER TABLE studio_settings ADD COLUMN social_handle TEXT NOT NULL DEFAULT '@mmrprinting.tagum';

-- MMR Printing D1 Migration 0006: Live Studio Settings (GCash, Apokon Address & Hours)
-- Managed directly by the Studio Admin via PUT /api/admin/studio/config and
-- PUT /api/admin/studio/gcash-qr (zero code edits required to update payment/studio details).

CREATE TABLE IF NOT EXISTS studio_settings (
  id TEXT PRIMARY KEY DEFAULT 'default',
  studio_name TEXT NOT NULL DEFAULT 'MMR Printing',
  studio_address TEXT NOT NULL DEFAULT 'Apokon, Tagum City',
  studio_hours TEXT NOT NULL DEFAULT 'Open 9:00 AM – 6:00 PM',
  contact_phone TEXT NOT NULL DEFAULT '0917 842 1904',
  gcash_account_name TEXT NOT NULL DEFAULT 'MMR PRINTING TAGUM',
  gcash_number TEXT NOT NULL DEFAULT '0917 842 1904',
  gcash_qr_key TEXT,
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

INSERT OR IGNORE INTO studio_settings (id) VALUES ('default');

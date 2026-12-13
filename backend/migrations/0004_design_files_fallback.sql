-- Fallback binary file store in D1 when R2 is not yet enabled on the Cloudflare account.
-- Once R2 is enabled and bound as DESIGN_BUCKET, the Worker streams directly to R2.

CREATE TABLE IF NOT EXISTS design_files (
  object_key TEXT PRIMARY KEY,
  content_type TEXT NOT NULL DEFAULT 'application/octet-stream',
  data BLOB NOT NULL,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

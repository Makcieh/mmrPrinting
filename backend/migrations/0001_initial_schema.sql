-- MMR Printing D1 Schema (Apokon, Tagum City)

CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  full_name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'customer' CHECK (role IN ('customer', 'admin')),
  customer_tag TEXT DEFAULT 'Customer',
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS saved_designs (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  title TEXT NOT NULL,
  service_type TEXT NOT NULL CHECK (service_type IN ('3d_printing', 'tshirt_printing')),
  file_format TEXT NOT NULL,
  spec_summary TEXT NOT NULL,
  material_or_fabric TEXT NOT NULL,
  dimensions_or_dpi TEXT NOT NULL,
  file_size_label TEXT NOT NULL DEFAULT '3.8 MB',
  r2_object_key TEXT,
  color_option TEXT NOT NULL DEFAULT 'Ice Blue PLA',
  placement TEXT DEFAULT 'Chest',
  notes TEXT DEFAULT '',
  verified_label TEXT NOT NULL DEFAULT 'Manifold mesh',
  verified_subtitle TEXT NOT NULL DEFAULT 'Ready for slicing',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS shop_products (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  service_type TEXT NOT NULL CHECK (service_type IN ('3d_printing', 'tshirt_printing')),
  category TEXT NOT NULL,
  material_spec TEXT NOT NULL,
  price_php INTEGER NOT NULL,
  rating REAL NOT NULL DEFAULT 4.9,
  review_count INTEGER NOT NULL DEFAULT 1,
  photo_preset TEXT NOT NULL DEFAULT 'anime_tee',
  is_live INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS orders (
  id TEXT PRIMARY KEY,
  order_code TEXT NOT NULL UNIQUE,
  user_id TEXT NOT NULL,
  customer_name TEXT NOT NULL,
  customer_badge TEXT NOT NULL DEFAULT 'Customer',
  title TEXT NOT NULL,
  service_type TEXT NOT NULL CHECK (service_type IN ('3d_printing', 'tshirt_printing')),
  spec_summary TEXT NOT NULL,
  quantity INTEGER NOT NULL DEFAULT 1,
  price_php INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'quoted' CHECK (status IN ('quoted', 'proof_review', 'printing', 'pickup_ready', 'completed')),
  status_label TEXT NOT NULL DEFAULT 'Quoted',
  eta_or_note TEXT DEFAULT '',
  pickup_code TEXT DEFAULT '',
  shelf_location TEXT DEFAULT '',
  payment_status TEXT DEFAULT 'Pending',
  assigned_station TEXT DEFAULT 'Bambu Lab P1S · Bay 02',
  print_substage TEXT DEFAULT 'Slicing',
  print_progress_pct INTEGER DEFAULT 0,
  layer_progress_label TEXT DEFAULT 'Layer 0 / 196',
  proof_version TEXT DEFAULT 'Proof v1',
  proof_note TEXT DEFAULT '',
  preflight_checks_json TEXT DEFAULT '[false,false,false]',
  qc_checks_json TEXT DEFAULT '[false,false,false]',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS order_messages (
  id TEXT PRIMARY KEY,
  order_id TEXT NOT NULL,
  sender_role TEXT NOT NULL CHECK (sender_role IN ('customer', 'studio')),
  sender_name TEXT NOT NULL,
  body TEXT NOT NULL,
  proof_card_title TEXT,
  proof_card_subtitle TEXT,
  proof_approved INTEGER DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_orders_user_id ON orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_saved_designs_user_id ON saved_designs(user_id);
CREATE INDEX IF NOT EXISTS idx_order_messages_order_id ON order_messages(order_id);

-- MMR Printing D1 Migration 0005: 3D Design & Polish (.blend) Studio Workflow
-- Expands service_type CHECK constraint to allow 'design_polish' and adds
-- Blender source file, 3D revision proof, Design Agreement, and final 3D delivery columns.

PRAGMA defer_foreign_keys = ON;

-- 1. Rebuild saved_designs with 'design_polish' + delivery_mode & polish_goals_json
CREATE TABLE saved_designs_new (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  title TEXT NOT NULL,
  service_type TEXT NOT NULL CHECK (service_type IN ('3d_printing', 'tshirt_printing', 'design_polish')),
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
  delivery_mode TEXT NOT NULL DEFAULT 'polish_and_print',
  polish_goals_json TEXT NOT NULL DEFAULT '[]',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

INSERT INTO saved_designs_new (
  id, user_id, title, service_type, file_format, spec_summary, material_or_fabric,
  dimensions_or_dpi, file_size_label, r2_object_key, color_option, placement,
  notes, verified_label, verified_subtitle, created_at
)
SELECT
  id, user_id, title, service_type, file_format, spec_summary, material_or_fabric,
  dimensions_or_dpi, file_size_label, r2_object_key, color_option, placement,
  notes, verified_label, verified_subtitle, created_at
FROM saved_designs;

DROP TABLE saved_designs;
ALTER TABLE saved_designs_new RENAME TO saved_designs;
CREATE INDEX IF NOT EXISTS idx_saved_designs_user_id ON saved_designs(user_id);

-- 2. Rebuild orders with 'design_polish' + Blender studio revision & delivery columns
CREATE TABLE orders_new (
  id TEXT PRIMARY KEY,
  order_code TEXT NOT NULL UNIQUE,
  user_id TEXT NOT NULL,
  customer_name TEXT NOT NULL,
  customer_badge TEXT NOT NULL DEFAULT 'Customer',
  title TEXT NOT NULL,
  service_type TEXT NOT NULL CHECK (service_type IN ('3d_printing', 'tshirt_printing', 'design_polish')),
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
  delivery_mode TEXT NOT NULL DEFAULT 'polish_and_print',
  polish_goals_json TEXT NOT NULL DEFAULT '[]',
  customer_file_name TEXT,
  customer_file_key TEXT,
  revised_file_name TEXT,
  revised_file_key TEXT,
  revision_number INTEGER NOT NULL DEFAULT 0,
  agreement_signed INTEGER NOT NULL DEFAULT 0,
  final_model_delivered INTEGER NOT NULL DEFAULT 0,
  final_delivery_file_name TEXT,
  final_delivery_file_key TEXT,
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (user_id) REFERENCES users(id)
);

INSERT INTO orders_new (
  id, order_code, user_id, customer_name, customer_badge, title, service_type,
  spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code,
  shelf_location, payment_status, assigned_station, print_substage, print_progress_pct,
  layer_progress_label, proof_version, proof_note, preflight_checks_json, qc_checks_json,
  created_at, updated_at
)
SELECT
  id, order_code, user_id, customer_name, customer_badge, title, service_type,
  spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code,
  shelf_location, payment_status, assigned_station, print_substage, print_progress_pct,
  layer_progress_label, proof_version, proof_note, preflight_checks_json, qc_checks_json,
  created_at, updated_at
FROM orders;

DROP TABLE orders;
ALTER TABLE orders_new RENAME TO orders;
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);

-- 3. Add rich Blender/3D workflow card metadata columns to order_messages
ALTER TABLE order_messages ADD COLUMN card_kind TEXT;
ALTER TABLE order_messages ADD COLUMN attachment_file_name TEXT;
ALTER TABLE order_messages ADD COLUMN revision_number INTEGER;

-- 4. Seed sample 3D Design & Polish (.blend) design, order, and chat thread
INSERT OR IGNORE INTO saved_designs (
  id, user_id, title, service_type, file_format, spec_summary, material_or_fabric,
  dimensions_or_dpi, file_size_label, color_option, placement, verified_label,
  verified_subtitle, delivery_mode, polish_goals_json
) VALUES (
  'des_rover_blend', 'usr_michael', 'Capstone Rover Chassis', 'design_polish',
  'BLEND', 'BLEND · Polish + 3D Print', 'Blender Prep + PLA+',
  'Blender scene · Studio prep queued', '6.8 MB', 'Ice Blue PLA', NULL,
  'Blender source (.blend)', 'Apokon Studio refines & sends live 3D proof',
  'polish_and_print', '["Make print-ready","Thicken walls / resize","Add details / flourish"]'
);

INSERT OR IGNORE INTO orders (
  id, order_code, user_id, customer_name, customer_badge, title, service_type,
  spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code,
  shelf_location, payment_status, assigned_station, print_substage, print_progress_pct,
  layer_progress_label, proof_version, proof_note, preflight_checks_json,
  delivery_mode, polish_goals_json, customer_file_name, revised_file_name, revision_number
) VALUES (
  'ord_0243', 'MMR-0243', 'usr_michael', 'Michael A.', 'Repeat buyer',
  'Capstone Rover Chassis', 'design_polish', 'Polish + 3D Print · BLEND',
  1, 549, 'proof_review', 'Proof ready',
  'Rev v1 ready · Inspect 3D model & confirm agreement', '#0243',
  'Shelf A2', 'GCash pending', 'Bambu Lab P1S · Bay 02', 'Slicing', 0,
  'Blender polish v1 ready for review', 'Rev v1',
  'Reinforced wheel-arch mounts to 3.2 mm wall thickness, fixed non-manifold sensor turret seams, and beveled edges for clean support-free printing.',
  '[true,true,true]', 'polish_and_print',
  '["Make print-ready","Thicken walls / resize","Add details / flourish"]',
  'Capstone_Rover_Draft.blend', 'Capstone_Rover_Polished_v1.stl', 1
);

INSERT OR IGNORE INTO order_messages (
  id, order_id, sender_role, sender_name, body,
  card_kind, proof_card_title, proof_card_subtitle, proof_approved,
  attachment_file_name, revision_number
) VALUES
  (
    'msg_blend_1', 'ord_0243', 'customer', 'Michael A.',
    'Hi MMR Printing! Sent my Capstone_Rover_Draft.blend — could you thicken the chassis walls, clean the camera turret mesh, and add beveled details?',
    'blend_source', 'Capstone_Rover_Draft.blend',
    'Polish + 3D Print · Make print-ready · Thicken walls / resize · Add details / flourish',
    0, 'Capstone_Rover_Draft.blend', NULL
  ),
  (
    'msg_blend_2', 'ord_0243', 'studio', 'MMR Printing',
    'Edited your .blend in Blender! We reinforced the wheel mounts to 3.2 mm, fixed all non-manifold edges, and added beveled turret accents. Inspect the live 3D revision below and confirm the Design Agreement when ready.',
    '3d_revision', 'Capstone Rover Chassis · Rev v1',
    '128 × 92 × 46 mm · Polished Blender export (.stl)',
    0, 'Capstone_Rover_Polished_v1.stl', 1
  );

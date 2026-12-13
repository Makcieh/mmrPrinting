-- Seed data matching the MMR Printing Stitch prototype

INSERT OR IGNORE INTO users (id, full_name, email, password_hash, role, customer_tag) VALUES
  ('usr_michael', 'Michael Alcantara', 'michael@example.com', 'demo', 'customer', 'Repeat buyer'),
  ('usr_carla', 'Carla Reyes', 'carla@example.com', 'demo', 'customer', 'Student'),
  ('usr_joshua', 'Joshua Mendoza', 'joshua@example.com', 'demo', 'customer', 'Verified'),
  ('usr_admin', 'MMR Studio Admin', 'admin@mmrprinting.ph', 'demo', 'admin', 'Studio');

INSERT OR IGNORE INTO saved_designs (
  id, user_id, title, service_type, file_format, spec_summary, material_or_fabric,
  dimensions_or_dpi, file_size_label, color_option, placement, verified_label, verified_subtitle
) VALUES
  ('des_wave', 'usr_michael', 'Wave desk organizer', '3d_printing', 'STL', 'STL · 120 × 66 × 54 mm', 'PLA+', '120 × 66 × 54 mm', '4.2 MB', 'Ice Blue PLA', NULL, 'Manifold mesh', 'Ready for slicing'),
  ('des_campus_tee', 'usr_michael', 'Campus tee artwork', 'tshirt_printing', 'PNG', 'PNG · 300 DPI · DTF Print', '100% Cotton', '300 DPI · Transparent background', '2.6 MB', 'Jet Black', 'Chest', 'High-res artwork', '300 DPI · Ready for print'),
  ('des_keycap', 'usr_michael', 'Keycap prototype', '3d_printing', '3MF', '3MF · 18 × 18 × 12 mm', 'Resin', '18 × 18 × 12 mm', '1.9 MB', 'Ice Blue PLA', NULL, 'Manifold mesh', 'Ready for slicing'),
  ('des_sensor', 'usr_michael', 'Capstone sensor case', '3d_printing', 'STL', 'STL · 94 × 72 × 42 mm', 'PETG', '94 × 72 × 42 mm', '3.4 MB', 'Matte Slate PETG', NULL, 'Manifold mesh', 'Ready for slicing');

INSERT OR IGNORE INTO shop_products (id, title, service_type, category, material_spec, price_php, rating, review_count, photo_preset, is_live) VALUES
  ('prod_cyber_ronin', 'Cyber Ronin Tee', 'tshirt_printing', 'Anime', 'DTF · Black Cotton', 399, 4.9, 64, 'anime_tee', 1),
  ('prod_stark_crest', 'Stark Crest Tee', 'tshirt_printing', 'Marvel', 'DTF · Charcoal Tee', 399, 4.8, 51, 'marvel_tee', 1),
  ('prod_iot_case', 'IoT Sensor Case', '3d_printing', 'Capstone', 'PETG · Vented Mount', 299, 5.0, 29, 'capstone_case', 1),
  ('prod_gear_kit', 'Planetary Gear Kit', '3d_printing', 'DIY', 'PLA+ · Matte Slate', 189, 4.8, 44, 'diy_gear', 1),
  ('prod_tagum_grid', 'Tagum Grid Tee', 'tshirt_printing', 'Streetwear', 'Puff Print · Off-White', 449, 4.9, 38, 'streetwear_tee', 1),
  ('prod_ridge_campus', 'Ridge Campus Tee', 'tshirt_printing', 'Minimalist', 'Screen Print · Black', 349, 4.7, 82, 'minimalist_tee', 1),
  ('prod_wave_org', 'Wave Organizer', '3d_printing', 'Desk Setup', 'PLA · Slate Blue', 249, 4.9, 57, 'desk_organizer', 1),
  ('prod_keycap_set', 'Artisan Keycap Set', '3d_printing', 'Keycaps & Tech', 'Resin · 4-Key Pack', 279, 4.9, 33, 'keycap_set', 1);

INSERT OR IGNORE INTO orders (
  id, order_code, user_id, customer_name, customer_badge, title, service_type,
  spec_summary, quantity, price_php, status, status_label, eta_or_note, pickup_code,
  shelf_location, payment_status, assigned_station, print_substage, print_progress_pct,
  layer_progress_label, proof_version, proof_note
) VALUES
  ('ord_0241', 'MMR-0241', 'usr_michael', 'Michael A.', 'Repeat buyer', 'Campus tee', 'tshirt_printing', '1× Black Cotton Tee (L)', 1, 349, 'proof_review', 'Proof ready', 'Front print · Black tee', '#0241', 'Shelf A1', 'GCash pending', 'DTF Heat Press · Station A', 'Slicing', 0, 'Pre-press proof review', 'Proof v2', 'Mockup centered on front chest (10 × 10 cm). Please confirm so we can queue your tee for printing.'),
  ('ord_0238', 'MMR-0238', 'usr_michael', 'Michael A.', 'Repeat buyer', 'Wave organizer', '3d_printing', 'PLA · Slate Blue', 1, 249, 'printing', 'Printing', 'Est. ready tomorrow, 2 PM', '#0238', 'Bay 01', 'Paid · GCash', 'Prusa MK4 · Bay 01', 'Printing', 64, 'Layer 124 / 196 · ~45m left', 'Proof v1', 'Slicing confirmed in PLA Slate Blue.'),
  ('ord_0235', 'MMR-0235', 'usr_michael', 'Michael A.', 'Repeat buyer', 'Cyber Ronin Tee', 'tshirt_printing', 'Black (M)', 1, 399, 'pickup_ready', 'Pickup ready', 'Ready at Apokon, Tagum', '#0235', 'Shelf B1', 'Paid · GCash', 'DTF Heat Press · Station A', 'Cooling / QC', 100, 'QC passed · Ready for pickup', 'Proof v1', 'Printed and inspected.'),
  ('ord_0229', 'MMR-0229', 'usr_michael', 'Michael A.', 'Repeat buyer', 'Artisan Keycaps', '3d_printing', 'Resin · 4-Key Pack', 1, 279, 'completed', 'Picked up', 'Completed at Apokon Studio', '#0229', 'Released', 'Paid · Cash', 'Prusa MK4 · Bay 01', 'Cooling / QC', 100, 'Released', 'Proof v1', 'Order picked up.'),
  ('ord_0244', 'MMR-0244', 'usr_carla', 'Carla R.', 'Student', 'IoT Enclosure Case', '3d_printing', 'Matte Black PLA · 0.20mm', 2, 598, 'printing', 'Printing', 'Est. ready today, 5 PM', '#0244', 'Bay 02', 'Paid · GCash', 'Bambu Lab P1S · Bay 02', 'Printing', 72, 'Layer 142 / 196 · ~38m left', 'Proof v1', 'Port tolerances checked.'),
  ('ord_0239', 'MMR-0239', 'usr_joshua', 'Joshua M.', 'Verified', 'Cyber Ronin Tee', 'tshirt_printing', 'Size M · Qty 2', 2, 798, 'pickup_ready', 'Pickup ready', 'Ready at Apokon, Tagum', 'MMR-0239', 'Shelf B2', 'Paid · GCash', 'DTF Heat Press · Station A', 'Cooling / QC', 100, 'Bagged & tagged', 'Proof v1', 'Ready on Shelf B2.');

INSERT OR IGNORE INTO order_messages (id, order_id, sender_role, sender_name, body, proof_card_title, proof_card_subtitle, proof_approved) VALUES
  ('msg_1', 'ord_0241', 'studio', 'MMR Printing', 'Hi Michael! We adjusted the front print for your black tee. Here’s the updated proof.', 'Campus tee · Proof v2', 'Front print · Black tee', 0),
  ('msg_2', 'ord_0241', 'customer', 'Michael A.', 'Looks good! Can I pick up in Apokon on Saturday?', NULL, NULL, 0),
  ('msg_3', 'ord_0241', 'studio', 'MMR Printing', 'Yes. We’ll confirm the pickup time once your order is scheduled.', NULL, NULL, 0),
  ('msg_4', 'ord_0244', 'customer', 'Carla R.', 'Is PETG matte black available for the 2nd case?', NULL, NULL, 0),
  ('msg_5', 'ord_0239', 'customer', 'Joshua M.', 'Thank you! I will drop by around 3 PM.', NULL, NULL, 0);

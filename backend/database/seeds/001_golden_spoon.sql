-- Deterministic, repeatable development data. Demo Firebase UIDs are labels only;
-- they are not authenticated Firebase accounts. See database/README.md.
BEGIN;

INSERT INTO restaurants (id, name, description, status) VALUES
('10000000-0000-4000-8000-000000000001', 'Golden Spoon Restaurant', 'Cambodian comfort food and neighborhood favorites.', 'active')
ON CONFLICT (id) DO UPDATE SET name = EXCLUDED.name, description = EXCLUDED.description, status = EXCLUDED.status, updated_at = NOW();

INSERT INTO branches (id, restaurant_id, name, address, phone, status) VALUES
('20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', 'Boeung Keng Kang', 'Street 63, BKK 1, Phnom Penh', '+855 23 555 0101', 'active'),
('20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 'Toul Kork', 'Street 315, Toul Kork, Phnom Penh', '+855 23 555 0102', 'active')
ON CONFLICT (id) DO UPDATE SET restaurant_id = EXCLUDED.restaurant_id, name = EXCLUDED.name, address = EXCLUDED.address, phone = EXCLUDED.phone, status = EXCLUDED.status, updated_at = NOW();

-- DEMO_ONLY UIDs are not provisioned in Firebase and cannot sign in.
INSERT INTO users (id, firebase_uid, email, full_name, phone) VALUES
('30000000-0000-4000-8000-000000000001', 'DEMO_ONLY_golden_spoon_manager', 'manager.demo@example.invalid', 'Sokha Chan', '+855 12 000 001'),
('30000000-0000-4000-8000-000000000002', 'DEMO_ONLY_golden_spoon_cashier', 'cashier.demo@example.invalid', 'Dara Vann', '+855 12 000 002'),
('30000000-0000-4000-8000-000000000003', 'DEMO_ONLY_golden_spoon_customer', 'customer.demo@example.invalid', 'Maly Sok', '+855 12 000 003')
ON CONFLICT (id) DO UPDATE SET firebase_uid = EXCLUDED.firebase_uid, email = EXCLUDED.email, full_name = EXCLUDED.full_name, phone = EXCLUDED.phone, updated_at = NOW();

INSERT INTO restaurant_memberships (id, user_id, restaurant_id, branch_id, role, status) VALUES
('40000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', NULL, 'manager', 'active'),
('40000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'cashier', 'active')
ON CONFLICT (id) DO UPDATE SET user_id = EXCLUDED.user_id, restaurant_id = EXCLUDED.restaurant_id, branch_id = EXCLUDED.branch_id, role = EXCLUDED.role, status = EXCLUDED.status;

INSERT INTO categories (id, restaurant_id, name, description, sort_order, is_active) VALUES
('50000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', 'Khmer Favorites', 'Traditional Cambodian meals.', 1, TRUE),
('50000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 'Noodles and Rice', 'Hearty everyday dishes.', 2, TRUE),
('50000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', 'Drinks and Sweets', 'Coffee, refreshments, and dessert.', 3, TRUE)
ON CONFLICT (id) DO UPDATE SET restaurant_id = EXCLUDED.restaurant_id, name = EXCLUDED.name, description = EXCLUDED.description, sort_order = EXCLUDED.sort_order, is_active = EXCLUDED.is_active, updated_at = NOW();

INSERT INTO menu_items (id, category_id, name, description, image_url, is_active) VALUES
('60000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000001', 'Fish Amok', 'Steamed freshwater fish with kroeung and coconut.', NULL, TRUE),
('60000000-0000-4000-8000-000000000002', '50000000-0000-4000-8000-000000000001', 'Beef Lok Lak', 'Peppery stir-fried beef with lime dipping sauce.', NULL, TRUE),
('60000000-0000-4000-8000-000000000003', '50000000-0000-4000-8000-000000000002', 'Nom Banh Chok', 'Khmer rice noodles with green fish curry.', NULL, TRUE),
('60000000-0000-4000-8000-000000000004', '50000000-0000-4000-8000-000000000003', 'Khmer Iced Coffee', 'Strong coffee with condensed milk.', NULL, TRUE),
('60000000-0000-4000-8000-000000000005', '50000000-0000-4000-8000-000000000003', 'Num Ansom Chek', 'Sticky rice and banana wrapped in banana leaf.', NULL, TRUE)
ON CONFLICT (id) DO UPDATE SET category_id = EXCLUDED.category_id, name = EXCLUDED.name, description = EXCLUDED.description, image_url = EXCLUDED.image_url, is_active = EXCLUDED.is_active, updated_at = NOW();

INSERT INTO branch_menu_items (id, branch_id, menu_item_id, price, currency, is_available) VALUES
('70000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000001', 4.00, 'USD', TRUE),
('70000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000002', 22000, 'KHR', TRUE),
('70000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000003', 15000, 'KHR', TRUE),
('70000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000004', 1.50, 'USD', TRUE),
('70000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000005', 6000, 'KHR', TRUE),
('70000000-0000-4000-8000-000000000006', '20000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000001', 18000, 'KHR', TRUE),
('70000000-0000-4000-8000-000000000007', '20000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000002', 5.50, 'USD', TRUE),
('70000000-0000-4000-8000-000000000008', '20000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000003', 16000, 'KHR', FALSE),
('70000000-0000-4000-8000-000000000009', '20000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000004', 6500, 'KHR', TRUE),
('70000000-0000-4000-8000-000000000010', '20000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000005', 1.75, 'USD', TRUE)
ON CONFLICT (id) DO UPDATE SET branch_id = EXCLUDED.branch_id, menu_item_id = EXCLUDED.menu_item_id, price = EXCLUDED.price, currency = EXCLUDED.currency, is_available = EXCLUDED.is_available, updated_at = NOW();

INSERT INTO modifiers (id, menu_item_id, name, additional_price, currency, is_available) VALUES
('80000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000001', 'Extra coconut cream', 0.50, 'USD', TRUE),
('80000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000002', 'Extra beef', 5000, 'KHR', TRUE),
('80000000-0000-4000-8000-000000000003', '60000000-0000-4000-8000-000000000003', 'Extra noodles', 0.50, 'USD', TRUE)
ON CONFLICT (id) DO UPDATE SET menu_item_id = EXCLUDED.menu_item_id, name = EXCLUDED.name, additional_price = EXCLUDED.additional_price, currency = EXCLUDED.currency, is_available = EXCLUDED.is_available;

INSERT INTO restaurant_tables (id, branch_id, table_number, capacity, status, qr_code_token) VALUES
('90000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'A1', 2, 'occupied', '91000000-0000-4000-8000-000000000001'),
('90000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001', 'A2', 4, 'available', '91000000-0000-4000-8000-000000000002'),
('90000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002', 'B1', 4, 'available', '91000000-0000-4000-8000-000000000003')
ON CONFLICT (id) DO UPDATE SET branch_id = EXCLUDED.branch_id, table_number = EXCLUDED.table_number, capacity = EXCLUDED.capacity, status = EXCLUDED.status;

INSERT INTO kitchen_stations (id, branch_id, name, description, is_active) VALUES
('a0000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'Hot Kitchen', 'Stir-fry and hot dishes.', TRUE),
('a0000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001', 'Drinks', 'Coffee and cold drinks.', TRUE),
('a0000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000002', 'Main Kitchen', 'All-day meal preparation.', TRUE)
ON CONFLICT (id) DO UPDATE SET branch_id = EXCLUDED.branch_id, name = EXCLUDED.name, description = EXCLUDED.description, is_active = EXCLUDED.is_active;

INSERT INTO ingredients (id, restaurant_id, name, unit, is_active) VALUES
('b0000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001', 'Freshwater fish', 'kg', TRUE),
('b0000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 'Coconut milk', 'liter', TRUE),
('b0000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', 'Beef', 'kg', TRUE),
('b0000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000001', 'Rice noodles', 'kg', TRUE),
('b0000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000001', 'Coffee beans', 'kg', TRUE)
ON CONFLICT (id) DO UPDATE SET restaurant_id = EXCLUDED.restaurant_id, name = EXCLUDED.name, unit = EXCLUDED.unit, is_active = EXCLUDED.is_active;

INSERT INTO inventory (id, branch_id, ingredient_id, quantity, low_stock_threshold) VALUES
('c0000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 12.000, 3.000),
('c0000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000002', 4.500, 2.000),
('c0000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000003', 8.000, 2.000),
('c0000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 2.000, 3.000),
('c0000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000004', 6.000, 2.000),
('c0000000-0000-4000-8000-000000000006', '20000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000005', 1.200, 1.000)
ON CONFLICT (id) DO UPDATE SET branch_id = EXCLUDED.branch_id, ingredient_id = EXCLUDED.ingredient_id, quantity = EXCLUDED.quantity, low_stock_threshold = EXCLUDED.low_stock_threshold, updated_at = NOW();

INSERT INTO menu_item_ingredients (id, menu_item_id, ingredient_id, quantity_required) VALUES
('d0000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 0.180),
('d0000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000002', 0.080),
('d0000000-0000-4000-8000-000000000003', '60000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000003', 0.200),
('d0000000-0000-4000-8000-000000000004', '60000000-0000-4000-8000-000000000003', 'b0000000-0000-4000-8000-000000000004', 0.150),
('d0000000-0000-4000-8000-000000000005', '60000000-0000-4000-8000-000000000004', 'b0000000-0000-4000-8000-000000000005', 0.020)
ON CONFLICT (id) DO UPDATE SET menu_item_id = EXCLUDED.menu_item_id, ingredient_id = EXCLUDED.ingredient_id, quantity_required = EXCLUDED.quantity_required;

INSERT INTO orders (id, branch_id, user_id, table_id, order_number, order_type, status, currency, subtotal, tax_amount, service_charge, discount_amount, total, delivery_address, customer_note) VALUES
('e0000000-0000-4000-8000-000000000001', '20000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000003', '90000000-0000-4000-8000-000000000001', 'GS-BKK1-0001', 'dine_in', 'completed', 'USD', 4.50, 0, 0, 0, 4.50, NULL, 'Less spicy, please.'),
('e0000000-0000-4000-8000-000000000002', '20000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003', NULL, 'GS-TK-0001', 'pickup', 'preparing', 'KHR', 22000, 0, 0, 0, 22000, NULL, 'Pickup at the front counter.'),
('e0000000-0000-4000-8000-000000000003', '20000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000003', NULL, 'GS-BKK1-0002', 'delivery', 'placed', 'KHR', 15000, 0, 0, 0, 15000, 'House 12, Street 310, Phnom Penh', NULL)
ON CONFLICT (id) DO UPDATE SET branch_id = EXCLUDED.branch_id, user_id = EXCLUDED.user_id, table_id = EXCLUDED.table_id, order_number = EXCLUDED.order_number, order_type = EXCLUDED.order_type, status = EXCLUDED.status, currency = EXCLUDED.currency, subtotal = EXCLUDED.subtotal, tax_amount = EXCLUDED.tax_amount, service_charge = EXCLUDED.service_charge, discount_amount = EXCLUDED.discount_amount, total = EXCLUDED.total, delivery_address = EXCLUDED.delivery_address, customer_note = EXCLUDED.customer_note, updated_at = NOW();

INSERT INTO order_items (id, order_id, menu_item_id, kitchen_station_id, item_name, unit_price, quantity, line_total, preparation_status, special_instructions) VALUES
('f0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', '60000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'Fish Amok', 4.50, 1, 4.50, 'served', 'Less spicy, please.'),
('f0000000-0000-4000-8000-000000000002', 'e0000000-0000-4000-8000-000000000002', '60000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000003', 'Beef Lok Lak', 22000, 1, 22000, 'preparing', NULL),
('f0000000-0000-4000-8000-000000000003', 'e0000000-0000-4000-8000-000000000003', '60000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000001', 'Nom Banh Chok', 15000, 1, 15000, 'pending', NULL)
ON CONFLICT (id) DO UPDATE SET order_id = EXCLUDED.order_id, menu_item_id = EXCLUDED.menu_item_id, kitchen_station_id = EXCLUDED.kitchen_station_id, item_name = EXCLUDED.item_name, unit_price = EXCLUDED.unit_price, quantity = EXCLUDED.quantity, line_total = EXCLUDED.line_total, preparation_status = EXCLUDED.preparation_status, special_instructions = EXCLUDED.special_instructions;

INSERT INTO order_item_modifiers (id, order_item_id, modifier_id, modifier_name, additional_price) VALUES
('a1000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000001', '80000000-0000-4000-8000-000000000001', 'Extra coconut cream', 0.50)
ON CONFLICT (id) DO UPDATE SET order_item_id = EXCLUDED.order_item_id, modifier_id = EXCLUDED.modifier_id, modifier_name = EXCLUDED.modifier_name, additional_price = EXCLUDED.additional_price;

INSERT INTO order_history (id, order_id, changed_by, status, note) VALUES
('a2000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', 'placed', 'Order received.'),
('a2000000-0000-4000-8000-000000000002', 'e0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', 'accepted', 'Kitchen accepted the order.'),
('a2000000-0000-4000-8000-000000000003', 'e0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', 'preparing', 'Preparation started.'),
('a2000000-0000-4000-8000-000000000004', 'e0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', 'ready', 'Ready to serve.'),
('a2000000-0000-4000-8000-000000000005', 'e0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', 'completed', 'Served to customer.'),
('a2000000-0000-4000-8000-000000000006', 'e0000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', 'placed', 'Pickup order received.'),
('a2000000-0000-4000-8000-000000000007', 'e0000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', 'accepted', 'Order accepted.'),
('a2000000-0000-4000-8000-000000000008', 'e0000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', 'preparing', 'Kitchen is preparing the order.'),
('a2000000-0000-4000-8000-000000000009', 'e0000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000002', 'placed', 'Delivery order received.')
ON CONFLICT (id) DO UPDATE SET order_id = EXCLUDED.order_id, changed_by = EXCLUDED.changed_by, status = EXCLUDED.status, note = EXCLUDED.note;

INSERT INTO payments (id, order_id, amount, currency, payment_method, status, transaction_reference, paid_at) VALUES
('a3000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', 4.50, 'USD', 'cash', 'paid', 'DEMO-CASH-0001', TIMESTAMPTZ '2025-01-15 12:00:00+07'),
('a3000000-0000-4000-8000-000000000002', 'e0000000-0000-4000-8000-000000000002', 22000, 'KHR', 'qr_payment', 'pending', 'DEMO-QR-0002', NULL),
('a3000000-0000-4000-8000-000000000003', 'e0000000-0000-4000-8000-000000000003', 15000, 'KHR', 'digital_wallet', 'failed', 'DEMO-WALLET-0003', NULL)
ON CONFLICT (id) DO UPDATE SET order_id = EXCLUDED.order_id, amount = EXCLUDED.amount, currency = EXCLUDED.currency, payment_method = EXCLUDED.payment_method, status = EXCLUDED.status, transaction_reference = EXCLUDED.transaction_reference, paid_at = EXCLUDED.paid_at;

INSERT INTO inventory_transactions (id, inventory_id, transaction_type, quantity, note, created_by) VALUES
('a4000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'stock_in', 15.000, 'Opening development stock.', '30000000-0000-4000-8000-000000000001'),
('a4000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002', 'stock_in', 6.000, 'Opening development stock.', '30000000-0000-4000-8000-000000000001'),
('a4000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000003', 'waste', 0.500, 'Spoiled trim during prep.', '30000000-0000-4000-8000-000000000002'),
('a4000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000006', 'adjustment', 0.200, 'Cycle count correction; direction not encoded by schema.', '30000000-0000-4000-8000-000000000001'),
('a4000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000001', 'stock_out', 3.000, 'Development usage after opening stock.', '30000000-0000-4000-8000-000000000002'),
('a4000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000002', 'stock_out', 1.500, 'Development usage after opening stock.', '30000000-0000-4000-8000-000000000002'),
('a4000000-0000-4000-8000-000000000007', 'c0000000-0000-4000-8000-000000000003', 'stock_in', 8.500, 'Opening development stock before recorded waste.', '30000000-0000-4000-8000-000000000001'),
('a4000000-0000-4000-8000-000000000008', 'c0000000-0000-4000-8000-000000000004', 'stock_in', 2.000, 'Opening development stock.', '30000000-0000-4000-8000-000000000001'),
('a4000000-0000-4000-8000-000000000009', 'c0000000-0000-4000-8000-000000000005', 'stock_in', 6.000, 'Opening development stock.', '30000000-0000-4000-8000-000000000001'),
('a4000000-0000-4000-8000-000000000010', 'c0000000-0000-4000-8000-000000000006', 'stock_in', 1.000, 'Opening development stock; adjustment direction is unavailable in schema.', '30000000-0000-4000-8000-000000000001')
ON CONFLICT (id) DO UPDATE SET inventory_id = EXCLUDED.inventory_id, transaction_type = EXCLUDED.transaction_type, quantity = EXCLUDED.quantity, note = EXCLUDED.note, created_by = EXCLUDED.created_by;

COMMIT;

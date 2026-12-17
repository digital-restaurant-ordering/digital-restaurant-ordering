-- Run the following prepared statements sequentially on ONE PostgreSQL client inside
-- BEGIN/COMMIT. On any validation or insert failure, ROLLBACK the whole transaction.

-- 1. Validate branch is active. $1 branch_id. Result: branch/restaurant IDs or no row.
SELECT id, restaurant_id FROM branches
WHERE id = $1 AND status = 'active' FOR SHARE;

-- 2. Validate and lock every requested branch menu item using JSON input.
-- $1 branch_id, $2 JSON array [{"menu_item_id":"uuid","quantity":1}].
-- Result: authoritative name, price, currency and availability. Reject unless every requested
-- item appears exactly once, quantity > 0, and all currencies match. The app also validates
-- requested modifiers against step 3 and computes all amounts from these returned values.
SELECT x.menu_item_id, x.quantity, mi.name AS item_name,
       bmi.id AS branch_menu_item_id, bmi.price AS unit_price, bmi.currency,
       bmi.is_available
FROM jsonb_to_recordset($2::jsonb) AS x(menu_item_id uuid, quantity integer)
JOIN menu_items mi ON mi.id = x.menu_item_id AND mi.is_active
JOIN categories c ON c.id = mi.category_id AND c.is_active
JOIN branches b ON b.id = $1 AND b.restaurant_id = c.restaurant_id AND b.status = 'active'
JOIN branch_menu_items bmi ON bmi.branch_id = b.id AND bmi.menu_item_id = mi.id
WHERE bmi.is_available
FOR SHARE OF bmi, mi;

-- 3. Validate modifiers for one menu item. $1 item_id, $2 uuid[] requested modifier ids.
-- Result: available names/prices. Reject any missing ID; validate currency matches item/order.
SELECT id, menu_item_id, name, additional_price, currency
FROM modifiers
WHERE menu_item_id = $1 AND id = ANY($2::uuid[]) AND is_available
ORDER BY id
FOR SHARE;

-- 4. Create order after the application has calculated subtotal, tax, service charge, discount,
-- and total from locked authoritative prices. $1 branch, $2 authenticated user row id,
-- $3 table_id (null except dine_in), $4 generated order_number, $5 order_type,
-- $6 currency, $7 subtotal, $8 tax, $9 service, $10 discount, $11 total,
-- $12 delivery address (required only for delivery), $13 customer note.
-- Result: inserted order. DB constraints validate required table/address and arithmetic bounds.
INSERT INTO orders (branch_id, user_id, table_id, order_number, order_type, currency,
  subtotal, tax_amount, service_charge, discount_amount, total, delivery_address, customer_note)
VALUES ($1, $2, $3, $4, $5, $6, $7, COALESCE($8, 0), COALESCE($9, 0),
  COALESCE($10, 0), $11, $12, $13)
RETURNING id, order_number, status, currency, subtotal, tax_amount, service_charge, discount_amount, total;

-- 5. Insert each item snapshot using authoritative step 2 results.
-- $1 order_id, $2 item_id, $3 station_id (nullable), $4 returned item_name,
-- $5 branch price, $6 validated quantity, $7 backend-calculated line total, $8 instructions.
-- Result: order item id; use it for modifier snapshots in step 6.
INSERT INTO order_items (order_id, menu_item_id, kitchen_station_id, item_name,
  unit_price, quantity, line_total, special_instructions)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
RETURNING id, item_name, unit_price, quantity, line_total;

-- 6. Insert selected modifier snapshots. $1 order_item_id, $2 modifier_id,
-- $3 returned modifier name, $4 returned additional_price. Result: snapshot row.
INSERT INTO order_item_modifiers (order_item_id, modifier_id, modifier_name, additional_price)
VALUES ($1, $2, $3, $4)
RETURNING id, modifier_name, additional_price;

-- 6a. Recalculate authoritative order subtotal and total from persisted line snapshots.
-- $1 order_id, $2 backend-calculated tax, $3 backend-calculated service charge,
-- $4 backend-authorized discount. The service chooses modifier treatment and fee policy; this SQL
-- sums backend-produced line_total values and enforces the migration's discount bound.
WITH item_totals AS (
  SELECT order_id, SUM(line_total) AS subtotal
  FROM order_items WHERE order_id = $1 GROUP BY order_id
)
UPDATE orders o
SET subtotal = t.subtotal, tax_amount = $2, service_charge = $3,
    discount_amount = $4, total = t.subtotal + $2 + $3 - $4, updated_at = NOW()
FROM item_totals t
WHERE o.id = $1 AND t.subtotal >= 0 AND $2 >= 0 AND $3 >= 0
  AND $4 >= 0 AND $4 <= t.subtotal + $2 + $3
RETURNING o.id, o.subtotal, o.tax_amount, o.service_charge, o.discount_amount, o.total;
-- No aggregate row means the order had no items: reject and ROLLBACK.

-- 7. Record initial lifecycle state. $1 order_id, $2 authenticated users.id, $3 note.
-- Result: history row. Commit only after all steps succeed.
INSERT INTO order_history (order_id, changed_by, status, note)
VALUES ($1, $2, 'placed', $3)
RETURNING id, order_id, status, created_at;

-- Customer's order list. $1 authenticated users.id, $2 limit, $3 offset.
-- Result: own orders only; never accept user_id from the request as authority.
SELECT id, branch_id, order_number, order_type, status, currency, total, created_at
FROM orders WHERE user_id = $1 ORDER BY created_at DESC, id DESC
LIMIT $2 OFFSET $3;

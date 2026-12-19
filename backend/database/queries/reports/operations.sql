-- Common parameters: $1 from timestamptz inclusive, $2 until timestamptz exclusive,
-- $3 optional restaurant UUID, $4 optional branch UUID.

-- Orders by status and currency. Orders table currency/total describes the placed order, not cash received.
SELECT o.status, o.currency, COUNT(*) AS order_count, SUM(o.total) AS order_total
FROM orders o JOIN branches b ON b.id = o.branch_id
WHERE o.created_at >= $1 AND o.created_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY o.status, o.currency ORDER BY o.status, o.currency;

-- Average order value from actually paid payment records. First aggregate payment amounts per order
-- to avoid counting an order multiple times when it has multiple successful payment records.
SELECT paid.currency, COUNT(*) AS paid_orders,
       AVG(paid.paid_total) AS average_paid_order_value,
       SUM(paid.paid_total) AS paid_revenue
FROM (
  SELECT o.id, p.currency, SUM(p.amount) AS paid_total
  FROM orders o JOIN branches b ON b.id = o.branch_id
  JOIN payments p ON p.order_id = o.id AND p.status = 'paid'
  WHERE p.paid_at >= $1 AND p.paid_at < $2
    AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
  GROUP BY o.id, p.currency
) paid
GROUP BY paid.currency ORDER BY paid.currency;

-- Best-selling food by quantity and item line value on orders with a paid payment.
-- This is not net payment revenue: item/category payment allocation is not represented in the schema.
-- EXISTS avoids duplicating order_items when an order has multiple payment rows.
SELECT oi.menu_item_id, oi.item_name, o.currency,
       SUM(oi.quantity) AS units_sold, SUM(oi.line_total) AS order_line_value
FROM order_items oi JOIN orders o ON o.id = oi.order_id JOIN branches b ON b.id = o.branch_id
WHERE o.created_at >= $1 AND o.created_at < $2 AND o.status NOT IN ('canceled', 'refunded')
  AND EXISTS (SELECT 1 FROM payments p WHERE p.order_id = o.id AND p.status = 'paid'
              AND p.paid_at >= $1 AND p.paid_at < $2)
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY oi.menu_item_id, oi.item_name, o.currency
ORDER BY units_sold DESC, oi.item_name;

-- Sales by current category. Category association is current, not snapshotted on order_items;
-- moving a menu item between categories can reclassify historical sales.
SELECT c.id AS category_id, c.name AS category_name, o.currency,
       SUM(oi.quantity) AS units_sold, SUM(oi.line_total) AS order_line_value
FROM order_items oi JOIN orders o ON o.id = oi.order_id JOIN branches b ON b.id = o.branch_id
JOIN menu_items mi ON mi.id = oi.menu_item_id JOIN categories c ON c.id = mi.category_id
WHERE o.created_at >= $1 AND o.created_at < $2 AND o.status NOT IN ('canceled', 'refunded')
  AND EXISTS (SELECT 1 FROM payments p WHERE p.order_id = o.id AND p.status = 'paid'
              AND p.paid_at >= $1 AND p.paid_at < $2)
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY c.id, c.name, o.currency ORDER BY order_line_value DESC;

-- Customer ordering statistics. Revenue is split by currency and counts only paid payment records.
SELECT u.id AS user_id, u.full_name, o.currency,
       COUNT(DISTINCT o.id) AS order_count,
       COALESCE(SUM(paid.amount), 0) AS paid_amount
FROM users u JOIN orders o ON o.user_id = u.id JOIN branches b ON b.id = o.branch_id
LEFT JOIN payments paid ON paid.order_id = o.id AND paid.status = 'paid'
  AND paid.paid_at >= $1 AND paid.paid_at < $2
WHERE o.created_at >= $1 AND o.created_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY u.id, u.full_name, o.currency ORDER BY order_count DESC, u.full_name;

-- Low-stock ingredients. $1 optional restaurant UUID, $2 optional branch UUID.
-- Result: branch inventory at or below threshold, with units.
SELECT r.name AS restaurant_name, b.id AS branch_id, b.name AS branch_name,
       g.id AS ingredient_id, g.name AS ingredient_name, g.unit,
       i.quantity, i.low_stock_threshold, i.updated_at
FROM inventory i JOIN branches b ON b.id = i.branch_id
JOIN restaurants r ON r.id = b.restaurant_id
JOIN ingredients g ON g.id = i.ingredient_id
WHERE i.quantity <= i.low_stock_threshold
  AND ($1::uuid IS NULL OR r.id = $1) AND ($2::uuid IS NULL OR b.id = $2)
ORDER BY r.name, b.name, g.name;

-- Inventory transaction history. $1 from, $2 until, $3 optional restaurant, $4 optional branch.
SELECT r.name AS restaurant_name, b.name AS branch_name, g.name AS ingredient_name,
       g.unit, it.transaction_type, it.quantity, it.note, it.created_by, it.created_at
FROM inventory_transactions it JOIN inventory i ON i.id = it.inventory_id
JOIN branches b ON b.id = i.branch_id JOIN restaurants r ON r.id = b.restaurant_id
JOIN ingredients g ON g.id = i.ingredient_id
WHERE it.created_at >= $1 AND it.created_at < $2
  AND ($3::uuid IS NULL OR r.id = $3) AND ($4::uuid IS NULL OR b.id = $4)
ORDER BY it.created_at DESC, it.id DESC;

-- Kitchen preparation statistics, grouped by station/state. $1 date start, $2 date end,
-- $3 optional restaurant, $4 optional branch. Includes items whose station is unassigned.
SELECT b.name AS branch_name, COALESCE(s.name, 'Unassigned') AS station_name,
       oi.preparation_status, COUNT(*) AS item_lines, SUM(oi.quantity) AS item_units
FROM order_items oi JOIN orders o ON o.id = oi.order_id
JOIN branches b ON b.id = o.branch_id
LEFT JOIN kitchen_stations s ON s.id = oi.kitchen_station_id
WHERE o.created_at >= $1 AND o.created_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY b.name, s.name, oi.preparation_status
ORDER BY b.name, station_name, oi.preparation_status;

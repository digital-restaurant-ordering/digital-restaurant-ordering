-- Active kitchen orders for a branch and date window. $1 branch_id, $2 from timestamptz,
-- $3 until timestamptz. Result: pending/active items grouped for kitchen display.
SELECT o.id AS order_id, o.order_number, o.order_type, o.status AS order_status,
       o.created_at AS order_created_at, s.id AS station_id, s.name AS station_name,
       oi.id AS order_item_id, oi.item_name, oi.quantity, oi.special_instructions,
       oi.preparation_status
FROM orders o
JOIN order_items oi ON oi.order_id = o.id
LEFT JOIN kitchen_stations s ON s.id = oi.kitchen_station_id
WHERE o.branch_id = $1 AND o.created_at >= $2 AND o.created_at < $3
  AND o.status IN ('placed', 'accepted', 'preparing', 'ready')
  AND oi.preparation_status IN ('pending', 'accepted', 'preparing', 'ready')
ORDER BY s.name NULLS LAST, o.created_at, o.order_number, oi.created_at;

-- Pending and ready items separately. $1 branch_id, $2 date start, $3 date end,
-- $4 preparation_status ('pending' or 'ready'). Result: kitchen work queue.
SELECT o.id AS order_id, o.order_number, s.name AS station_name,
       oi.id AS order_item_id, oi.item_name, oi.quantity, oi.preparation_status,
       oi.special_instructions, oi.created_at
FROM orders o JOIN order_items oi ON oi.order_id = o.id
LEFT JOIN kitchen_stations s ON s.id = oi.kitchen_station_id
WHERE o.branch_id = $1 AND o.created_at >= $2 AND o.created_at < $3
  AND oi.preparation_status = $4 AND $4 IN ('pending', 'ready')
ORDER BY oi.created_at, s.name NULLS LAST;

-- Update a single item with compare-and-set semantics. $1 item id, $2 expected, $3 next.
-- Result: updated item; membership and transition permission are checked in the service.
UPDATE order_items SET preparation_status = $3
WHERE id = $1 AND preparation_status = $2
  AND $3 IN ('pending', 'accepted', 'preparing', 'ready', 'served', 'canceled')
RETURNING id, order_id, item_name, preparation_status;

-- orders INSERT: application-calculated totals only. Parameters:
-- $1 branch_id, $2 user_id, $3 table_id, $4 order_number, $5 order_type, $6 currency,
-- $7 subtotal, $8 tax_amount, $9 service_charge, $10 discount_amount, $11 total,
-- $12 delivery_address, $13 customer_note. Result: created order.
-- Run in the order-processing transaction after validating customer, branch, table, items and prices.
INSERT INTO orders (branch_id, user_id, table_id, order_number, order_type, currency,
  subtotal, tax_amount, service_charge, discount_amount, total, delivery_address, customer_note)
VALUES ($1, $2, $3, $4, $5, $6, $7, COALESCE($8, 0), COALESCE($9, 0),
  COALESCE($10, 0), $11, $12, $13)
RETURNING id, branch_id, user_id, table_id, order_number, order_type, status, currency,
  subtotal, tax_amount, service_charge, discount_amount, total, created_at;

-- orders SELECT: $1 order_id. Result: order and customer-owned data; authorize customer/staff first.
SELECT o.id, o.branch_id, o.user_id, o.table_id, o.order_number, o.order_type, o.status,
       o.currency, o.subtotal, o.tax_amount, o.service_charge, o.discount_amount, o.total,
       o.delivery_address, o.customer_note, o.created_at, o.updated_at
FROM orders o WHERE o.id = $1;

-- orders UPDATE: change operational status only through business queries that also add history.
-- Direct status mutation omitted; see business/order_lifecycle.sql. Hard DELETE omitted (history).

-- order_items INSERT: $1 order_id, $2 menu_item_id, $3 kitchen_station_id, $4 item_name snapshot,
-- $5 unit_price snapshot, $6 quantity, $7 line_total computed by backend, $8 instructions.
-- Result: item. Execute in same transaction as order insert.
INSERT INTO order_items (order_id, menu_item_id, kitchen_station_id, item_name,
  unit_price, quantity, line_total, special_instructions)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
RETURNING id, order_id, menu_item_id, kitchen_station_id, item_name, unit_price,
  quantity, line_total, preparation_status;

-- order_items SELECT: $1 order_id. Result: immutable price/name snapshots and current preparation state.
SELECT id, order_id, menu_item_id, kitchen_station_id, item_name, unit_price, quantity,
       line_total, preparation_status, special_instructions, created_at
FROM order_items WHERE order_id = $1 ORDER BY created_at, id;
-- Item UPDATE uses lifecycle/kitchen queries; hard delete omitted to retain order snapshots.

-- order_item_modifiers INSERT: $1 order_item_id, $2 modifier_id, $3 name snapshot, $4 price snapshot.
-- Result: snapshot row. Validate modifier availability and currency against the item/order first.
INSERT INTO order_item_modifiers (order_item_id, modifier_id, modifier_name, additional_price)
VALUES ($1, $2, $3, COALESCE($4, 0))
RETURNING id, order_item_id, modifier_id, modifier_name, additional_price;

-- order_item_modifiers SELECT: $1 order_item_id. Result: historical modifier snapshots.
SELECT id, order_item_id, modifier_id, modifier_name, additional_price
FROM order_item_modifiers WHERE order_item_id = $1 ORDER BY id;
-- Modifier snapshots are immutable; UPDATE/DELETE omitted.

-- order_history INSERT: $1 order_id, $2 changed_by user_id (nullable), $3 valid status, $4 note.
-- Result: audit row. Insert atomically with the corresponding orders.status update.
INSERT INTO order_history (order_id, changed_by, status, note)
VALUES ($1, $2, $3, $4)
RETURNING id, order_id, changed_by, status, note, created_at;

-- order_history SELECT: $1 order_id. Result: chronological lifecycle audit.
SELECT id, order_id, changed_by, status, note, created_at
FROM order_history WHERE order_id = $1 ORDER BY created_at, id;
-- Audit rows are append-only; UPDATE/DELETE omitted.

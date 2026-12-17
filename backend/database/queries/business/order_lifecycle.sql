-- Every transition below must run in a transaction. The application checks the allowed lifecycle
-- and staff membership; the expected current status ($2) prevents stale concurrent updates.
-- $1 order_id, $2 expected current status, $3 desired status, $4 changed_by users.id,
-- $5 note. Result: new order and history row, or no row if another request changed it.
WITH changed AS (
  UPDATE orders SET status = $3, updated_at = NOW()
  WHERE id = $1 AND status = $2
    AND $3 IN ('placed', 'accepted', 'preparing', 'ready', 'completed', 'canceled', 'refunded')
  RETURNING id, status
), audit AS (
  INSERT INTO order_history (order_id, changed_by, status, note)
  SELECT id, $4, status, $5 FROM changed
  RETURNING id, order_id, status, created_at
)
SELECT changed.id AS order_id, changed.status, audit.id AS history_id, audit.created_at
FROM changed JOIN audit ON audit.order_id = changed.id;
-- App-defined transitions: placed->accepted, accepted->preparing, preparing->ready, ready->completed.
-- Cancellation/refund permission conditions are not defined in the migration or README; decide and
-- enforce them in the service before passing the expected/current and desired status parameters.

-- Start/advance kitchen item preparation. $1 order_item_id, $2 expected item status,
-- $3 next item status. Result: updated item or no row on a stale request.
UPDATE order_items SET preparation_status = $3
WHERE id = $1 AND preparation_status = $2
  AND $3 IN ('pending', 'accepted', 'preparing', 'ready', 'served', 'canceled')
RETURNING id, order_id, preparation_status;

-- Accept, prepare, mark ready, or serve item states by supplying a checked expected state above.
-- Keep parent orders.status changes and order_history inserts in the same transaction.

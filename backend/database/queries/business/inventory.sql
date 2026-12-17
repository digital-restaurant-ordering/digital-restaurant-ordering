-- Receive stock. Execute both statements in BEGIN/COMMIT on one client.
-- $1 inventory_id, $2 positive quantity, $3 note, $4 authenticated users.id.
-- UPDATE locks the inventory row and changes quantity atomically; CHECK prevents negative values.
UPDATE inventory SET quantity = quantity + $2, updated_at = NOW()
WHERE id = $1 AND $2 > 0
RETURNING id, quantity;
-- If UPDATE returns no row, abort. Then append ledger row before COMMIT:
INSERT INTO inventory_transactions (inventory_id, transaction_type, quantity, note, created_by)
VALUES ($1, 'stock_in', $2, $3, $4)
RETURNING id, inventory_id, transaction_type, quantity, created_at;

-- Deduct stock for stock_out or waste. $1 inventory_id, $2 positive quantity,
-- $3 'stock_out'|'waste', $4 note, $5 authenticated users.id.
-- Run UPDATE, require one row, then INSERT ledger, all within one transaction. Predicate plus row lock
-- serializes concurrent deductions and refuses insufficient stock without making quantity negative.
UPDATE inventory SET quantity = quantity - $2, updated_at = NOW()
WHERE id = $1 AND $2 > 0 AND $3 IN ('stock_out', 'waste') AND quantity >= $2
RETURNING id, quantity;
INSERT INTO inventory_transactions (inventory_id, transaction_type, quantity, note, created_by)
VALUES ($1, $3, $2, $4, $5)
RETURNING id, inventory_id, transaction_type, quantity, created_at;

-- Stock adjustment: schema has no direction column. Service must accept a validated direction of
-- +1 or -1, ensure the resulting quantity is nonnegative, and include that direction in $4 note.
-- $1 inventory_id, $2 positive magnitude, $3 signed direction, $4 explicit direction note,
-- $5 authenticated users.id. Do not infer direction from transaction_type/quantity later.
UPDATE inventory SET quantity = quantity + ($2 * $3), updated_at = NOW()
WHERE id = $1 AND $2 > 0 AND $3 IN (-1, 1) AND quantity + ($2 * $3) >= 0
RETURNING id, quantity;
INSERT INTO inventory_transactions (inventory_id, transaction_type, quantity, note, created_by)
VALUES ($1, 'adjustment', $2, $4, $5)
RETURNING id, inventory_id, transaction_type, quantity, note, created_at;

-- Validate recipe-required stock before cooking/deduction. $1 branch_id, $2 menu_item_id,
-- $3 quantity of menu item. Result: required vs available ingredients; no deductions occur here.
SELECT g.id AS ingredient_id, g.name, g.unit,
       mii.quantity_required * $3 AS required_quantity,
       i.quantity AS available_quantity,
       i.quantity >= mii.quantity_required * $3 AS sufficient
FROM menu_item_ingredients mii
JOIN ingredients g ON g.id = mii.ingredient_id AND g.is_active
JOIN inventory i ON i.ingredient_id = g.id AND i.branch_id = $1
WHERE mii.menu_item_id = $2
ORDER BY g.name
FOR UPDATE OF i;
-- Run inside the deduction transaction; reject missing inventory rows and false sufficient values.

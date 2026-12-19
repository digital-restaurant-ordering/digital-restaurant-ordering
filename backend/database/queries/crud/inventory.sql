-- ingredients INSERT: $1 restaurant_id, $2 name, $3 unit. Result: ingredient row.
INSERT INTO ingredients (restaurant_id, name, unit)
VALUES ($1, $2, $3) RETURNING id, restaurant_id, name, unit, is_active;

-- ingredients SELECT: $1 restaurant_id. Result: active ingredient catalog.
SELECT id, restaurant_id, name, unit, is_active, created_at
FROM ingredients WHERE restaurant_id = $1 AND is_active ORDER BY name;

-- ingredients UPDATE: $1 ingredient_id, $2 name, $3 unit, $4 is_active. Result: updated row.
UPDATE ingredients SET name = COALESCE($2, name), unit = COALESCE($3, unit),
  is_active = COALESCE($4, is_active)
WHERE id = $1 RETURNING id, restaurant_id, name, unit, is_active;
-- Hard DELETE omitted: inventory and menu recipes may reference the ingredient.

-- inventory INSERT: $1 branch_id, $2 ingredient_id, $3 starting quantity, $4 low threshold.
-- Result: inventory row. Initial quantity should be accompanied by a stock_in transaction in one transaction.
INSERT INTO inventory (branch_id, ingredient_id, quantity, low_stock_threshold)
VALUES ($1, $2, COALESCE($3, 0), COALESCE($4, 0))
RETURNING id, branch_id, ingredient_id, quantity, low_stock_threshold, updated_at;

-- inventory SELECT: $1 branch_id. Result: quantities plus ingredient names/units and low-stock flag.
SELECT i.id, i.branch_id, i.ingredient_id, g.name, g.unit, i.quantity,
       i.low_stock_threshold, (i.quantity <= i.low_stock_threshold) AS is_low_stock, i.updated_at
FROM inventory i JOIN ingredients g ON g.id = i.ingredient_id
WHERE i.branch_id = $1 ORDER BY g.name;

-- inventory UPDATE: avoid direct quantity edits. Use stock_in/out business transactions under row lock.
-- Threshold-only change: $1 inventory_id, $2 low_stock_threshold. Result: updated row.
UPDATE inventory SET low_stock_threshold = $2, updated_at = NOW()
WHERE id = $1 AND $2 >= 0
RETURNING id, branch_id, ingredient_id, quantity, low_stock_threshold, updated_at;
-- Inventory DELETE omitted: inventory_transactions reference inventory rows.

-- menu_item_ingredients INSERT: $1 menu_item_id, $2 ingredient_id, $3 positive quantity_required.
-- Result: recipe row. Ensure both records belong to the same restaurant.
INSERT INTO menu_item_ingredients (menu_item_id, ingredient_id, quantity_required)
SELECT $1, $2, $3
WHERE EXISTS (
  SELECT 1 FROM menu_items mi
  JOIN categories c ON c.id = mi.category_id
  JOIN ingredients g ON g.restaurant_id = c.restaurant_id
  WHERE mi.id = $1 AND g.id = $2
)
RETURNING id, menu_item_id, ingredient_id, quantity_required;

-- menu_item_ingredients SELECT: $1 menu_item_id. Result: recipe requirements with units.
SELECT mii.id, mii.menu_item_id, mii.ingredient_id, g.name, g.unit, mii.quantity_required
FROM menu_item_ingredients mii JOIN ingredients g ON g.id = mii.ingredient_id
WHERE mii.menu_item_id = $1 ORDER BY g.name;

-- menu_item_ingredients UPDATE: $1 recipe id, $2 new positive required quantity. Result: row.
UPDATE menu_item_ingredients SET quantity_required = $2
WHERE id = $1 AND $2 > 0
RETURNING id, menu_item_id, ingredient_id, quantity_required;

-- menu_item_ingredients DELETE: $1 recipe id. Result: removed recipe association.
-- Authorization: restaurant admin/manager; this changes future stock deduction behavior.
DELETE FROM menu_item_ingredients WHERE id = $1
RETURNING id, menu_item_id, ingredient_id;

-- inventory_transactions INSERT belongs in the matching locked inventory transaction.
-- $1 inventory_id, $2 transaction_type, $3 positive quantity, $4 note, $5 created_by user_id.
-- Result: immutable ledger row. Meaning/direction for 'adjustment' must be supplied in note/app logic.
INSERT INTO inventory_transactions (inventory_id, transaction_type, quantity, note, created_by)
VALUES ($1, $2, $3, $4, $5)
RETURNING id, inventory_id, transaction_type, quantity, note, created_by, created_at;

-- inventory_transactions SELECT: $1 inventory_id. Result: append-only ledger history.
SELECT id, inventory_id, transaction_type, quantity, note, created_by, created_at
FROM inventory_transactions WHERE inventory_id = $1 ORDER BY created_at DESC, id DESC;
-- Ledger UPDATE/DELETE omitted: preserve audit history.

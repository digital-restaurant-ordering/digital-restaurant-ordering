-- categories INSERT: $1 restaurant_id, $2 name, $3 description, $4 sort_order. Result: category.
-- Authorization: active restaurant-wide admin/manager membership.
INSERT INTO categories (restaurant_id, name, description, sort_order)
VALUES ($1, $2, $3, COALESCE($4, 0))
RETURNING id, restaurant_id, name, description, sort_order, is_active;

-- categories SELECT: active categories. $1 restaurant_id. Result: ordered category rows.
SELECT id, restaurant_id, name, description, sort_order, is_active
FROM categories WHERE restaurant_id = $1 AND is_active ORDER BY sort_order, name;

-- categories UPDATE: $1 id, $2 name, $3 description, $4 sort_order, $5 is_active.
-- Result: updated category. Use authorization scoped to its restaurant.
UPDATE categories SET name = COALESCE($2, name), description = COALESCE($3, description),
  sort_order = COALESCE($4, sort_order), is_active = COALESCE($5, is_active), updated_at = NOW()
WHERE id = $1 RETURNING id, restaurant_id, name, description, sort_order, is_active;
-- Hard DELETE omitted: menu_items reference categories with ON DELETE RESTRICT.

-- menu_items INSERT: $1 category_id, $2 name, $3 description, $4 image_url. Result: item.
-- Authorization: admin/manager membership for the category's restaurant.
INSERT INTO menu_items (category_id, name, description, image_url)
VALUES ($1, $2, $3, $4)
RETURNING id, category_id, name, description, image_url, is_active, created_at;

-- menu_items SELECT: active items for a restaurant/category. $1 restaurant_id, $2 nullable category_id.
-- Result: item rows with category name.
SELECT mi.id, mi.category_id, c.name AS category_name, mi.name, mi.description, mi.image_url, mi.is_active
FROM menu_items mi JOIN categories c ON c.id = mi.category_id
WHERE c.restaurant_id = $1 AND c.is_active AND mi.is_active
  AND ($2::uuid IS NULL OR mi.category_id = $2)
ORDER BY c.sort_order, c.name, mi.name;

-- menu_items UPDATE: $1 id, $2 name, $3 description, $4 image_url, $5 is_active.
-- Result: updated item. Authorization: membership for its restaurant.
UPDATE menu_items SET name = COALESCE($2, name), description = COALESCE($3, description),
  image_url = COALESCE($4, image_url), is_active = COALESCE($5, is_active), updated_at = NOW()
WHERE id = $1 RETURNING id, category_id, name, description, image_url, is_active;
-- Hard DELETE omitted: cascades current branch prices/modifiers and may alter operational history.

-- branch_menu_items INSERT: $1 branch_id, $2 menu_item_id, $3 price, $4 currency.
-- Result: branch price row. Verify that branch and item's category belong to the same restaurant.
INSERT INTO branch_menu_items (branch_id, menu_item_id, price, currency)
SELECT $1, mi.id, $3, COALESCE($4, 'USD')
FROM menu_items mi JOIN categories c ON c.id = mi.category_id
JOIN branches b ON b.id = $1 AND b.restaurant_id = c.restaurant_id
WHERE mi.id = $2
RETURNING id, branch_id, menu_item_id, price, currency, is_available;

-- branch_menu_items SELECT: $1 branch_id, optional $2 menu_item_id. Result: branch item prices.
SELECT id, branch_id, menu_item_id, price, currency, is_available, updated_at
FROM branch_menu_items WHERE branch_id = $1 AND ($2::uuid IS NULL OR menu_item_id = $2)
ORDER BY menu_item_id;

-- branch_menu_items UPDATE: $1 id, $2 price, $3 currency, $4 is_available. Result: updated price.
UPDATE branch_menu_items SET price = COALESCE($2, price), currency = COALESCE($3, currency),
  is_available = COALESCE($4, is_available), updated_at = NOW()
WHERE id = $1 RETURNING id, branch_id, menu_item_id, price, currency, is_available;

-- branch_menu_items DELETE: remove a branch catalog assignment. $1 id. Result: removed row.
-- Authorization: branch-scoped or restaurant-wide admin/manager; order price snapshots remain intact.
DELETE FROM branch_menu_items WHERE id = $1
RETURNING id, branch_id, menu_item_id;

-- modifiers INSERT: $1 menu_item_id, $2 name, $3 nonnegative price, $4 currency. Result: modifier.
-- Authorization: membership for the item's restaurant.
INSERT INTO modifiers (menu_item_id, name, additional_price, currency)
VALUES ($1, $2, COALESCE($3, 0), COALESCE($4, 'USD'))
RETURNING id, menu_item_id, name, additional_price, currency, is_available;

-- modifiers SELECT: $1 menu_item_id, list available modifiers. Result: modifier rows.
SELECT id, menu_item_id, name, additional_price, currency, is_available
FROM modifiers WHERE menu_item_id = $1 AND is_available ORDER BY name;

-- modifiers UPDATE: $1 id, $2 name, $3 additional_price, $4 currency, $5 is_available.
-- Result: updated modifier. Historical order modifier snapshots are not changed.
UPDATE modifiers SET name = COALESCE($2, name), additional_price = COALESCE($3, additional_price),
  currency = COALESCE($4, currency), is_available = COALESCE($5, is_available)
WHERE id = $1 RETURNING id, menu_item_id, name, additional_price, currency, is_available;
-- Hard DELETE omitted: prefer is_available=false; order snapshots retain historical names/prices.

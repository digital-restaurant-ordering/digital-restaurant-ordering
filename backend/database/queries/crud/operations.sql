-- restaurant_tables INSERT: $1 branch_id, $2 table_number, $3 capacity. Result: table incl. generated QR token.
-- Authorization: active membership for the branch or restaurant.
INSERT INTO restaurant_tables (branch_id, table_number, capacity)
VALUES ($1, $2, COALESCE($3, 2))
RETURNING id, branch_id, table_number, capacity, status, qr_code_token, created_at;

-- restaurant_tables SELECT: $1 branch_id. Result: table rows; do not expose QR tokens to untrusted clients.
SELECT id, branch_id, table_number, capacity, status, created_at
FROM restaurant_tables WHERE branch_id = $1 ORDER BY table_number;

-- restaurant_tables UPDATE: $1 id, $2 table_number, $3 capacity, $4 status. Result: updated row.
UPDATE restaurant_tables SET table_number = COALESCE($2, table_number),
  capacity = COALESCE($3, capacity), status = COALESCE($4, status)
WHERE id = $1 RETURNING id, branch_id, table_number, capacity, status;
-- Hard DELETE omitted: orders reference tables (ON DELETE SET NULL).

-- kitchen_stations INSERT: $1 branch_id, $2 name, $3 description. Result: station row.
INSERT INTO kitchen_stations (branch_id, name, description)
VALUES ($1, $2, $3)
RETURNING id, branch_id, name, description, is_active;

-- kitchen_stations SELECT: $1 branch_id. Result: active stations.
SELECT id, branch_id, name, description, is_active FROM kitchen_stations
WHERE branch_id = $1 AND is_active ORDER BY name;

-- kitchen_stations UPDATE: $1 id, $2 name, $3 description, $4 is_active. Result: updated station.
UPDATE kitchen_stations SET name = COALESCE($2, name), description = COALESCE($3, description),
  is_active = COALESCE($4, is_active)
WHERE id = $1 RETURNING id, branch_id, name, description, is_active;
-- Hard DELETE omitted: order_items reference stations and would lose their station association.

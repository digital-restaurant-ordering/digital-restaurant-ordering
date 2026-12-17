-- restaurants INSERT: create a restaurant only from a trusted provisioning workflow.
-- Parameters: $1 name, $2 description. Result: created row.
-- This does not assign a staff role; provisioning must separately follow trusted policy.
INSERT INTO restaurants (name, description)
VALUES ($1, $2)
RETURNING id, name, description, status, created_at, updated_at;

-- restaurants SELECT: list public active restaurants. No parameters.
SELECT id, name, description, status, created_at, updated_at
FROM restaurants WHERE status = 'active' ORDER BY name, id;

-- restaurants UPDATE: authorized restaurant-wide admin/manager update.
-- Parameters: $1 restaurant_id, $2 authenticated firebase_uid, $3 name, $4 description,
-- $5 set_description boolean, $6 status. Result: updated row or none.
UPDATE restaurants r
SET name = COALESCE($3, r.name),
    description = CASE WHEN $5 THEN $4 ELSE r.description END,
    status = COALESCE($6, r.status), updated_at = NOW()
WHERE r.id = $1 AND EXISTS (
  SELECT 1 FROM restaurant_memberships rm JOIN users u ON u.id = rm.user_id
  WHERE u.firebase_uid = $2 AND rm.restaurant_id = r.id AND rm.branch_id IS NULL
    AND rm.status = 'active' AND rm.role IN ('admin', 'manager')
)
RETURNING r.id, r.name, r.description, r.status, r.updated_at;
-- Hard DELETE intentionally omitted: restaurant deletion cascades catalog and membership data.

-- branches INSERT: create a branch for a restaurant. $1 restaurant_id, $2 name, $3 address, $4 phone.
-- Result: branch row. Authorization: active restaurant-wide admin/manager membership.
INSERT INTO branches (restaurant_id, name, address, phone)
VALUES ($1, $2, $3, $4)
RETURNING id, restaurant_id, name, address, phone, status, created_at;

-- branches SELECT: active branches for a restaurant. $1 restaurant_id. Result: branch rows.
SELECT id, restaurant_id, name, address, phone, status, created_at
FROM branches WHERE restaurant_id = $1 AND status = 'active' ORDER BY name, id;

-- branches UPDATE: edit branch details/status. $1 branch_id, $2 name, $3 address, $4 phone, $5 status.
-- Result: updated row. Authorization: membership must cover this branch or its whole restaurant.
UPDATE branches SET name = COALESCE($2, name), address = COALESCE($3, address),
  phone = COALESCE($4, phone), status = COALESCE($5, status), updated_at = NOW()
WHERE id = $1 RETURNING id, restaurant_id, name, address, phone, status, updated_at;
-- Hard DELETE omitted: branches are referenced by orders and operational records.

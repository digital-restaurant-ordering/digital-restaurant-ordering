-- users: sync a verified Firebase identity into the application profile.
-- Parameters: $1 firebase_uid, $2 email, $3 full_name. Result: user row.
-- Auth: firebase_uid must come from a verified token; never accept a client-chosen UID.
INSERT INTO users (firebase_uid, email, full_name)
VALUES ($1, $2, COALESCE(NULLIF(BTRIM($3), ''), 'Customer'))
ON CONFLICT (firebase_uid) DO UPDATE SET
  email = EXCLUDED.email,
  full_name = CASE WHEN BTRIM($3) <> '' THEN EXCLUDED.full_name ELSE users.full_name END,
  updated_at = NOW()
RETURNING id, firebase_uid, email, full_name, phone, created_at, updated_at;

-- users SELECT: retrieve one profile. Parameters: $1 firebase_uid. Result: zero or one row.
SELECT id, firebase_uid, email, full_name, phone, created_at, updated_at
FROM users WHERE firebase_uid = $1;

-- users UPDATE: edit a user's own profile. Parameters: $1 user id, $2 full_name, $3 phone.
-- Result: updated profile. Authorization: bind $1 to the authenticated Firebase identity.
UPDATE users SET full_name = COALESCE($2, full_name), phone = $3, updated_at = NOW()
WHERE id = $1
RETURNING id, firebase_uid, email, full_name, phone, updated_at;
-- users DELETE intentionally omitted: identity rows are referenced by orders and audit records.

-- restaurant_memberships INSERT: provision staff membership by an already trusted operator.
-- Parameters: $1 user_id, $2 restaurant_id, $3 branch_id (nullable), $4 role.
-- Result: membership row. Never expose this as self-service role assignment.
INSERT INTO restaurant_memberships (user_id, restaurant_id, branch_id, role)
VALUES ($1, $2, $3, $4)
RETURNING id, user_id, restaurant_id, branch_id, role, status, created_at;

-- restaurant_memberships SELECT: list active memberships for a verified user. $1 user_id.
-- Result: membership rows with restaurant/branch names.
SELECT rm.id, rm.restaurant_id, r.name AS restaurant_name, rm.branch_id,
       b.name AS branch_name, rm.role, rm.status, rm.created_at
FROM restaurant_memberships rm
JOIN restaurants r ON r.id = rm.restaurant_id
LEFT JOIN branches b ON b.id = rm.branch_id
WHERE rm.user_id = $1 AND rm.status = 'active'
ORDER BY r.name, b.name NULLS FIRST;

-- restaurant_memberships UPDATE: activate or deactivate an existing membership.
-- Parameters: $1 membership id, $2 allowed status. Result: updated row.
-- Authorization: trusted restaurant-wide admin only; never let the member grant themselves roles.
UPDATE restaurant_memberships SET status = $2
WHERE id = $1 AND $2 IN ('active', 'inactive', 'invited')
RETURNING id, user_id, restaurant_id, branch_id, role, status;

-- restaurant_memberships DELETE: revoke a membership. Parameters: $1 membership id.
-- Result: deleted row. Authorization must be checked before execution by a trusted manager.
DELETE FROM restaurant_memberships WHERE id = $1
RETURNING id, user_id, restaurant_id, branch_id, role, status;

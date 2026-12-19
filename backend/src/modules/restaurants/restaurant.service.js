import pool from "../../config/database.js";

const restaurantFields = `
    id, name, description, status, created_at, updated_at
`;

export async function listRestaurants() {
    const { rows } = await pool.query(
        `SELECT ${restaurantFields}
         FROM restaurants
         WHERE status = 'active'
         ORDER BY name, id`
    );
    return rows;
}

export async function getRestaurant(id) {
    const { rows } = await pool.query(
        `SELECT ${restaurantFields}
         FROM restaurants
         WHERE id = $1 AND status = 'active'`,
        [id]
    );
    return rows[0] ?? null;
}

export async function updateRestaurant(id, changes, firebaseUid) {
    const { rows } = await pool.query(
        `UPDATE restaurants r
         SET name = COALESCE($2, r.name),
             description = CASE WHEN $3 THEN $4 ELSE r.description END,
             status = COALESCE($5, r.status),
             updated_at = NOW()
         WHERE r.id = $1
           AND EXISTS (
               SELECT 1
               FROM restaurant_memberships rm
               JOIN users u ON u.id = rm.user_id
               WHERE u.firebase_uid = $6
                 AND rm.restaurant_id = r.id
                 AND rm.branch_id IS NULL
                 AND rm.status = 'active'
                 AND rm.role IN ('admin', 'manager')
           )
         RETURNING ${restaurantFields}`,
        [
            id,
            changes.name ?? null,
            changes.description !== undefined,
            changes.description ?? null,
            changes.status ?? null,
            firebaseUid
        ]
    );

    if (rows[0]) return rows[0];

    const existing = await pool.query(
        "SELECT 1 FROM restaurants WHERE id = $1",
        [id]
    );
    if (existing.rowCount) {
        throw Object.assign(new Error("Active restaurant-wide admin or manager membership required."), { status: 403 });
    }
    return null;
}

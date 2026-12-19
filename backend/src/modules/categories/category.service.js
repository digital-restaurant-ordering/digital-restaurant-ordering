import pool from "../../config/database.js";

export async function listCategories(restaurantId) {
    const { rows } = await pool.query(
        `SELECT id, restaurant_id, name, description, sort_order, is_active, created_at, updated_at
         FROM categories
         WHERE restaurant_id = $1 AND is_active = TRUE
         ORDER BY sort_order, name`,
        [restaurantId]
    );
    return rows;
}

export async function createCategory({ firebaseUid, restaurantId, name, description, sortOrder = 0 }) {
    const { rows } = await pool.query(
        `INSERT INTO categories (restaurant_id, name, description, sort_order)
         SELECT $2, $3, $4, $5
         WHERE EXISTS (
             SELECT 1 FROM restaurant_memberships rm
             JOIN users u ON u.id = rm.user_id
             WHERE u.firebase_uid = $1 AND rm.restaurant_id = $2
               AND rm.branch_id IS NULL AND rm.status = 'active'
               AND rm.role IN ('admin', 'manager')
         )
         RETURNING id, restaurant_id, name, description, sort_order, is_active, created_at, updated_at`,
        [firebaseUid, restaurantId, name, description ?? null, sortOrder]
    );
    if (!rows[0]) throw Object.assign(new Error("Active restaurant-wide admin or manager membership required."), { status: 403 });
    return rows[0];
}

export async function updateCategory(id, changes, firebaseUid) {
    const { rows } = await pool.query(
        `UPDATE categories
         SET name = COALESCE($2, name),
             description = CASE WHEN $3 THEN $4 ELSE description END,
             sort_order = COALESCE($5, sort_order),
             is_active = COALESCE($6, is_active),
             updated_at = NOW()
         WHERE id = $1 AND EXISTS (
             SELECT 1 FROM restaurant_memberships rm
             JOIN users u ON u.id = rm.user_id
             JOIN categories c ON c.restaurant_id = rm.restaurant_id
             WHERE u.firebase_uid = $7 AND c.id = categories.id
               AND rm.branch_id IS NULL AND rm.status = 'active'
               AND rm.role IN ('admin', 'manager')
         )
         RETURNING id, restaurant_id, name, description, sort_order, is_active, created_at, updated_at`,
        [id, changes.name ?? null, changes.description !== undefined, changes.description ?? null,
            changes.sortOrder ?? null, changes.isActive ?? null, firebaseUid]
    );
    return rows[0] ?? null;
}

import pool from "../../config/database.js";

export async function listMenu({ restaurantId, branchId, categoryId }) {
    const { rows } = await pool.query(
        `SELECT mi.id, mi.category_id, c.name AS category_name, mi.name, mi.description,
                mi.image_url, bmi.branch_id, bmi.price, bmi.currency,
                bmi.is_available, mi.is_active
         FROM menu_items mi
         JOIN categories c ON c.id = mi.category_id
         JOIN restaurants r ON r.id = c.restaurant_id
         LEFT JOIN branches b ON b.id = $2 AND b.restaurant_id = c.restaurant_id AND b.status = 'active'
         LEFT JOIN branch_menu_items bmi ON bmi.menu_item_id = mi.id AND bmi.branch_id = b.id
         WHERE c.restaurant_id = $1
           AND mi.is_active = TRUE AND c.is_active = TRUE
           AND ($3::uuid IS NULL OR mi.category_id = $3)
           AND ($2::uuid IS NULL OR b.id IS NOT NULL AND bmi.id IS NOT NULL)
         ORDER BY c.sort_order, c.name, mi.name`,
        [restaurantId, branchId ?? null, categoryId ?? null]
    );
    return rows;
}

export async function getMenuItem(id, branchId) {
    const { rows } = await pool.query(
        `SELECT mi.id, mi.category_id, c.restaurant_id, c.name AS category_name,
                mi.name, mi.description, mi.image_url, mi.is_active,
                bmi.branch_id, bmi.price, bmi.currency, bmi.is_available
         FROM menu_items mi
         JOIN categories c ON c.id = mi.category_id
         LEFT JOIN branches b ON b.id = $2 AND b.restaurant_id = c.restaurant_id AND b.status = 'active'
         LEFT JOIN branch_menu_items bmi ON bmi.menu_item_id = mi.id AND bmi.branch_id = b.id
         WHERE mi.id = $1 AND mi.is_active = TRUE AND c.is_active = TRUE
           AND ($2::uuid IS NULL OR b.id IS NOT NULL)`,
        [id, branchId ?? null]
    );
    return rows[0] ?? null;
}

export async function createMenuItem({ firebaseUid, categoryId, name, description, imageUrl, branchId, price, currency = "USD" }) {
    const client = await pool.connect();
    let transactionStarted = false;
    let releaseError;
    try {
        await client.query("BEGIN");
        transactionStarted = true;
        const category = await client.query(
            "SELECT id, restaurant_id FROM categories WHERE id = $1 AND is_active = TRUE FOR SHARE",
            [categoryId]
        );
        if (!category.rowCount) {
            const error = new Error("Category not found or inactive.");
            error.status = 404;
            throw error;
        }
        const membership = await client.query(
            `SELECT rm.branch_id FROM restaurant_memberships rm
             JOIN users u ON u.id = rm.user_id
             WHERE u.firebase_uid = $1 AND rm.restaurant_id = $2
               AND rm.status = 'active' AND rm.role IN ('admin', 'manager')
               AND rm.branch_id IS NULL
             FOR SHARE OF rm`,
            [firebaseUid, category.rows[0].restaurant_id]
        );
        if (!membership.rowCount) {
            const error = new Error("Active restaurant-wide admin or manager membership required.");
            error.status = 403;
            throw error;
        }
        if (branchId) {
            const branch = await client.query(
                "SELECT id FROM branches WHERE id = $1 AND restaurant_id = $2 AND status = 'active'",
                [branchId, category.rows[0].restaurant_id]
            );
            if (!branch.rowCount) {
                const error = new Error("Branch not found, inactive, or outside the category's restaurant.");
                error.status = 400;
                throw error;
            }
        }
        const item = await client.query(
            `INSERT INTO menu_items (category_id, name, description, image_url)
             VALUES ($1, $2, $3, $4)
             RETURNING id, category_id, name, description, image_url, is_active, created_at`,
            [categoryId, name, description ?? null, imageUrl ?? null]
        );
        if (branchId) {
            await client.query(
                `INSERT INTO branch_menu_items (branch_id, menu_item_id, price, currency)
                 VALUES ($1, $2, $3, $4)`,
                [branchId, item.rows[0].id, price, currency]
            );
        }
        await client.query("COMMIT");
        transactionStarted = false;
        return { ...item.rows[0], branch_id: branchId ?? null, price: branchId ? price : null, currency: branchId ? currency : null };
    } catch (error) {
        if (transactionStarted) {
            try {
                await client.query("ROLLBACK");
            } catch (rollbackError) {
                releaseError = rollbackError;
            }
        }
        throw error;
    } finally { client.release(releaseError); }
}

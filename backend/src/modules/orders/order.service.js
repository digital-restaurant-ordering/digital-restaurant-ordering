import { randomUUID } from "node:crypto";
import pool from "../../config/database.js";

function toCents(value) {
    const [whole, fraction = ""] = String(value).split(".");
    return BigInt(whole) * 100n + BigInt(fraction.padEnd(2, "0").slice(0, 2));
}

function fromCents(value) {
    return (Number(value) / 100).toFixed(2);
}

function httpError(status, message) {
    return Object.assign(new Error(message), { status });
}

const NEXT_STATUSES = {
    placed: new Set(["accepted", "canceled"]),
    accepted: new Set(["preparing", "canceled"]),
    preparing: new Set(["ready", "canceled"]),
    ready: new Set(["completed", "canceled"]),
    completed: new Set(),
    canceled: new Set(),
    refunded: new Set()
};

const STATUS_ROLES = {
    accepted: new Set(["admin", "manager", "cashier", "server"]),
    preparing: new Set(["admin", "manager", "cook"]),
    ready: new Set(["admin", "manager", "cook"]),
    completed: new Set(["admin", "manager", "cashier", "server"]),
    canceled: new Set(["admin", "manager", "cashier", "server", "cook"])
};

export async function transitionOrder({ orderId, firebaseUid, nextStatus, note }) {
    const client = await pool.connect();
    let transactionStarted = false;
    let releaseError;
    try {
        await client.query("BEGIN");
        transactionStarted = true;

        const orderResult = await client.query(
            "SELECT id, branch_id, status FROM orders WHERE id = $1 FOR UPDATE", [orderId]);
        if (!orderResult.rowCount) throw httpError(404, "Order not found.");
        const order = orderResult.rows[0];
        if (!NEXT_STATUSES[order.status]?.has(nextStatus)) {
            throw httpError(409, `Order cannot move from ${order.status} to ${nextStatus}.`);
        }

        const membershipResult = await client.query(
            `SELECT u.id AS user_id, rm.role
             FROM restaurant_memberships rm
             JOIN users u ON u.id = rm.user_id
             JOIN branches b ON b.restaurant_id = rm.restaurant_id
             WHERE u.firebase_uid = $1 AND b.id = $2
               AND rm.status = 'active'
               AND (rm.branch_id IS NULL OR rm.branch_id = b.id)
             FOR SHARE OF rm`,
            [firebaseUid, order.branch_id]
        );
        const membership = membershipResult.rows.find(({ role }) => STATUS_ROLES[nextStatus]?.has(role));
        if (!membership) throw httpError(403, "Active staff membership with permission to change this order is required.");

        const updateResult = await client.query(
            `UPDATE orders SET status = $2, updated_at = NOW()
             WHERE id = $1 AND status = $3
             RETURNING id, branch_id, order_number, order_type, status, currency, total, updated_at`,
            [orderId, nextStatus, order.status]
        );
        if (!updateResult.rowCount) throw httpError(409, "Order status changed; reload and try again.");
        await client.query(
            "INSERT INTO order_history (order_id, changed_by, status, note) VALUES ($1, $2, $3, $4)",
            [orderId, membership.user_id, nextStatus, note]
        );
        await client.query("COMMIT");
        transactionStarted = false;
        return updateResult.rows[0];
    } catch (error) {
        if (transactionStarted) {
            try {
                await client.query("ROLLBACK");
            } catch (rollbackError) {
                releaseError = rollbackError;
            }
        }
        throw error;
    } finally {
        client.release(releaseError);
    }
}

export async function listMyOrders(firebaseUid, limit, offset) {
    const { rows } = await pool.query(
        `SELECT o.id, o.branch_id, b.name AS branch_name, o.order_number,
                o.order_type, o.status, o.currency, o.subtotal, o.tax_amount,
                o.service_charge, o.discount_amount, o.total, o.created_at
         FROM orders o
         JOIN users u ON u.id = o.user_id
         JOIN branches b ON b.id = o.branch_id
         WHERE u.firebase_uid = $1
         ORDER BY o.created_at DESC, o.id DESC
         LIMIT $2 OFFSET $3`,
        [firebaseUid, limit, offset]
    );
    return rows;
}

export async function getMyOrder(firebaseUid, orderId) {
    const { rows } = await pool.query(
        `SELECT o.id, o.branch_id, b.name AS branch_name, o.order_number,
                o.order_type, o.status, o.currency, o.subtotal, o.tax_amount,
                o.service_charge, o.discount_amount, o.total, o.delivery_address,
                o.customer_note, o.created_at, o.updated_at
         FROM orders o
         JOIN users u ON u.id = o.user_id
         JOIN branches b ON b.id = o.branch_id
         WHERE u.firebase_uid = $1 AND o.id = $2`,
        [firebaseUid, orderId]
    );
    if (!rows[0]) return null;

    const order = rows[0];
    const itemsResult = await pool.query(
        `SELECT id, menu_item_id, kitchen_station_id, item_name, unit_price,
                quantity, line_total, preparation_status, special_instructions, created_at
         FROM order_items
         WHERE order_id = $1
         ORDER BY created_at, id`,
        [orderId]
    );
    const items = itemsResult.rows;
    if (items.length) {
        const modifiersResult = await pool.query(
            `SELECT oim.order_item_id, oim.modifier_id, oim.modifier_name,
                    oim.additional_price
             FROM order_item_modifiers oim
             JOIN order_items oi ON oi.id = oim.order_item_id
             WHERE oi.order_id = $1
             ORDER BY oim.order_item_id, oim.id`,
            [orderId]
        );
        const modifiersByItem = new Map();
        for (const modifier of modifiersResult.rows) {
            const selected = modifiersByItem.get(modifier.order_item_id) ?? [];
            selected.push({ id: modifier.modifier_id, name: modifier.modifier_name,
                additional_price: modifier.additional_price });
            modifiersByItem.set(modifier.order_item_id, selected);
        }
        for (const item of items) item.modifiers = modifiersByItem.get(item.id) ?? [];
    }
    return { ...order, items };
}

export async function createOrder({ firebaseUid, branchId, orderType, tableId,
    deliveryAddress, customerNote, items }) {
    const client = await pool.connect();
    let transactionStarted = false;
    let releaseError;
    try {
        await client.query("BEGIN");
        transactionStarted = true;

        const userResult = await client.query(
            "SELECT id FROM users WHERE firebase_uid = $1 FOR SHARE", [firebaseUid]);
        if (!userResult.rowCount) throw httpError(404, "User profile not found. Synchronize your profile before ordering.");
        const userId = userResult.rows[0].id;

        const branchResult = await client.query(
            `SELECT b.id FROM branches b
             JOIN restaurants r ON r.id = b.restaurant_id
             WHERE b.id = $1 AND b.status = 'active' AND r.status = 'active'
             FOR SHARE OF b, r`, [branchId]);
        if (!branchResult.rowCount) throw httpError(404, "Active branch not found.");

        if (tableId) {
            const tableResult = await client.query(
                "SELECT id FROM restaurant_tables WHERE id = $1 AND branch_id = $2 AND status <> 'inactive' FOR SHARE",
                [tableId, branchId]);
            if (!tableResult.rowCount) throw httpError(400, "Table is unavailable or does not belong to this branch.");
        }

        const menuResult = await client.query(
            `SELECT mi.id AS menu_item_id, mi.name AS item_name, bmi.price AS unit_price,
                    bmi.currency, bmi.is_available
             FROM menu_items mi
             JOIN categories c ON c.id = mi.category_id AND c.is_active = TRUE
             JOIN branches b ON b.id = $1 AND b.restaurant_id = c.restaurant_id AND b.status = 'active'
             JOIN branch_menu_items bmi ON bmi.menu_item_id = mi.id AND bmi.branch_id = $1
             WHERE mi.id = ANY($2::uuid[]) AND mi.is_active = TRUE
             FOR SHARE OF mi, c, bmi`, [branchId, items.map((item) => item.menu_item_id)]);
        if (menuResult.rowCount !== items.length || menuResult.rows.some((row) => !row.is_available)) {
            throw httpError(400, "One or more menu items are unavailable at this branch.");
        }

        const itemsById = new Map(menuResult.rows.map((row) => [row.menu_item_id, row]));
        const currency = menuResult.rows[0].currency.trim();
        if (menuResult.rows.some((row) => row.currency.trim() !== currency)) {
            throw httpError(400, "All items in an order must use the same currency.");
        }

        const modifierIds = items.flatMap((item) => item.modifier_ids ?? []);
        const modifiersByItem = new Map();
        if (modifierIds.length) {
            const modifierResult = await client.query(
                `SELECT m.id, m.menu_item_id, m.name, m.additional_price, m.currency
                 FROM modifiers m
                 WHERE m.id = ANY($1::uuid[]) AND m.is_available = TRUE
                 FOR SHARE OF m`, [modifierIds]);
            if (modifierResult.rowCount !== modifierIds.length) {
                throw httpError(400, "One or more selected modifiers are unavailable.");
            }
            for (const modifier of modifierResult.rows) {
                if (modifier.currency.trim() !== currency) throw httpError(400, "Modifier currency must match the order currency.");
                const list = modifiersByItem.get(modifier.menu_item_id) ?? [];
                list.push(modifier);
                modifiersByItem.set(modifier.menu_item_id, list);
            }
            for (const item of items) {
                const selected = modifiersByItem.get(item.menu_item_id) ?? [];
                if (selected.length !== (item.modifier_ids ?? []).length) {
                    throw httpError(400, "A selected modifier does not belong to its menu item.");
                }
            }
        }

        const orderIdNumber = randomUUID().replaceAll("-", "").toUpperCase();
        const orderResult = await client.query(
            `INSERT INTO orders (branch_id, user_id, table_id, order_number, order_type, currency,
                subtotal, tax_amount, service_charge, discount_amount, total, delivery_address, customer_note)
             VALUES ($1, $2, $3, $4, $5, $6, 0, 0, 0, 0, 0, $7, $8)
             RETURNING id, order_number, status, order_type, currency`,
            [branchId, userId, tableId, `ORD-${orderIdNumber}`, orderType, currency, deliveryAddress, customerNote]);
        const order = orderResult.rows[0];
        let subtotalCents = 0n;
        const createdItems = [];

        for (const requested of items) {
            const catalogItem = itemsById.get(requested.menu_item_id);
            const selectedModifiers = modifiersByItem.get(requested.menu_item_id) ?? [];
            const unitCents = toCents(catalogItem.unit_price);
            const modifierCents = selectedModifiers.reduce((sum, modifier) => sum + toCents(modifier.additional_price), 0n);
            const lineCents = (unitCents + modifierCents) * BigInt(requested.quantity);
            subtotalCents += lineCents;
            const insertedItem = await client.query(
                `INSERT INTO order_items (order_id, menu_item_id, item_name, unit_price, quantity, line_total, special_instructions)
                 VALUES ($1, $2, $3, $4, $5, $6, $7)
                 RETURNING id, item_name, unit_price, quantity, line_total`,
                [order.id, catalogItem.menu_item_id, catalogItem.item_name, catalogItem.unit_price,
                    requested.quantity, fromCents(lineCents), requested.special_instructions ?? null]);
            const createdItem = insertedItem.rows[0];
            createdItems.push(createdItem);
            for (const modifier of selectedModifiers) {
                await client.query(
                    `INSERT INTO order_item_modifiers (order_item_id, modifier_id, modifier_name, additional_price)
                     VALUES ($1, $2, $3, $4)`,
                    [createdItem.id, modifier.id, modifier.name, modifier.additional_price]);
            }
        }

        const total = fromCents(subtotalCents);
        const totalsResult = await client.query(
            `UPDATE orders SET subtotal = $2, total = $2, updated_at = NOW()
             WHERE id = $1
             RETURNING subtotal, tax_amount, service_charge, discount_amount, total`,
            [order.id, total]);
        await client.query(
            "INSERT INTO order_history (order_id, changed_by, status, note) VALUES ($1, $2, 'placed', $3)",
            [order.id, userId, "Customer placed order"]);
        await client.query("COMMIT");
        transactionStarted = false;

        return { ...order, ...totalsResult.rows[0], items: createdItems };
    } catch (error) {
        if (transactionStarted) {
            try {
                await client.query("ROLLBACK");
            } catch (rollbackError) {
                releaseError = rollbackError;
            }
        }
        throw error;
    } finally {
        client.release(releaseError);
    }
}

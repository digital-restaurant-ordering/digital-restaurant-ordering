import { createOrder, getMyOrder, listMyOrders, transitionOrder } from "./order.service.js";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const ORDER_STATUSES = new Set(["accepted", "preparing", "ready", "completed", "canceled"]);
const fail = (res, status, message) => res.status(status).json({ success: false, message });

export async function getMyOrderById(req, res, next) {
    const { id } = req.params;
    if (!UUID.test(id ?? "")) return fail(res, 400, "A valid order id is required.");
    try {
        const order = await getMyOrder(req.user.uid, id);
        return order ? res.json({ success: true, order }) : fail(res, 404, "Order not found.");
    } catch (error) {
        return next(error);
    }
}

export async function patchOrderStatus(req, res, next) {
    const { id } = req.params;
    const { status, note = null } = req.body ?? {};
    if (!UUID.test(id ?? "")) return fail(res, 400, "A valid order id is required.");
    if (!ORDER_STATUSES.has(status)) return fail(res, 400, "status must be accepted, preparing, ready, completed, or canceled.");
    if (note !== null && (typeof note !== "string" || note.length > 1000)) {
        return fail(res, 400, "note must be a string of at most 1000 characters or null.");
    }
    try {
        const order = await transitionOrder({ orderId: id, firebaseUid: req.user.uid, nextStatus: status, note: note?.trim() ?? null });
        return res.json({ success: true, order });
    } catch (error) {
        return next(error);
    }
}

export async function getMyOrders(req, res, next) {
    const rawLimit = req.query.limit;
    const rawOffset = req.query.offset;
    const limit = rawLimit === undefined ? 20 : Number(rawLimit);
    const offset = rawOffset === undefined ? 0 : Number(rawOffset);
    if (!Number.isInteger(limit) || limit < 1 || limit > 100) {
        return fail(res, 400, "limit must be an integer between 1 and 100.");
    }
    if (!Number.isInteger(offset) || offset < 0) {
        return fail(res, 400, "offset must be a non-negative integer.");
    }
    try {
        const orders = await listMyOrders(req.user.uid, limit, offset);
        return res.json({ success: true, orders, pagination: { limit, offset } });
    } catch (error) {
        return next(error);
    }
}

export async function postOrder(req, res, next) {
    const body = req.body ?? {};
    const { branch_id: branchId, order_type: orderType, table_id: tableId = null,
        delivery_address: deliveryAddress = null, customer_note: customerNote = null,
        items } = body;

    if (!UUID.test(branchId ?? "")) return fail(res, 400, "A valid branch_id is required.");
    if (!["dine_in", "pickup", "delivery"].includes(orderType)) return fail(res, 400, "order_type must be dine_in, pickup, or delivery.");
    if (orderType === "dine_in" ? !UUID.test(tableId ?? "") : tableId !== null) {
        return fail(res, 400, "table_id is required only for dine_in orders.");
    }
    if (orderType === "delivery"
        ? typeof deliveryAddress !== "string" || !deliveryAddress.trim()
        : deliveryAddress !== null) {
        return fail(res, 400, "delivery_address is required only for delivery orders.");
    }
    if (customerNote !== null && (typeof customerNote !== "string" || customerNote.length > 2000)) {
        return fail(res, 400, "customer_note must be a string of at most 2000 characters or null.");
    }
    if (!Array.isArray(items) || items.length === 0 || items.length > 50) {
        return fail(res, 400, "items must contain between 1 and 50 entries.");
    }
    const seen = new Set();
    for (const item of items) {
        if (!item || !UUID.test(item.menu_item_id ?? "")) return fail(res, 400, "Every item requires a valid menu_item_id.");
        if (seen.has(item.menu_item_id)) return fail(res, 400, "Each menu_item_id may appear only once.");
        seen.add(item.menu_item_id);
        if (!Number.isSafeInteger(item.quantity) || item.quantity < 1 || item.quantity > 100) {
            return fail(res, 400, "Item quantity must be an integer between 1 and 100.");
        }
        if (item.modifier_ids !== undefined && (!Array.isArray(item.modifier_ids)
            || item.modifier_ids.some((id) => !UUID.test(id))
            || new Set(item.modifier_ids).size !== item.modifier_ids.length)) {
            return fail(res, 400, "modifier_ids must be an array of unique valid UUIDs.");
        }
        if (item.special_instructions !== undefined && item.special_instructions !== null
            && (typeof item.special_instructions !== "string" || item.special_instructions.length > 1000)) {
            return fail(res, 400, "special_instructions must be a string of at most 1000 characters or null.");
        }
    }

    try {
        const order = await createOrder({ firebaseUid: req.user.uid, branchId, orderType,
            tableId, deliveryAddress: deliveryAddress?.trim() ?? null,
            customerNote: customerNote?.trim() ?? null, items });
        return res.status(201).json({ success: true, order });
    } catch (error) {
        return next(error);
    }
}

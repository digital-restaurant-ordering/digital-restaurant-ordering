import { createCategory, listCategories, updateCategory } from "./category.service.js";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const fail = (res, status, message) => res.status(status).json({ success: false, message });

export async function getCategories(req, res, next) {
    const restaurantId = req.query.restaurant_id;
    if (!UUID.test(restaurantId ?? "")) return fail(res, 400, "A valid restaurant_id is required.");
    try {
        return res.json({ success: true, categories: await listCategories(restaurantId) });
    } catch (error) { return next(error); }
}

export async function postCategory(req, res, next) {
    const { restaurant_id: restaurantId, name, description, sort_order: sortOrder } = req.body ?? {};
    if (!UUID.test(restaurantId ?? "")) return fail(res, 400, "A valid restaurant_id is required.");
    if (typeof name !== "string" || !name.trim() || name.trim().length > 100) return fail(res, 400, "name must be a non-empty string of at most 100 characters.");
    if (description !== undefined && description !== null && typeof description !== "string") return fail(res, 400, "description must be a string or null.");
    if (sortOrder !== undefined && (!Number.isInteger(sortOrder) || sortOrder < 0)) return fail(res, 400, "sort_order must be a non-negative integer.");
    try {
        const category = await createCategory({ firebaseUid: req.user.uid, restaurantId, name: name.trim(), description, sortOrder });
        return res.status(201).json({ success: true, category });
    } catch (error) { return next(error); }
}

export async function patchCategory(req, res, next) {
    const { id } = req.params;
    if (!UUID.test(id)) return fail(res, 400, "A valid category id is required.");
    const body = req.body ?? {};
    const changes = {};
    if (body.name !== undefined) {
        if (typeof body.name !== "string" || !body.name.trim() || body.name.trim().length > 100) return fail(res, 400, "name must be a non-empty string of at most 100 characters.");
        changes.name = body.name.trim();
    }
    if (body.description !== undefined) {
        if (body.description !== null && typeof body.description !== "string") return fail(res, 400, "description must be a string or null.");
        changes.description = body.description;
    }
    if (body.sort_order !== undefined) {
        if (!Number.isInteger(body.sort_order) || body.sort_order < 0) return fail(res, 400, "sort_order must be a non-negative integer.");
        changes.sortOrder = body.sort_order;
    }
    if (body.is_active !== undefined) {
        if (typeof body.is_active !== "boolean") return fail(res, 400, "is_active must be a boolean.");
        changes.isActive = body.is_active;
    }
    if (Object.keys(changes).length === 0) return fail(res, 400, "Provide at least one category field to update.");
    try {
        const category = await updateCategory(id, changes, req.user.uid);
        return category ? res.json({ success: true, category }) : fail(res, 404, "Category not found.");
    } catch (error) { return next(error); }
}

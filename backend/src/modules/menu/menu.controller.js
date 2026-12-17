import { createMenuItem, getMenuItem, listMenu } from "./menu.service.js";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const fail = (res, status, message) => res.status(status).json({ success: false, message });

export async function getMenu(req, res, next) {
    const { restaurant_id: restaurantId, branch_id: branchId, category_id: categoryId } = req.query;
    if (!UUID.test(restaurantId ?? "")) return fail(res, 400, "A valid restaurant_id is required.");
    if (branchId && !UUID.test(branchId)) return fail(res, 400, "branch_id must be a valid UUID.");
    if (categoryId && !UUID.test(categoryId)) return fail(res, 400, "category_id must be a valid UUID.");
    try { return res.json({ success: true, items: await listMenu({ restaurantId, branchId, categoryId }) }); }
    catch (error) { return next(error); }
}

export async function getMenuItemById(req, res, next) {
    const { id } = req.params;
    const { branch_id: branchId } = req.query;
    if (!UUID.test(id)) return fail(res, 400, "A valid menu item id is required.");
    if (branchId && !UUID.test(branchId)) return fail(res, 400, "branch_id must be a valid UUID.");
    try {
        const item = await getMenuItem(id, branchId);
        return item ? res.json({ success: true, item }) : fail(res, 404, "Menu item not found.");
    } catch (error) { return next(error); }
}

export async function postMenuItem(req, res, next) {
    const body = req.body ?? {};
    const { category_id: categoryId, name, description, image_url: imageUrl, branch_id: branchId, price, currency = "USD" } = body;
    if (!UUID.test(categoryId ?? "")) return fail(res, 400, "A valid category_id is required.");
    if (typeof name !== "string" || !name.trim() || name.trim().length > 150) return fail(res, 400, "name must be a non-empty string of at most 150 characters.");
    if (description !== undefined && description !== null && typeof description !== "string") return fail(res, 400, "description must be a string or null.");
    if (imageUrl !== undefined && imageUrl !== null && typeof imageUrl !== "string") return fail(res, 400, "image_url must be a string or null.");
    if (branchId && !UUID.test(branchId)) return fail(res, 400, "branch_id must be a valid UUID.");
    if (branchId && (typeof price !== "number" || !Number.isFinite(price) || price < 0)) return fail(res, 400, "A non-negative numeric price is required when branch_id is provided.");
    if (!branchId && price !== undefined) return fail(res, 400, "branch_id is required when setting a branch price.");
    if (!["USD", "KHR"].includes(currency)) return fail(res, 400, "currency must be USD or KHR.");
    try {
        const item = await createMenuItem({ firebaseUid: req.user.uid, categoryId, name: name.trim(), description, imageUrl, branchId, price, currency });
        return res.status(201).json({ success: true, item });
    } catch (error) { return next(error); }
}

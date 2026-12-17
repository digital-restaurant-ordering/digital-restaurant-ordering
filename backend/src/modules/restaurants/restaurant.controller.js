import { getRestaurant, listRestaurants, updateRestaurant } from "./restaurant.service.js";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const RESTAURANT_STATUSES = new Set(["active", "inactive", "suspended"]);
const fail = (res, status, message) => res.status(status).json({ success: false, message });

export async function getRestaurants(req, res, next) {
    try {
        return res.json({ success: true, restaurants: await listRestaurants() });
    } catch (error) { return next(error); }
}

export async function getRestaurantById(req, res, next) {
    const { id } = req.params;
    if (!UUID.test(id ?? "")) return fail(res, 400, "A valid restaurant id is required.");
    try {
        const restaurant = await getRestaurant(id);
        return restaurant
            ? res.json({ success: true, restaurant })
            : fail(res, 404, "Restaurant not found.");
    } catch (error) { return next(error); }
}

export async function patchRestaurant(req, res, next) {
    const { id } = req.params;
    if (!UUID.test(id ?? "")) return fail(res, 400, "A valid restaurant id is required.");

    const body = req.body ?? {};
    const changes = {};
    if (body.name !== undefined) {
        if (typeof body.name !== "string" || !body.name.trim() || body.name.trim().length > 150) {
            return fail(res, 400, "name must be a non-empty string of at most 150 characters.");
        }
        changes.name = body.name.trim();
    }
    if (body.description !== undefined) {
        if (body.description !== null && typeof body.description !== "string") {
            return fail(res, 400, "description must be a string or null.");
        }
        changes.description = body.description;
    }
    if (body.status !== undefined) {
        if (!RESTAURANT_STATUSES.has(body.status)) {
            return fail(res, 400, "status must be active, inactive, or suspended.");
        }
        changes.status = body.status;
    }
    if (Object.keys(changes).length === 0) return fail(res, 400, "Provide at least one restaurant field to update.");

    try {
        const restaurant = await updateRestaurant(id, changes, req.user.uid);
        return restaurant
            ? res.json({ success: true, restaurant })
            : fail(res, 404, "Restaurant not found.");
    } catch (error) { return next(error); }
}

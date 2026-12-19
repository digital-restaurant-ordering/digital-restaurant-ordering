import pool from "../config/database.js";

const ALLOWED_ROLES = new Set([
    "admin",
    "manager",
    "cashier",
    "server",
    "cook",
    "driver",
    "customer"
]);
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export const authorize = (...roles) => async (req, res, next) => {
    if (!req.user) {
        return res.status(401).json({
            success: false,
            message: "Authentication required."
        });
    }

    if (roles.length === 0 || roles.some((role) => !ALLOWED_ROLES.has(role))) {
        return next(new Error("Authorization middleware has invalid role configuration."));
    }

    const restaurantId = req.params.restaurantId ?? req.params.restaurant_id ??
        req.query.restaurant_id ?? req.body?.restaurant_id;
    const branchId = req.params.branchId ?? req.params.branch_id ??
        req.query.branch_id ?? req.body?.branch_id ?? null;

    if (!UUID.test(restaurantId ?? "")) {
        return res.status(400).json({ success: false, message: "A valid restaurant_id is required." });
    }
    if (branchId !== null && !UUID.test(branchId)) {
        return res.status(400).json({ success: false, message: "branch_id must be a valid UUID." });
    }

    try {
        const { rows } = await pool.query(
            `SELECT 1
             FROM restaurant_memberships rm
             JOIN users u ON u.id = rm.user_id
             WHERE u.firebase_uid = $1
               AND rm.restaurant_id = $2
               AND rm.status = 'active'
               AND rm.role = ANY($3::varchar[])
               AND (rm.branch_id IS NULL OR rm.branch_id = $4::uuid)
             LIMIT 1`,
            [req.user.uid, restaurantId, roles, branchId]
        );

        if (rows.length === 0) {
            return res.status(403).json({
                success: false,
                message: "You do not have permission to access this restaurant or branch."
            });
        }
    } catch (error) {
        return next(error);
    }

    return next();
};

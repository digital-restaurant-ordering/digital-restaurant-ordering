
import { Router } from "express";
import userRoutes from "../modules/users/user.routes.js";
import categoryRoutes from "../modules/categories/category.routes.js";
import menuRoutes from "../modules/menu/menu.routes.js";
import restaurantRoutes from "../modules/restaurants/restaurant.routes.js";
import orderRoutes from "../modules/orders/order.routes.js";

const router = Router();

router.use("/users", userRoutes);
router.use("/categories", categoryRoutes);
router.use("/menu", menuRoutes);
router.use("/restaurants", restaurantRoutes);
router.use("/orders", orderRoutes);

export default router;

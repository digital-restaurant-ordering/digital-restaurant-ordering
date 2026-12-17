import { Router } from "express";
import { authenticate } from "../../middleware/authenticate.js";
import { getRestaurantById, getRestaurants, patchRestaurant } from "./restaurant.controller.js";

const router = Router();

router.get("/", getRestaurants);
router.get("/:id", getRestaurantById);
router.patch("/:id", authenticate, patchRestaurant);

export default router;

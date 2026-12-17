import { Router } from "express";
import { authenticate } from "../../middleware/authenticate.js";
import { getMyOrderById, getMyOrders, patchOrderStatus, postOrder } from "./order.controller.js";

const router = Router();

router.post("/", authenticate, postOrder);
router.get("/me", authenticate, getMyOrders);
router.patch("/:id/status", authenticate, patchOrderStatus);
router.get("/:id", authenticate, getMyOrderById);

export default router;

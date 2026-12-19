import { Router } from "express";
import { authenticate } from "../../middleware/authenticate.js";
import { getMenu, getMenuItemById, postMenuItem } from "./menu.controller.js";

const router = Router();
router.get("/", getMenu);
router.get("/:id", getMenuItemById);
router.post("/", authenticate, postMenuItem);
export default router;

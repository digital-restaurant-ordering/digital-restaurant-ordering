
import { Router } from "express";
import { authenticate } from "../../middleware/authenticate.js";

import {
    syncMyProfile,
    getMyProfile,
    updateMyProfile
} from "./user.controller.js";

const router = Router();

// All user profile routes require Firebase authentication.
router.use(authenticate);

router.post("/sync", syncMyProfile);
router.get("/me", getMyProfile);
router.patch("/me", updateMyProfile);

export default router;

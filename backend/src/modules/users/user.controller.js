
import {
    syncUser,
    getUserByFirebaseUid,
    updateUserProfile
} from "./user.service.js";

// POST /api/v1/users/sync
export const syncMyProfile = async (req, res) => {
    try {
        const user = await syncUser(req.user);

        return res.status(200).json({
            success: true,
            message: "User profile synchronized successfully.",
            user
        });
    } catch (error) {
        console.error("User synchronization error:", error.message);

        return res.status(500).json({
            success: false,
            message: "Could not synchronize user profile."
        });
    }
};

// GET /api/v1/users/me
export const getMyProfile = async (req, res) => {
    try {
        const user = await getUserByFirebaseUid(req.user.uid);

        if (!user) {
            return res.status(404).json({
                success: false,
                message: "User profile not found. Please synchronize your profile first."
            });
        }

        return res.status(200).json({
            success: true,
            user
        });
    } catch (error) {
        console.error("Get user profile error:", error.message);

        return res.status(500).json({
            success: false,
            message: "Could not retrieve user profile."
        });
    }
};

// PATCH /api/v1/users/me
export const updateMyProfile = async (req, res) => {
    try {
        const body = req.body ?? {};
        if (typeof body !== "object" || Array.isArray(body)) {
            return res.status(400).json({
                success: false,
                message: "Request body must be a JSON object."
            });
        }
        const { full_name, phone } = body;

        if (
            full_name !== undefined &&
            (typeof full_name !== "string" || !full_name.trim())
        ) {
            return res.status(400).json({
                success: false,
                message: "Full name must be a non-empty string."
            });
        }

        if (
            phone !== undefined &&
            phone !== null &&
            typeof phone !== "string"
        ) {
            return res.status(400).json({
                success: false,
                message: "Phone must be a string or null."
            });
        }

        if (full_name === undefined && phone === undefined) {
            return res.status(400).json({
                success: false,
                message: "Provide full_name or phone to update."
            });
        }

        const user = await updateUserProfile(req.user.uid, {
            full_name:
                full_name === undefined ? undefined : full_name.trim(),
            phone
        });

        if (!user) {
            return res.status(404).json({
                success: false,
                message: "User profile not found. Please synchronize first."
            });
        }

        return res.status(200).json({
            success: true,
            message: "Profile updated successfully.",
            user
        });
    } catch (error) {
        console.error("Update user profile error:", error.message);

        return res.status(500).json({
            success: false,
            message: "Could not update user profile."
        });
    }
};

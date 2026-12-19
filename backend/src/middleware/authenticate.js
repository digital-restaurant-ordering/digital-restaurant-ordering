
import { auth } from "../config/firebase-admin.js";

const INVALID_TOKEN_CODES = new Set([
    "auth/argument-error",
    "auth/id-token-expired",
    "auth/id-token-revoked",
    "auth/invalid-id-token",
    "auth/tenant-id-mismatch"
]);

export const authenticate = async (req, res, next) => {
    try {
        const authorization = req.headers.authorization;
        const match = typeof authorization === "string"
            ? authorization.match(/^Bearer\s+(\S+)$/i)
            : null;

        if (!match) {
            return res.status(401).json({
                success: false,
                message: "Authentication required. Please provide a valid token."
            });
        }

        const decodedToken = await auth.verifyIdToken(match[1], true);

        req.user = {
            uid: decodedToken.uid,
            email: decodedToken.email || null,
            emailVerified: decodedToken.email_verified || false,
            name: decodedToken.name || null,
            role: decodedToken.role || null
        };

        return next();
    } catch (error) {
        if (!INVALID_TOKEN_CODES.has(error?.code)) {
            return next(error);
        }

        return res.status(401).json({
            success: false,
            message: "Invalid or expired authentication token."
        });
    }
};

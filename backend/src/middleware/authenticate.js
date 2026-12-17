
import { auth } from "../config/firebase-admin.js";

export const authenticate = async (req, res, next) => {
    try {
        // 1. Get Authorization header
        const authorization = req.headers.authorization;

        if (!authorization || !authorization.startsWith("Bearer ")) {
            return res.status(401).json({
                success: false,
                message: "Authentication required. Please provide a valid token."
            });
        }

        // 2. Extract Firebase ID token
        const token = authorization.split(" ")[1];

        if (!token) {
            return res.status(401).json({
                success: false,
                message: "Access token is missing."
            });
        }

        // 3. Verify Firebase ID token
        const decodedToken = await auth.verifyIdToken(token);

        // 4. Attach authenticated user to request
        req.user = {
            uid: decodedToken.uid,
            email: decodedToken.email || null,
            emailVerified: decodedToken.email_verified || false,
            name: decodedToken.name || null,
            role: decodedToken.role || null
        };

        // 5. Continue to controller
        next();

    } catch (error) {
        console.error("Authentication error:", error.message);

        return res.status(401).json({
            success: false,
            message: "Invalid or expired authentication token."
        });
    }
};

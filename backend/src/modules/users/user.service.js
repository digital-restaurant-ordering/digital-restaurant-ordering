
import pool from "../../config/database.js";

// Create or synchronize a Firebase user with PostgreSQL.
export const syncUser = async (firebaseUser) => {
    const { uid, email, name } = firebaseUser;

    if (!uid) {
        throw new Error("Firebase UID is required.");
    }

    const result = await pool.query(
        `
        INSERT INTO users (
            firebase_uid,
            email,
            full_name
        )
        VALUES ($1, $2, COALESCE(NULLIF($3, ''), 'Customer'))
        ON CONFLICT (firebase_uid)
        DO UPDATE SET
            email = EXCLUDED.email,
            full_name = CASE
                WHEN $3 IS NOT NULL AND TRIM($3) <> ''
                THEN $3
                ELSE users.full_name
            END,
            updated_at = NOW()
        RETURNING
            id,
            firebase_uid,
            email,
            full_name,
            phone,
            created_at,
            updated_at
        `,
        [uid, email || null, name || null]
    );

    return result.rows[0];
};

// Find a user using their Firebase UID.
export const getUserByFirebaseUid = async (uid) => {
    const result = await pool.query(
        `
        SELECT
            id,
            firebase_uid,
            email,
            full_name,
            phone,
            created_at,
            updated_at
        FROM users
        WHERE firebase_uid = $1
        `,
        [uid]
    );

    return result.rows[0] || null;
};

// Update the authenticated user's own profile.
export const updateUserProfile = async (uid, profile) => {
    const { full_name, phone } = profile;

    const result = await pool.query(
        `
        UPDATE users
        SET
            full_name = COALESCE($2, full_name),
            phone = CASE
                WHEN $4 THEN $3
                ELSE phone
            END,
            updated_at = NOW()
        WHERE firebase_uid = $1
        RETURNING
            id,
            firebase_uid,
            email,
            full_name,
            phone,
            created_at,
            updated_at
        `,
        [
            uid,
            full_name ?? null,
            phone ?? null,
            phone !== undefined
        ]
    );

    return result.rows[0] || null;
};

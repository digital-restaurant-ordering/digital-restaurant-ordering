
import pg from "pg";
import "dotenv/config";

const { Pool } = pg;

if (!process.env.DATABASE_URL) {
    throw new Error("DATABASE_URL is missing from backend/.env");
}

function connectionStringWithoutSslOverrides(connectionString) {
    const url = new URL(connectionString);

    // pg parses SSL query parameters after the explicit Pool options, so remove
    // them before passing the URL and keep TLS policy controlled by this module.
    for (const key of [...url.searchParams.keys()]) {
        const normalizedKey = key.toLowerCase();
        if (normalizedKey.startsWith("ssl") || normalizedKey === "uselibpqcompat") {
            url.searchParams.delete(key);
        }
    }

    return url.toString();
}

const pool = new Pool({
    connectionString: connectionStringWithoutSslOverrides(process.env.DATABASE_URL),
    ssl: {
        // Use Node's trusted CA store and keep certificate and hostname checks enabled.
        rejectUnauthorized: true
    }
});

pool.on("error", (error) => {
    console.error("Unexpected database error:", error.message);
});

export default pool;

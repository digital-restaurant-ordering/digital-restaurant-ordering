import "dotenv/config";

const databaseUrl = process.env.DATABASE_URL;

if (!databaseUrl) {
    console.log("DATABASE_URL is missing!");
    process.exit(1);
}

const parsed = new URL(databaseUrl);

console.log("Database configuration:");
console.log("Host:", parsed.hostname);
console.log("Database:", parsed.pathname);
console.log("SSL mode:", parsed.searchParams.get("sslmode"));
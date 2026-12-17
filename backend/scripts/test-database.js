import pool from "../src/config/database.js";

async function testDatabase() {
    try {
        const result = await pool.query(`
            SELECT
                current_database() AS database,
                NOW() AS connected_at,
                COUNT(*) AS table_count
            FROM information_schema.tables
            WHERE table_schema = 'public'
              AND table_type = 'BASE TABLE'
        `);

        console.log("Database connection successful!");
        console.log(result.rows[0]);

    } catch (error) {
        console.error("Database connection failed!");
        console.error(error.message);

    } finally {
        await pool.end();
    }
}

testDatabase();

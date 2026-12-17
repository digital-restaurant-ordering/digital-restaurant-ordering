
import { auth } from "../src/config/firebase-admin.js";

async function testFirebase() {
    try {
        const result = await auth.listUsers(1);

        console.log("Firebase Admin SDK connected!");
        console.log("Authentication is working!");
        console.log("Users found:", result.users.length);
    } catch (error) {
        console.error("Firebase test failed:", error.message);
        process.exitCode = 1;
    }
}

testFirebase();



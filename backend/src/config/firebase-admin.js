
import "dotenv/config";
import {
    initializeApp,
    getApps,
    applicationDefault
} from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";

const projectId = process.env.FIREBASE_PROJECT_ID;

if (!projectId) {
    throw new Error("FIREBASE_PROJECT_ID is missing from backend/.env");
}

const firebaseApp = getApps().length
    ? getApps()[0]
    : initializeApp({
        credential: applicationDefault(),
        projectId
    });

export const auth = getAuth(firebaseApp);

export default firebaseApp;

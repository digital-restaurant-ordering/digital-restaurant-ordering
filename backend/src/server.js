import "dotenv/config";
import { createServer } from "node:http";
import { Server } from "socket.io";
import app from "./app.js";
import { isAllowedOrigin } from "./config/cors.js";

const PORT = process.env.PORT || 5000;
const httpServer = createServer(app);
const io = new Server(httpServer, {
    cors: {
        origin(origin, callback) {
            callback(null, isAllowedOrigin(origin));
        },
        methods: ["GET", "POST"],
        allowedHeaders: ["Content-Type", "Authorization"]
    }
});

io.on("connection", (socket) => {
    console.log(`Realtime client connected: ${socket.id}`);

    socket.on("disconnect", () => {
        console.log(`Realtime client disconnected: ${socket.id}`);
    });
});

httpServer.on("error", (error) => {
    console.error("HTTP server failed:", error.message);
    process.exitCode = 1;
});

httpServer.listen(PORT, () => {
    console.log(`Server running on http://localhost:${PORT}`);
});

export { httpServer, io };

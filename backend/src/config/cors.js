export function isAllowedOrigin(origin) {
    // Non-browser clients such as curl and Postman do not send an Origin header.
    if (!origin) return true;
    const allowedOrigins = (process.env.FRONTEND_URL ?? "")
        .split(",")
        .map((allowedOrigin) => allowedOrigin.trim())
        .filter(Boolean);
    return allowedOrigins.includes(origin);
}

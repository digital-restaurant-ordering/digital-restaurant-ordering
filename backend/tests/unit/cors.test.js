import test from "node:test";
import assert from "node:assert/strict";

process.env.FRONTEND_URL = "http://localhost:5173, https://app.example.com";
const { isAllowedOrigin } = await import("../../src/config/cors.js");

test("allows configured frontend origins and requests without a browser origin", () => {
    assert.equal(isAllowedOrigin("http://localhost:5173"), true);
    assert.equal(isAllowedOrigin("https://app.example.com"), true);
    assert.equal(isAllowedOrigin(undefined), true);
});

test("does not allow origins that are not in the frontend allowlist", () => {
    assert.equal(isAllowedOrigin("https://unexpected.example"), false);
});

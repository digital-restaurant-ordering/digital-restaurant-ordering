import test from "node:test";
import assert from "node:assert/strict";

// Supply inert configuration before loading the database and Firebase modules.
process.env.DATABASE_URL = "postgresql://test:test@127.0.0.1:1/test";
process.env.FIREBASE_PROJECT_ID = "restaurant-module-tests";
process.env.DOTENV_CONFIG_PATH = "NUL";

const [{ default: pool }, controller, { authenticate }] = await Promise.all([
    import("../../src/config/database.js"),
    import("../../src/modules/restaurants/restaurant.controller.js"),
    import("../../src/middleware/authenticate.js")
]);

const restaurantId = "018f47c2-7b2a-7cc3-8a9e-123456789abc";

function response() {
    return {
        statusCode: 200,
        body: null,
        status(code) { this.statusCode = code; return this; },
        json(body) { this.body = body; return this; }
    };
}

test("lists active restaurants successfully", async (t) => {
    const restaurants = [{ id: restaurantId, name: "Cafe", status: "active" }];
    const query = t.mock.method(pool, "query", async (sql) => {
        assert.match(sql, /WHERE status = 'active'/);
        return { rows: restaurants };
    });
    const res = response();
    await controller.getRestaurants({}, res, assert.fail);
    assert.deepEqual(res.body, { success: true, restaurants });
    assert.equal(query.mock.callCount(), 1);
});

test("rejects an invalid restaurant id without querying the database", async (t) => {
    const query = t.mock.method(pool, "query", async () => assert.fail("unexpected query"));
    const res = response();
    await controller.getRestaurantById({ params: { id: "bad-id" } }, res, assert.fail);
    assert.equal(res.statusCode, 400);
    assert.equal(query.mock.callCount(), 0);
});

test("returns 404 for a missing or inactive restaurant", async (t) => {
    t.mock.method(pool, "query", async () => ({ rows: [] }));
    const res = response();
    await controller.getRestaurantById({ params: { id: restaurantId } }, res, assert.fail);
    assert.equal(res.statusCode, 404);
});

test("rejects invalid update fields before querying the database", async (t) => {
    const query = t.mock.method(pool, "query", async () => assert.fail("unexpected query"));
    const res = response();
    await controller.patchRestaurant({
        params: { id: restaurantId },
        body: { status: "deleted" },
        user: { uid: "firebase-user" }
    }, res, assert.fail);
    assert.equal(res.statusCode, 400);
    assert.equal(query.mock.callCount(), 0);
});

test("requires authentication for restaurant updates", async () => {
    const res = response();
    let called = false;
    await authenticate({ headers: {} }, res, () => { called = true; });
    assert.equal(res.statusCode, 401);
    assert.equal(called, false);
});

test("denies updates without an active restaurant-wide admin or manager membership", async (t) => {
    let calls = 0;
    t.mock.method(pool, "query", async (sql) => {
        calls += 1;
        return sql.startsWith("UPDATE") ? { rows: [] } : { rowCount: 1, rows: [{}] };
    });
    const res = response();
    let forwarded;
    await controller.patchRestaurant({
        params: { id: restaurantId },
        body: { name: "Updated" },
        user: { uid: "firebase-user" }
    }, res, (error) => { forwarded = error; });
    assert.equal(forwarded.status, 403);
    assert.equal(calls, 2);
});

test("updates a restaurant for an authorized restaurant-wide manager", async (t) => {
    const updated = { id: restaurantId, name: "Updated Cafe", status: "active" };
    t.mock.method(pool, "query", async (sql, params) => {
        assert.match(sql, /rm\.branch_id IS NULL/);
        assert.match(sql, /rm\.status = 'active'/);
        assert.match(sql, /rm\.role IN \('admin', 'manager'\)/);
        assert.equal(params[0], restaurantId);
        assert.equal(params[5], "firebase-manager");
        return { rows: [updated] };
    });
    const res = response();
    await controller.patchRestaurant({
        params: { id: restaurantId },
        body: { name: "Updated Cafe" },
        user: { uid: "firebase-manager" }
    }, res, assert.fail);
    assert.deepEqual(res.body, { success: true, restaurant: updated });
});

test("passes database constraint errors to the shared error handler", async (t) => {
    const constraintError = Object.assign(new Error("unique violation"), { code: "23505" });
    t.mock.method(pool, "query", async () => { throw constraintError; });
    let forwarded;
    await controller.patchRestaurant({
        params: { id: restaurantId },
        body: { name: "Updated" },
        user: { uid: "firebase-user" }
    }, response(), (error) => { forwarded = error; });
    assert.equal(forwarded, constraintError);
});

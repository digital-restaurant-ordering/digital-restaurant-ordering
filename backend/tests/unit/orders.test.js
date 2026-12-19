import test from "node:test";
import assert from "node:assert/strict";

process.env.DATABASE_URL = "postgresql://test:test@127.0.0.1:1/test";
process.env.DOTENV_CONFIG_PATH = "NUL";

const [{ getMyOrderById, patchOrderStatus, postOrder }, { default: pool }] = await Promise.all([
    import("../../src/modules/orders/order.controller.js"),
    import("../../src/config/database.js")
]);
const { getMyOrders } = await import("../../src/modules/orders/order.controller.js");

const branchId = "018f47c2-7b2a-7cc3-8a9e-123456789abc";
const menuItemId = "018f47c2-7b2a-7cc3-8a9e-123456789abd";

function response() {
    return {
        statusCode: 200,
        body: null,
        status(code) { this.statusCode = code; return this; },
        json(body) { this.body = body; return this; }
    };
}

test("rejects an invalid order before opening a database connection", async (t) => {
    const connect = t.mock.method(pool, "connect", async () => assert.fail("unexpected database connection"));
    const res = response();
    await postOrder({ body: { branch_id: branchId, order_type: "pickup", items: [] }, user: { uid: "customer" } }, res, assert.fail);
    assert.equal(res.statusCode, 400);
    assert.equal(connect.mock.callCount(), 0);
});

test("lists only the authenticated customer's orders with bounded pagination", async (t) => {
    const orders = [{ id: "order-id", order_number: "ORD-1", total: "10.50" }];
    const query = t.mock.method(pool, "query", async (sql, params) => {
        assert.match(sql, /WHERE u\.firebase_uid = \$1/);
        assert.match(sql, /LIMIT \$2 OFFSET \$3/);
        assert.deepEqual(params, ["firebase-customer", 10, 5]);
        return { rows: orders };
    });
    const res = response();
    await getMyOrders({ user: { uid: "firebase-customer" }, query: { limit: "10", offset: "5" } }, res, assert.fail);
    assert.deepEqual(res.body, { success: true, orders, pagination: { limit: 10, offset: 5 } });
    assert.equal(query.mock.callCount(), 1);
});

test("rejects an out-of-range order page before querying", async (t) => {
    const query = t.mock.method(pool, "query", async () => assert.fail("unexpected database query"));
    const res = response();
    await getMyOrders({ user: { uid: "firebase-customer" }, query: { limit: "101" } }, res, assert.fail);
    assert.equal(res.statusCode, 400);
    assert.equal(query.mock.callCount(), 0);
});

test("returns order details with their stored item and modifier snapshots", async (t) => {
    const orderId = "018f47c2-7b2a-7cc3-8a9e-123456789abd";
    const itemId = "018f47c2-7b2a-7cc3-8a9e-123456789abe";
    let call = 0;
    const query = t.mock.method(pool, "query", async (sql, params) => {
        call += 1;
        if (call === 1) {
            assert.match(sql, /u\.firebase_uid = \$1 AND o\.id = \$2/);
            assert.deepEqual(params, ["firebase-customer", orderId]);
            return { rows: [{ id: orderId, total: "10.50" }] };
        }
        if (call === 2) return { rows: [{ id: itemId, item_name: "Noodles", quantity: 2, line_total: "10.50" }] };
        assert.match(sql, /WHERE oi\.order_id = \$1/);
        return { rows: [{ order_item_id: itemId, modifier_id: null, modifier_name: "Extra tofu", additional_price: "0.75" }] };
    });
    const res = response();
    await getMyOrderById({ params: { id: orderId }, user: { uid: "firebase-customer" } }, res, assert.fail);
    assert.equal(res.body.order.total, "10.50");
    assert.deepEqual(res.body.order.items[0].modifiers, [{ id: null, name: "Extra tofu", additional_price: "0.75" }]);
    assert.equal(query.mock.callCount(), 3);
});

test("rejects malformed order ids without querying", async (t) => {
    const query = t.mock.method(pool, "query", async () => assert.fail("unexpected database query"));
    const res = response();
    await getMyOrderById({ params: { id: "not-a-uuid" }, user: { uid: "firebase-customer" } }, res, assert.fail);
    assert.equal(res.statusCode, 400);
    assert.equal(query.mock.callCount(), 0);
});

test("rejects an invalid staff status before opening a transaction", async (t) => {
    const connect = t.mock.method(pool, "connect", async () => assert.fail("unexpected database connection"));
    const res = response();
    await patchOrderStatus({ params: { id: "018f47c2-7b2a-7cc3-8a9e-123456789abc" }, body: { status: "refunded" }, user: { uid: "staff" } }, res, assert.fail);
    assert.equal(res.statusCode, 400);
    assert.equal(connect.mock.callCount(), 0);
});

test("lets an authorized cook advance an order and records history atomically", async (t) => {
    const orderId = "018f47c2-7b2a-7cc3-8a9e-123456789abc";
    const branchId = "018f47c2-7b2a-7cc3-8a9e-123456789abd";
    const statements = [];
    const client = {
        async query(sql, params = []) {
            const statement = sql.trim();
            statements.push(statement);
            if (statement === "BEGIN" || statement === "COMMIT") return { rowCount: 0, rows: [] };
            if (statement.startsWith("SELECT id, branch_id, status FROM orders")) {
                assert.deepEqual(params, [orderId]);
                return { rowCount: 1, rows: [{ id: orderId, branch_id: branchId, status: "accepted" }] };
            }
            if (statement.includes("FROM restaurant_memberships rm")) {
                assert.deepEqual(params, ["firebase-cook", branchId]);
                return { rowCount: 1, rows: [{ user_id: "database-cook-id", role: "cook" }] };
            }
            if (statement.startsWith("UPDATE orders")) {
                assert.deepEqual(params, [orderId, "preparing", "accepted"]);
                return { rowCount: 1, rows: [{ id: orderId, status: "preparing", order_number: "ORD-1", total: "10.50" }] };
            }
            if (statement.startsWith("INSERT INTO order_history")) {
                assert.deepEqual(params, [orderId, "database-cook-id", "preparing", "Started cooking"]);
                return { rowCount: 1, rows: [] };
            }
            assert.fail(`Unexpected SQL in status flow: ${statement}`);
        },
        release() { statements.push("RELEASE"); }
    };
    t.mock.method(pool, "connect", async () => client);

    const res = response();
    await patchOrderStatus({ params: { id: orderId }, body: { status: "preparing", note: "Started cooking" }, user: { uid: "firebase-cook" } }, res, assert.fail);
    assert.equal(res.body.order.status, "preparing");
    assert.equal(statements.at(-2), "COMMIT");
    assert.equal(statements.at(-1), "RELEASE");
});

test("rejects invalid order transitions and rolls back", async (t) => {
    const statements = [];
    const client = {
        async query(sql) {
            const statement = sql.trim();
            statements.push(statement);
            if (statement.startsWith("SELECT id, branch_id, status FROM orders")) {
                return { rowCount: 1, rows: [{ id: "order-id", branch_id: "branch-id", status: "placed" }] };
            }
            return { rowCount: 0, rows: [] };
        },
        release() { statements.push("RELEASE"); }
    };
    t.mock.method(pool, "connect", async () => client);
    let forwarded;
    await patchOrderStatus({ params: { id: "018f47c2-7b2a-7cc3-8a9e-123456789abc" }, body: { status: "ready" }, user: { uid: "firebase-cook" } }, response(), (error) => { forwarded = error; });
    assert.equal(forwarded.status, 409);
    assert.equal(statements.at(-2), "ROLLBACK");
    assert.equal(statements.at(-1), "RELEASE");
});

test("rolls back when the authenticated customer has not synchronized a profile", async (t) => {
    const statements = [];
    const client = {
        async query(sql) {
            statements.push(sql.trim());
            if (sql.includes("FROM users")) return { rowCount: 0, rows: [] };
            return { rowCount: 0, rows: [] };
        },
        release() { statements.push("RELEASE"); }
    };
    t.mock.method(pool, "connect", async () => client);

    let forwarded;
    await postOrder({
        body: {
            branch_id: branchId,
            order_type: "pickup",
            items: [{ menu_item_id: menuItemId, quantity: 1 }]
        },
        user: { uid: "customer-without-profile" }
    }, response(), (error) => { forwarded = error; });

    assert.equal(forwarded.status, 404);
    assert.equal(statements[0], "BEGIN");
    assert.equal(statements[2], "ROLLBACK");
    assert.equal(statements.at(-1), "RELEASE");
});

test("creates an order from database prices and commits its item and modifier snapshots", async (t) => {
    const orderId = "018f47c2-7b2a-7cc3-8a9e-123456789abd";
    const orderItemId = "018f47c2-7b2a-7cc3-8a9e-123456789abe";
    const modifierId = "018f47c2-7b2a-7cc3-8a9e-123456789abf";
    const statements = [];
    const client = {
        async query(sql, params = []) {
            const statement = sql.trim();
            statements.push(statement);
            if (statement === "BEGIN" || statement === "COMMIT") return { rowCount: 0, rows: [] };
            if (statement.includes("FROM users")) return { rowCount: 1, rows: [{ id: "database-user-id" }] };
            if (statement.includes("FROM branches b")) return { rowCount: 1, rows: [{ id: branchId }] };
            if (statement.includes("FROM menu_items mi")) {
                return { rowCount: 1, rows: [{ menu_item_id: menuItemId, item_name: "Noodles", unit_price: "4.50", currency: "USD", is_available: true }] };
            }
            if (statement.includes("FROM modifiers m")) {
                return { rowCount: 1, rows: [{ id: modifierId, menu_item_id: menuItemId, name: "Extra tofu", additional_price: "0.75", currency: "USD" }] };
            }
            if (statement.startsWith("INSERT INTO orders")) {
                assert.equal(params[1], "database-user-id");
                assert.equal(params[5], "USD");
                return { rowCount: 1, rows: [{ id: orderId, order_number: "ORD-test", status: "placed", order_type: "pickup", currency: "USD" }] };
            }
            if (statement.startsWith("INSERT INTO order_items")) {
                assert.equal(params[3], "4.50");
                assert.equal(params[4], 2);
                assert.equal(params[5], "10.50");
                return { rowCount: 1, rows: [{ id: orderItemId, item_name: "Noodles", unit_price: "4.50", quantity: 2, line_total: "10.50" }] };
            }
            if (statement.startsWith("INSERT INTO order_item_modifiers")) {
                assert.deepEqual(params, [orderItemId, modifierId, "Extra tofu", "0.75"]);
                return { rowCount: 1, rows: [{ id: "snapshot-id" }] };
            }
            if (statement.startsWith("UPDATE orders")) {
                assert.equal(params[1], "10.50");
                return { rowCount: 1, rows: [{ subtotal: "10.50", tax_amount: "0.00", service_charge: "0.00", discount_amount: "0.00", total: "10.50" }] };
            }
            if (statement.startsWith("INSERT INTO order_history")) {
                assert.deepEqual(params, [orderId, "database-user-id", "Customer placed order"]);
                return { rowCount: 1, rows: [] };
            }
            assert.fail(`Unexpected SQL in order flow: ${statement}`);
        },
        release() { statements.push("RELEASE"); }
    };
    t.mock.method(pool, "connect", async () => client);

    const res = response();
    await postOrder({
        body: {
            branch_id: branchId,
            order_type: "pickup",
            items: [{ menu_item_id: menuItemId, quantity: 2, modifier_ids: [modifierId] }]
        },
        user: { uid: "firebase-customer" }
    }, res, assert.fail);

    assert.equal(res.statusCode, 201);
    assert.equal(res.body.order.subtotal, "10.50");
    assert.equal(res.body.order.total, "10.50");
    assert.deepEqual(res.body.order.items, [{ id: orderItemId, item_name: "Noodles", unit_price: "4.50", quantity: 2, line_total: "10.50" }]);
    assert.equal(statements.at(-2), "COMMIT");
    assert.equal(statements.at(-1), "RELEASE");
});

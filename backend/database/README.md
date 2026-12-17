# PostgreSQL development pack

The migration `migrations/001_initial_restaurant_schema.sql` is the schema source of truth. This pack adds development data and parameterized SQL examples only; it creates no tables and does not change the schema.

## Folder structure

```text
database/
  migrations/001_initial_restaurant_schema.sql
  seeds/001_golden_spoon.sql
  queries/
    crud/       parameterized table operations, grouped by domain
    business/   multi-step order, payment, kitchen, and inventory operations
    reports/    date-range operational and sales reports
```

## Tables and migration order

The migration defines 19 tables: `users`, `restaurants`, `branches`, `restaurant_memberships`, `categories`, `menu_items`, `branch_menu_items`, `modifiers`, `restaurant_tables`, `kitchen_stations`, `orders`, `order_items`, `order_item_modifiers`, `order_history`, `payments`, `ingredients`, `inventory`, `menu_item_ingredients`, and `inventory_transactions`.

Run the migration once on a development database before loading the seed. Use a **direct, non-pooled** Neon connection for schema migrations. Do not run development seeds against production. For example, in an already configured `psql` session:

```sh
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f backend/database/migrations/001_initial_restaurant_schema.sql
```

No environment file is needed by the SQL pack; supply a development connection through your normal secret-safe environment setup. The migration contains `CREATE EXTENSION`, so the connecting database role must have permission to create `pgcrypto` if it is not already installed.

## Seed data

Run the seed only after the migration:

```sh
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f backend/database/seeds/001_golden_spoon.sql
```

The seed uses deterministic UUIDs and `ON CONFLICT` updates so repeated runs update the same demo rows. It creates one Golden Spoon restaurant with two Phnom Penh branches; three synthetic users and two memberships; three categories; five menu items; ten branch prices/availability records; modifiers; dining tables; kitchen stations; ingredients; inventory; recipes; three orders and snapshots; lifecycle history; three payment attempts; and inventory transaction examples. It demonstrates USD/KHR, dine-in/pickup/delivery, and available/unavailable branch items.

Seed Firebase UIDs begin with `DEMO_ONLY_` and use `.invalid` email addresses. They are relational fixtures only: they are not Firebase accounts and cannot authenticate. Never use them to represent verified identities. For real API authentication tests, create test accounts through Firebase Authentication, sign in to obtain a valid ID token, then call the authenticated user sync endpoint (`POST /api/v1/users/sync`) with that token. Provision restaurant memberships through a trusted administrative workflow for the synchronized `users.id`; do not let a user grant themselves a staff role. Keep test accounts and the database in a development environment.

## CRUD queries

Files under `queries/crud/` group SQL by domain. Each statement documents its parameters, purpose, result, and important authorization/integrity rules. `$1`, `$2`, etc. are PostgreSQL positional bind parameters. They are examples for `pg`/node-postgres prepared calls, **not** text to replace through string interpolation.

The current backend exports a `pg` pool from `src/config/database.js`; repositories/services should call `pool.query(sql, values)` for a single statement. Always derive identity and membership from the verified request and database. Do not trust client-supplied `user_id`, role, price, totals, branch ownership, or payment state. For statement snippets containing an explicit transaction, use one checked-out pool client for every step.

Hard deletes are omitted for orders, order snapshots/history, payments, and inventory transactions. Where records have operational history or foreign-key dependents, use the provided status/active fields instead of deleting them. Membership deletion is included only as an authorized revocation example; it is not self-service.

## Business transactions

`queries/business/order_processing.sql` is a sequence, not a standalone script: begin a transaction, validate and lock the active branch and branch menu prices, validate available modifiers, compute all totals in application code from the returned authoritative prices, insert the order and snapshots, append initial history, then commit. Roll back on any failure. Use a registered user from the verified Firebase identity. The database constraints enforce order type, required dine-in table/delivery address, currencies, amount bounds, and foreign keys.

Order lifecycle changes use compare-and-set updates and insert `order_history` in the same statement/transaction. The migration enumerates valid status values but does not define which transitions or cancellation/refund permissions are allowed; the service must check those rules and restaurant/branch membership before updating.

Payment rows are separate from order status. Store only processor references, never card number/CVV data. Set `paid_at` only after processor confirmation. The schema has no refunded-amount field or separate refund ledger, so a partial refund's amount cannot be recorded or calculated. `partially_refunded` status alone is not enough to compute net revenue; keep the confirmed amount in the payment provider/application record until a schema change is approved.

Inventory business queries atomically update the quantity and append an inventory transaction in a single transaction. Quantity predicates prevent stock-out/waste from making inventory negative; a failed update must abort before inserting the ledger row. The schema stores inventory transaction quantity as positive and has no direction column for `adjustment`; include an explicit direction in validated application logic and the transaction note. Historical adjustment direction cannot be reliably reconstructed from the schema alone.

## Reporting queries

Reports use bound date-range parameters (`$1` inclusive start, `$2` exclusive end) and optional restaurant/branch UUIDs where relevant. Group monetary values by currency. Sales revenue is calculated from `payments.status = 'paid'` and processor-confirmed `paid_at`; fully refunded records are excluded. Partially refunded original amounts are reported separately and must not be presented as net revenue because the schema does not store the refund amount. Queries aggregate payments before joins where needed to avoid multiplying revenue.

The payment-method status breakdown filters payment `created_at`, not refund time: payments have no `updated_at` or refund timestamp. Best-selling/category reports use order item quantities and line values for orders with a paid record; the schema has no allocation from payment amounts to individual items, so those line values must not be presented as net cash revenue. Existing indexes support customer order lookup, branch/status order lookup, order details, and inventory history; the migration has no index on payment `paid_at`, general order `created_at`, or order-item preparation status, so broad date/status reports may scan more rows. No index changes are made in this pack.

Sales by category joins each sold item to its current category; category assignment is not snapshotted in orders, so moving a menu item can reclassify old sales. Preparation duration cannot be calculated because the schema stores no preparation-state timestamps; the kitchen report therefore reports counts and units by current item preparation status rather than inventing durations.

## Validation and limits

- The files were checked against the columns, data types, foreign keys, checks, uniqueness rules, and indexes in the migration; no schema changes are included.
- Seed insertion order follows foreign-key dependencies and all seed IDs are deterministic. The script runs in a transaction and can be rerun in a development database.
- Run the seed and CRUD/business snippets only on a disposable development database. Do not execute destructive SQL against production.
- SQL uses bind parameters. The services must validate list lengths, positive quantities, matching currencies, duplicate item IDs, branch-to-restaurant ownership, authorization, processor results, and lifecycle rules where the schema has no corresponding constraint.
- Partial refund amounts, inventory adjustment direction, historical category snapshots, order modifier quantity semantics, and kitchen preparation timestamps are not representable in the current schema. This pack documents those gaps and does not invent columns or business rules.
- PostgreSQL syntax has not been validated against a live database unless separately reported by the person executing the snippets. Parameterized SQL files are query templates and must be run through a PostgreSQL driver that binds the documented parameters.

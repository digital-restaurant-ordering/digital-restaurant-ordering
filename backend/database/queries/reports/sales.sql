-- Common parameters: $1 from timestamptz (inclusive), $2 until timestamptz (exclusive),
-- $3 optional restaurant UUID, $4 optional branch UUID. All revenue is from payments.status='paid'
-- and grouped by payment currency. Fully refunded records are excluded from revenue; partially
-- refunded payment amounts are NOT treated as net revenue because the schema stores no refund amount.

-- Daily sales. Result: UTC day, currency, paid payment count, gross paid revenue.
SELECT date_trunc('day', p.paid_at AT TIME ZONE 'UTC') AS sales_day,
       p.currency, COUNT(*) AS paid_payment_count, SUM(p.amount) AS paid_revenue
FROM payments p JOIN orders o ON o.id = p.order_id JOIN branches b ON b.id = o.branch_id
WHERE p.status = 'paid' AND p.paid_at >= $1 AND p.paid_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY sales_day, p.currency ORDER BY sales_day, p.currency;

-- Weekly sales. Same date and optional restaurant/branch parameters as daily sales.
SELECT date_trunc('week', p.paid_at AT TIME ZONE 'UTC') AS sales_week,
       p.currency, COUNT(*) AS paid_payment_count, SUM(p.amount) AS paid_revenue
FROM payments p JOIN orders o ON o.id = p.order_id JOIN branches b ON b.id = o.branch_id
WHERE p.status = 'paid' AND p.paid_at >= $1 AND p.paid_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY sales_week, p.currency ORDER BY sales_week, p.currency;

-- Monthly sales.
SELECT date_trunc('month', p.paid_at AT TIME ZONE 'UTC') AS sales_month,
       p.currency, COUNT(*) AS paid_payment_count, SUM(p.amount) AS paid_revenue
FROM payments p JOIN orders o ON o.id = p.order_id JOIN branches b ON b.id = o.branch_id
WHERE p.status = 'paid' AND p.paid_at >= $1 AND p.paid_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY sales_month, p.currency ORDER BY sales_month, p.currency;

-- Yearly sales.
SELECT date_trunc('year', p.paid_at AT TIME ZONE 'UTC') AS sales_year,
       p.currency, COUNT(*) AS paid_payment_count, SUM(p.amount) AS paid_revenue
FROM payments p JOIN orders o ON o.id = p.order_id JOIN branches b ON b.id = o.branch_id
WHERE p.status = 'paid' AND p.paid_at >= $1 AND p.paid_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY sales_year, p.currency ORDER BY sales_year, p.currency;

-- Revenue by branch. Paid records only; grouping by currency prevents USD/KHR addition.
SELECT b.id AS branch_id, b.name AS branch_name, p.currency,
       COUNT(*) AS paid_payment_count, SUM(p.amount) AS paid_revenue
FROM payments p JOIN orders o ON o.id = p.order_id JOIN branches b ON b.id = o.branch_id
WHERE p.status = 'paid' AND p.paid_at >= $1 AND p.paid_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY b.id, b.name, p.currency ORDER BY b.name, p.currency;

-- Revenue by restaurant. Join payment rows directly through orders; no item joins to multiply totals.
SELECT r.id AS restaurant_id, r.name AS restaurant_name, p.currency,
       COUNT(*) AS paid_payment_count, SUM(p.amount) AS paid_revenue
FROM payments p JOIN orders o ON o.id = p.order_id
JOIN branches b ON b.id = o.branch_id JOIN restaurants r ON r.id = b.restaurant_id
WHERE p.status = 'paid' AND p.paid_at >= $1 AND p.paid_at < $2
  AND ($3::uuid IS NULL OR r.id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY r.id, r.name, p.currency ORDER BY r.name, p.currency;

-- Payment-method breakdown for payment rows created in the requested interval, with full refunds
-- and partial-refund gross kept distinct. The schema has no refund timestamp, so this is not a
-- report of refunds issued during the interval. Partial refund amounts cannot be netted here.
SELECT p.currency, p.payment_method,
       COUNT(*) FILTER (WHERE p.status = 'pending') AS pending_count,
       COUNT(*) FILTER (WHERE p.status = 'failed') AS failed_count,
       COUNT(*) FILTER (WHERE p.status = 'paid') AS paid_count,
       SUM(p.amount) FILTER (WHERE p.status = 'paid') AS paid_amount,
       COUNT(*) FILTER (WHERE p.status = 'refunded') AS refunded_count,
       SUM(p.amount) FILTER (WHERE p.status = 'refunded') AS fully_refunded_amount,
       COUNT(*) FILTER (WHERE p.status = 'partially_refunded') AS partially_refunded_count,
       SUM(p.amount) FILTER (WHERE p.status = 'partially_refunded') AS partial_refund_original_gross
FROM payments p JOIN orders o ON o.id = p.order_id JOIN branches b ON b.id = o.branch_id
WHERE p.created_at >= $1 AND p.created_at < $2
  AND ($3::uuid IS NULL OR b.restaurant_id = $3) AND ($4::uuid IS NULL OR b.id = $4)
GROUP BY p.currency, p.payment_method ORDER BY p.currency, p.payment_method;

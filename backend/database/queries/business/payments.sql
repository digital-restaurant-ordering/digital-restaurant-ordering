-- Create a payment attempt for an order. $1 order_id, $2 amount, $3 currency,
-- $4 payment_method, $5 transaction_reference. Result: pending payment row.
-- Validate order ownership/membership and amount/currency in the application. Never accept card data.
INSERT INTO payments (order_id, amount, currency, payment_method, transaction_reference)
VALUES ($1, $2, $3, $4, $5)
RETURNING id, order_id, amount, currency, payment_method, status, transaction_reference;

-- Record a processor-confirmed result. $1 payment_id, $2 paid|failed, $3 reference.
-- Result: updated payment. Payment status remains independent of orders.status.
UPDATE payments SET status = $2, transaction_reference = COALESCE($3, transaction_reference),
  paid_at = CASE WHEN $2 = 'paid' THEN COALESCE(paid_at, NOW()) ELSE paid_at END
WHERE id = $1 AND status = 'pending' AND $2 IN ('paid', 'failed')
RETURNING id, order_id, amount, currency, status, transaction_reference, paid_at;

-- Record a refund status after processor confirmation. $1 payment_id, $2 full|partial status.
-- For a full refund, set status='refunded'; partial refund uses 'partially_refunded'.
-- Result: updated row. The schema stores no refunded amount or separate refund ledger row, so the
-- actual partial refund amount cannot be recorded or reconstructed here. Persist that amount in
-- the payment provider/application system until a schema change is approved.
UPDATE payments SET status = $2
WHERE id = $1 AND status IN ('paid', 'partially_refunded')
  AND $2 IN ('refunded', 'partially_refunded')
RETURNING id, order_id, amount, currency, status;

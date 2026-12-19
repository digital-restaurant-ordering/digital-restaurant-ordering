-- payments INSERT: $1 order_id, $2 amount, $3 currency, $4 payment_method, $5 transaction_reference.
-- Result: pending payment row. Never store card numbers, CVV, or other cardholder credentials.
-- Validate amount/currency against the order and processor response in application logic.
INSERT INTO payments (order_id, amount, currency, payment_method, transaction_reference)
VALUES ($1, $2, $3, $4, $5)
RETURNING id, order_id, amount, currency, payment_method, status, transaction_reference, created_at;

-- payments SELECT: $1 order_id. Result: payment records; keep separate from order lifecycle status.
SELECT id, order_id, amount, currency, payment_method, status, transaction_reference, paid_at, created_at
FROM payments WHERE order_id = $1 ORDER BY created_at, id;

-- payments UPDATE: $1 payment id, $2 processor-confirmed status, $3 transaction reference.
-- Result: updated record. Application validates allowed transitions and records paid_at only on paid.
UPDATE payments SET status = $2, transaction_reference = COALESCE($3, transaction_reference),
  paid_at = CASE WHEN $2 = 'paid' THEN COALESCE(paid_at, NOW()) ELSE paid_at END
WHERE id = $1 AND $2 IN ('pending', 'paid', 'failed', 'refunded', 'partially_refunded')
RETURNING id, order_id, amount, currency, payment_method, status, transaction_reference, paid_at;
-- Payment DELETE omitted: payment records are financial history and must be retained.

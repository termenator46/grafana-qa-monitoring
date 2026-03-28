-- ============================================================
-- payment_qa.sql
-- Failed/pending transaction tracking for QA validation
-- ============================================================

-- ---- 1. Transaction status breakdown ----

SELECT
  DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00')    AS time,
  status,
  COUNT(*)                                         AS count,
  SUM(amount)                                      AS total_amount,
  AVG(amount)                                      AS avg_amount
FROM transactions
WHERE
  account_id = $account_id
  AND $__timeFilter(created_at)
GROUP BY
  DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00'),
  status
ORDER BY time ASC;


-- ---- 2. Stuck pending transactions ----
-- Pending > 15 minutes without status change = QA flag

SELECT
  t.id                                             AS transaction_id,
  t.user_id,
  t.amount,
  t.currency,
  t.provider,
  t.created_at,
  TIMESTAMPDIFF(MINUTE, t.created_at, NOW())       AS pending_minutes,
  t.error_code,
  t.error_message
FROM transactions t
WHERE
  t.account_id = $account_id
  AND t.status = 'pending'
  AND t.created_at < DATE_SUB(NOW(), INTERVAL 15 MINUTE)
ORDER BY t.created_at ASC;


-- ---- 3. Failed transaction error breakdown ----

SELECT
  t.error_code,
  t.provider,
  COUNT(*)                                         AS occurrences,
  COUNT(DISTINCT t.user_id)                        AS affected_users,
  MAX(t.created_at)                                AS last_seen
FROM transactions t
WHERE
  t.account_id = $account_id
  AND t.status = 'failed'
  AND $__timeFilter(t.created_at)
GROUP BY t.error_code, t.provider
ORDER BY occurrences DESC
LIMIT 20;


-- ---- 4. Callback/webhook delivery failures ----

SELECT
  DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00')    AS time,
  COUNT(*)                                         AS failed_callbacks,
  COUNT(DISTINCT transaction_id)                   AS transactions_affected
FROM webhook_logs
WHERE
  account_id = $account_id
  AND status != 200
  AND $__timeFilter(created_at)
GROUP BY DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00')
ORDER BY time ASC;

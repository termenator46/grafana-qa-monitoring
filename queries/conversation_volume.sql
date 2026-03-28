-- ============================================================
-- conversation_volume.sql
-- Hourly conversation counts by brand/channel
-- Grafana variable: $account_id, $__timeFilter()
-- ============================================================

SELECT
  DATE_FORMAT(c.created_at, '%Y-%m-%d %H:00:00') AS time,
  COUNT(*)                                         AS total_conversations,
  SUM(CASE WHEN c.status = 'open'     THEN 1 ELSE 0 END) AS open_count,
  SUM(CASE WHEN c.status = 'resolved' THEN 1 ELSE 0 END) AS resolved_count,
  SUM(CASE WHEN c.status = 'pending'  THEN 1 ELSE 0 END) AS pending_count,
  i.channel_type                                   AS channel
FROM conversations c
JOIN inboxes i ON i.id = c.inbox_id
WHERE
  c.account_id = $account_id
  AND $__timeFilter(c.created_at)
GROUP BY
  DATE_FORMAT(c.created_at, '%Y-%m-%d %H:00:00'),
  i.channel_type
ORDER BY time ASC;


-- ============================================================
-- Daily summary with response time percentiles
-- ============================================================

SELECT
  DATE(c.created_at)                               AS date,
  COUNT(*)                                         AS total,
  AVG(TIMESTAMPDIFF(SECOND, c.created_at, c.first_reply_created_at)) AS avg_frt_seconds,
  MAX(TIMESTAMPDIFF(SECOND, c.created_at, c.first_reply_created_at)) AS max_frt_seconds,
  SUM(CASE WHEN c.status = 'resolved' THEN 1 ELSE 0 END) AS resolved
FROM conversations c
WHERE
  c.account_id = $account_id
  AND c.first_reply_created_at IS NOT NULL
  AND $__timeFilter(c.created_at)
GROUP BY DATE(c.created_at)
ORDER BY date ASC;


-- ============================================================
-- Open backlog at current moment
-- ============================================================

SELECT
  COUNT(*) AS open_backlog,
  MIN(created_at) AS oldest_open,
  TIMESTAMPDIFF(HOUR, MIN(created_at), NOW()) AS oldest_open_hours
FROM conversations
WHERE
  account_id = $account_id
  AND status = 'open';

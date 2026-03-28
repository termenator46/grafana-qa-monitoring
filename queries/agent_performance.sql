-- ============================================================
-- agent_performance.sql
-- Per-agent KPIs with time-window aggregation
-- Grafana variable: $account_id, $__timeFilter()
-- ============================================================

SELECT
  a.name                                            AS agent_name,
  a.email                                           AS agent_email,
  COUNT(DISTINCT c.id)                              AS conversations_handled,
  COUNT(m.id)                                       AS messages_sent,
  SUM(CASE WHEN c.status = 'resolved' THEN 1 ELSE 0 END) AS resolved,
  ROUND(
    SUM(CASE WHEN c.status = 'resolved' THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(DISTINCT c.id), 0),
    1
  )                                                 AS resolution_rate_pct,
  ROUND(
    AVG(TIMESTAMPDIFF(MINUTE, c.created_at, c.first_reply_created_at)), 1
  )                                                 AS avg_frt_minutes
FROM agents a
JOIN conversations c  ON c.assignee_id = a.id
LEFT JOIN messages m  ON m.conversation_id = c.id
                     AND m.account_id = c.account_id
                     AND m.message_type = 1          -- outgoing messages only
WHERE
  c.account_id = $account_id
  AND $__timeFilter(c.created_at)
GROUP BY a.id, a.name, a.email
ORDER BY conversations_handled DESC;


-- ============================================================
-- Message volume per agent per hour (for heatmap panel)
-- ============================================================

SELECT
  DATE_FORMAT(m.created_at, '%Y-%m-%d %H:00:00') AS time,
  a.name                                           AS agent,
  COUNT(m.id)                                      AS messages
FROM messages m
JOIN agents a ON a.id = m.sender_id AND a.account_id = m.account_id
WHERE
  m.account_id = $account_id
  AND m.message_type = 1
  AND $__timeFilter(m.created_at)
GROUP BY
  DATE_FORMAT(m.created_at, '%Y-%m-%d %H:00:00'),
  a.name
ORDER BY time ASC;

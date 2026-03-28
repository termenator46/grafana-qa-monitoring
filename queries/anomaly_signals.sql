-- ============================================================
-- anomaly_signals.sql
-- Spike detection, telemetry gaps, no-reply alerts
-- ============================================================

-- ---- 1. Conversation spike detection ----
-- Flags hours where volume > 2x the 7-day rolling average

SELECT
  current_hour.hour_bucket                         AS time,
  current_hour.count                               AS current_volume,
  ROUND(rolling.avg_volume, 1)                     AS rolling_avg_7d,
  ROUND(current_hour.count / NULLIF(rolling.avg_volume, 0), 2) AS spike_ratio,
  CASE
    WHEN current_hour.count > rolling.avg_volume * 2 THEN 'SPIKE'
    WHEN current_hour.count < rolling.avg_volume * 0.3 THEN 'DROP'
    ELSE 'normal'
  END AS signal
FROM (
  SELECT
    DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00') AS hour_bucket,
    COUNT(*) AS count
  FROM conversations
  WHERE account_id = $account_id
    AND $__timeFilter(created_at)
  GROUP BY DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00')
) current_hour
JOIN (
  SELECT
    DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00') AS hour_bucket,
    AVG(daily_count) OVER (
      ORDER BY DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00')
      ROWS BETWEEN 167 PRECEDING AND 1 PRECEDING
    ) AS avg_volume
  FROM (
    SELECT
      DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00') AS created_at,
      COUNT(*) AS daily_count
    FROM conversations
    WHERE account_id = $account_id
      AND created_at >= DATE_SUB(NOW(), INTERVAL 14 DAY)
    GROUP BY DATE_FORMAT(created_at, '%Y-%m-%d %H:00:00')
  ) sub
) rolling ON rolling.hour_bucket = current_hour.hour_bucket
WHERE signal != 'normal'
ORDER BY time DESC;


-- ---- 2. Telemetry gap detection ----
-- Registrations without follow-up events within 5 minutes

SELECT
  r.user_id,
  r.created_at                                     AS registered_at,
  TIMESTAMPDIFF(MINUTE, r.created_at, NOW())       AS minutes_since_registration,
  CASE WHEN e.user_id IS NULL THEN 'NO_FOLLOWUP' ELSE 'ok' END AS signal
FROM registrations r
LEFT JOIN telemetry_events e
  ON e.user_id = r.user_id
  AND e.event_type IN ('login', 'profile_complete', 'first_deposit')
  AND e.created_at BETWEEN r.created_at AND DATE_ADD(r.created_at, INTERVAL 5 MINUTE)
WHERE
  r.account_id = $account_id
  AND r.created_at >= DATE_SUB(NOW(), INTERVAL 24 HOUR)
  AND e.user_id IS NULL
ORDER BY r.created_at DESC;


-- ---- 3. No-reply alert ----
-- Open conversations with no agent reply for over 30 minutes

SELECT
  c.id                                             AS conversation_id,
  c.created_at                                     AS opened_at,
  TIMESTAMPDIFF(MINUTE, c.created_at, NOW())       AS waiting_minutes,
  c.assignee_id,
  a.name                                           AS assigned_agent
FROM conversations c
LEFT JOIN agents a ON a.id = c.assignee_id
WHERE
  c.account_id = $account_id
  AND c.status = 'open'
  AND c.first_reply_created_at IS NULL
  AND c.created_at < DATE_SUB(NOW(), INTERVAL 30 MINUTE)
ORDER BY c.created_at ASC;

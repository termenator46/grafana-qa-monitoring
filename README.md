# Grafana QA Monitoring Suite

Multi-instance Grafana dashboard collection for customer support quality monitoring, agent KPI tracking, and anomaly detection — deployed across multiple production brands.

## Dashboards included

| File | Purpose |
|---|---|
| `dashboards/support-overview.json` | Conversation volume, open/closed ratio, response times |
| `dashboards/agent-kpis.json` | Per-agent metrics: CSAT, avg handle time, resolution rate |
| `dashboards/anomaly-detection.json` | Spike detection, no-reply alerts, telemetry gaps |

## SQL queries

| File | Description |
|---|---|
| `queries/conversation_volume.sql` | Hourly/daily conversation counts by brand and channel |
| `queries/agent_performance.sql` | Per-agent KPIs with time-window aggregation |
| `queries/anomaly_signals.sql` | Detects spikes, gaps, and unusual patterns in support data |
| `queries/payment_qa.sql` | Failed/pending transaction tracking for QA validation |

## Architecture

```
Chatwoot DB (MySQL) ──► Grafana (MySQL datasource)
                              │
              ┌───────────────┼───────────────┐
              ▼               ▼               ▼
     Support Overview    Agent KPIs    Anomaly Detection
```

Multiple isolated Chatwoot instances → each mapped to a separate Grafana datasource with per-brand `account_id` filtering.

## Setup

1. Add your MySQL datasource in Grafana (`Configuration → Data Sources`)
2. Import dashboards via `Dashboards → Import → Upload JSON`
3. Set the `$account_id` and `$brand` variables in each dashboard
4. Configure alert thresholds in `anomaly-detection.json`

## Key metrics tracked

**Support Operations**
- Conversation volume by hour/day/week
- First response time (FRT) — target: < 2 min
- Resolution time — target: < 24h
- Open conversation backlog

**Agent KPIs**
- Messages sent per agent per shift
- Avg conversations handled
- Resolution rate %
- CSAT score (when available)

**Anomaly signals**
- Conversation spike (> 2× rolling average)
- Silent period alert (no new conversations for N minutes during business hours)
- Telemetry gap detection (missing registration follow-up events)
- Payment flow anomalies (pending → failed without resolution)

## Notes

- Queries use `$__timeFilter()` macro for Grafana time range compatibility
- Variable queries use raw SQL mode to avoid datasource type mismatches
- All dashboards tested on Grafana 9.x and 10.x
- `account_id` must match the Chatwoot instance — verify before import

## Background

Built for production monitoring across three separate Chatwoot instances (different brands, isolated databases). Solved cross-instance `account_id` mismatches, `$__timeFilter()` macro edge cases in variable queries, and authentication inconsistencies (Bearer vs api_access_token).

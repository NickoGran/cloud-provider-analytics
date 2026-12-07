-- Cloud Provider Analytics - Evaluación Final
-- Keyspace: cloud_provider_analytics

USE cloud_provider_analytics;

-- Tabla 1: consulta diaria FinOps
CREATE TABLE IF NOT EXISTS org_daily_usage_by_service (
    org_id text,
    service text,
    usage_date date,
    daily_cost_usd double,
    requests bigint,
    genai_tokens bigint,
    carbon_kg double,
    event_count int,
    negative_cost_events int,
    cost_spike_events int,
    PRIMARY KEY ((org_id, service), usage_date)
) WITH CLUSTERING ORDER BY (usage_date DESC);

-- Tabla: top_services_cost_14d_by_org
CREATE TABLE IF NOT EXISTS top_services_cost_14d_by_org (
    org_id text,
    window_end_date date,
    rank int,
    service text,
    total_cost_usd double,
    window_start_date date,
    PRIMARY KEY ((org_id, window_end_date), rank)
) WITH CLUSTERING ORDER BY (rank ASC);

-- Tabla: tickets_by_org_date
CREATE TABLE IF NOT EXISTS tickets_by_org_date (
    org_id text,
    severity text,
    ticket_date date,
    ticket_count bigint,
    sla_breach_count bigint,
    sla_breach_rate double,
    avg_csat double,
    open_ticket_count bigint,
    PRIMARY KEY ((org_id, severity), ticket_date)
) WITH CLUSTERING ORDER BY (ticket_date DESC);

-- Tabla: revenue_by_org_month
CREATE TABLE IF NOT EXISTS revenue_by_org_month (
    org_id text,
    month date,
    subtotal_usd double,
    credits_usd double,
    taxes_usd double,
    revenue_usd double,
    invoice_count int,
    PRIMARY KEY (org_id, month)
) WITH CLUSTERING ORDER BY (month DESC);

-- Tabla: genai_tokens_by_org_date
CREATE TABLE IF NOT EXISTS genai_tokens_by_org_date (
    org_id text,
    usage_date date,
    genai_tokens bigint,
    estimated_cost_usd double,
    carbon_kg double,
    event_count bigint,
    PRIMARY KEY (org_id, usage_date)
) WITH CLUSTERING ORDER BY (usage_date DESC);

-- Tabla: cost_anomaly_mart
CREATE TABLE IF NOT EXISTS cost_anomaly_mart (
    org_id text,
    service text,
    usage_date date,
    daily_cost_usd double,
    max_event_cost_usd double,
    service_cost_p99 double,
    spike_event_count int,
    negative_cost_event_count int,
    event_count bigint,
    anomaly_flag boolean,
    PRIMARY KEY ((org_id, service), usage_date)
) WITH CLUSTERING ORDER BY (usage_date DESC);

-- Consulta obligatoria 1
SELECT usage_date, daily_cost_usd, requests
FROM org_daily_usage_by_service
WHERE org_id = 'org_ktakpuxq'
  AND service = 'compute'
  AND usage_date >= '2025-07-03'
  AND usage_date <= '2025-08-31';

-- Consulta obligatoria 2
SELECT rank, service, total_cost_usd, window_start_date
FROM top_services_cost_14d_by_org
WHERE org_id = 'org_pbhsahxt'
  AND window_end_date = '2025-08-31'
LIMIT 5;

-- Consulta obligatoria 3
SELECT
    ticket_date,
    ticket_count,
    sla_breach_count,
    sla_breach_rate,
    avg_csat,
    open_ticket_count
FROM tickets_by_org_date
WHERE org_id = 'org_w3zp08j3'
  AND severity = 'critical'
  AND ticket_date >= '2025-08-02'
  AND ticket_date <= '2025-08-31';

-- Consulta obligatoria 4
SELECT
    month,
    subtotal_usd,
    credits_usd,
    taxes_usd,
    revenue_usd,
    invoice_count
FROM revenue_by_org_month
WHERE org_id = 'org_d14ve92m';

-- Consulta obligatoria 5
SELECT
    usage_date,
    genai_tokens,
    estimated_cost_usd,
    carbon_kg,
    event_count
FROM genai_tokens_by_org_date
WHERE org_id = 'org_h2m5zja8'
  AND usage_date >= '2025-07-03'
  AND usage_date <= '2025-08-31';

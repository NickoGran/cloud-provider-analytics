# Diccionario de datos

## Cloud Provider Analytics — Evaluación final

Este documento resume las fuentes principales, los campos técnicos y los productos Gold/Serving implementados.

---

## 1. Fuentes

### 1.1 `customers_orgs.csv`

Grano:

**una fila por organización**

Campos de origen:

| Campo | Descripción |
|---|---|
| `org_id` | identificador de organización |
| `org_name` | nombre de organización |
| `industry` | industria |
| `hq_region` | región principal |
| `plan_tier` | plan contratado |
| `is_enterprise` | indicador enterprise |
| `signup_date` | fecha de alta |
| `sales_rep` | representante comercial |
| `lifecycle_stage` | etapa de ciclo de vida |
| `marketing_source` | fuente de adquisición |
| `nps_score` | NPS asociado cuando existe |

---

### 1.2 `users.csv`

Grano:

**una fila por usuario**

| Campo | Descripción |
|---|---|
| `user_id` | identificador de usuario |
| `org_id` | organización |
| `email` | email |
| `role` | rol |
| `active` | estado activo |
| `created_at` | fecha/hora de creación |
| `last_login` | último login cuando existe |

---

### 1.3 `resources.csv`

Grano:

**una fila por recurso cloud**

| Campo | Descripción |
|---|---|
| `resource_id` | identificador del recurso |
| `org_id` | organización |
| `service` | servicio cloud |
| `region` | región |
| `created_at` | fecha/hora de creación |
| `state` | estado |
| `tags_json` | etiquetas en JSON cuando existen |

---

### 1.4 `support_tickets.csv`

Grano:

**una fila por ticket**

| Campo | Descripción |
|---|---|
| `ticket_id` | identificador del ticket |
| `org_id` | organización |
| `category` | categoría |
| `severity` | severidad |
| `created_at` | fecha/hora de creación |
| `resolved_at` | fecha/hora de resolución cuando existe |
| `csat` | satisfacción cuando existe |
| `sla_breached` | indicador de incumplimiento SLA |

---

### 1.5 `marketing_touches.csv`

Grano:

**una fila por interacción de marketing**

| Campo | Descripción |
|---|---|
| `touch_id` | identificador de interacción |
| `org_id` | organización |
| `campaign` | campaña |
| `channel` | canal |
| `timestamp` | fecha/hora |
| `clicked` | indicador de click |
| `converted` | indicador de conversión |

---

### 1.6 `nps_surveys.csv`

Grano:

**una fila por encuesta**

| Campo | Descripción |
|---|---|
| `org_id` | organización |
| `survey_date` | fecha de encuesta |
| `nps_score` | puntuación NPS |
| `comment` | comentario cuando existe |

---

### 1.7 `billing_monthly.csv`

Grano:

**una fila por factura mensual**

| Campo | Descripción |
|---|---|
| `invoice_id` | identificador de factura |
| `org_id` | organización |
| `month` | mes de facturación |
| `subtotal` | subtotal en moneda de origen |
| `credits` | créditos aplicados |
| `taxes` | impuestos |
| `currency` | moneda |
| `exchange_rate_to_usd` | factor de conversión a USD |

---

### 1.8 `usage_events_stream/*.jsonl`

Grano:

**una fila por evento**

| Campo | Tipo lógico | Descripción |
|---|---|---|
| `event_id` | string | identificador único |
| `org_id` | string | organización |
| `resource_id` | string | recurso |
| `service` | string | servicio |
| `region` | string | región |
| `timestamp` | timestamp/string | fecha/hora del evento |
| `metric` | string | métrica |
| `value` | string | valor original |
| `unit` | string | unidad |
| `cost_usd_increment` | double | incremento de costo USD |
| `genai_tokens` | long | tokens GenAI cuando existen |
| `carbon_kg` | double | huella de carbono cuando existe |
| `schema_version` | long | versión del esquema |

---

## 2. Campos técnicos

| Campo | Uso |
|---|---|
| `source_file` | archivo de origen |
| `ingest_ts` | timestamp de ingesta |
| `event_time` | timestamp normalizado del evento |
| `event_date` | fecha derivada |
| `usage_month` | partición mensual |
| `quality_reason` | motivo de envío a quarantine |
| `credits_was_null` | trazabilidad de crédito original nulo |

---

# 3. Productos Gold y Serving

## 3.1 `org_daily_usage_by_service`

Dominio:

**FinOps / Usage**

Grano:

**una fila por `org_id + service + usage_date`**

Filas finales:

**11.050**

| Campo | Tipo CQL | Descripción |
|---|---|---|
| `org_id` | text | organización |
| `service` | text | servicio |
| `usage_date` | date | fecha |
| `daily_cost_usd` | double | costo diario USD |
| `requests` | bigint | requests agregados |
| `genai_tokens` | bigint | tokens GenAI agregados |
| `carbon_kg` | double | carbono agregado |
| `event_count` | int | cantidad de eventos |
| `negative_cost_events` | int | eventos con costo negativo marcado |
| `cost_spike_events` | int | eventos superiores al umbral P99 |

Primary key:

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

Consulta principal:

costos y requests diarios por organización y servicio en un rango.

---

## 3.2 `revenue_by_org_month`

Dominio:

**FinOps / Billing**

Grano:

**una fila por `org_id + month`**

Filas finales:

**240**

| Campo | Tipo CQL | Descripción |
|---|---|---|
| `org_id` | text | organización |
| `month` | date | mes |
| `subtotal_usd` | double | subtotal normalizado a USD |
| `credits_usd` | double | créditos normalizados a USD |
| `taxes_usd` | double | impuestos normalizados a USD |
| `revenue_usd` | double | revenue final normalizado |
| `invoice_count` | int | facturas agregadas |

Primary key:

```sql
PRIMARY KEY (org_id, month)
```

Fórmula de referencia:

```text
revenue_usd =
(subtotal - credits + taxes)
* exchange_rate_to_usd
```

---

## 3.3 `cost_anomaly_mart`

Dominio:

**FinOps / Analítica**

Grano:

**una fila por `org_id + service + usage_date`**

Filas finales:

**11.050**

| Campo | Tipo CQL | Descripción |
|---|---|---|
| `org_id` | text | organización |
| `service` | text | servicio |
| `usage_date` | date | fecha |
| `daily_cost_usd` | double | costo diario |
| `max_event_cost_usd` | double | máximo costo individual |
| `service_cost_p99` | double | percentil 99 del servicio |
| `spike_event_count` | int | eventos sobre P99 |
| `negative_cost_event_count` | int | eventos con costo negativo |
| `event_count` | bigint | cantidad de eventos |
| `anomaly_flag` | boolean | indicador de anomalía |

Primary key:

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

`anomaly_flag` es verdadero cuando existe evidencia de spike y/o costo negativo según la lógica implementada.

---

## 3.4 `tickets_by_org_date`

Dominio:

**Soporte**

Grano:

**una fila por `org_id + severity + ticket_date`**

Filas finales:

**984**

| Campo | Tipo CQL | Descripción |
|---|---|---|
| `org_id` | text | organización |
| `severity` | text | severidad |
| `ticket_date` | date | fecha |
| `ticket_count` | bigint | tickets |
| `sla_breach_count` | bigint | incumplimientos SLA |
| `sla_breach_rate` | double | tasa de incumplimiento |
| `avg_csat` | double | CSAT promedio |
| `open_ticket_count` | bigint | tickets abiertos |

Primary key:

```sql
PRIMARY KEY ((org_id, severity), ticket_date)
```

---

## 3.5 `genai_tokens_by_org_date`

Dominio:

**Producto / GenAI**

Grano:

**una fila por `org_id + usage_date`**

Filas finales:

**1.131**

| Campo | Tipo CQL | Descripción |
|---|---|---|
| `org_id` | text | organización |
| `usage_date` | date | fecha |
| `genai_tokens` | bigint | tokens GenAI |
| `estimated_cost_usd` | double | costo estimado según costos disponibles en eventos |
| `carbon_kg` | double | carbono agregado |
| `event_count` | bigint | cantidad de eventos |

Primary key:

```sql
PRIMARY KEY (org_id, usage_date)
```

---

## 3.6 `top_services_cost_14d_by_org`

Dominio:

**FinOps / Serving**

Grano:

**una fila por `org_id + window_end_date + rank`**

Filas finales:

**262**

| Campo | Tipo CQL | Descripción |
|---|---|---|
| `org_id` | text | organización |
| `window_end_date` | date | fin de ventana |
| `rank` | int | posición |
| `service` | text | servicio |
| `total_cost_usd` | double | costo acumulado en la ventana |
| `window_start_date` | date | inicio de ventana |

Primary key:

```sql
PRIMARY KEY ((org_id, window_end_date), rank)
```

El ranking se calcula previamente en Spark.

---

# 4. Reglas de calidad resumidas

| Dominio | Regla | Tratamiento |
|---|---|---|
| Usage | `event_id` obligatorio | quarantine |
| Usage | `unit` requerida si existe `value` | quarantine |
| Usage | cast numérico inválido | quarantine |
| Usage | costo < -0.01 | conservar + flag |
| Support | claves/campos obligatorios inválidos | quarantine |
| Support | `resolved_at` nulo contextual | conservar |
| Support | `csat` nulo contextual | conservar |
| Billing | claves/importes/FX inválidos | quarantine |
| Billing | `credits` nulo | completar 0 + trazabilidad |

---

# 5. Relación con consultas finales

| Consulta | Producto |
|---|---|
| Q1 — costo + requests por rango | `org_daily_usage_by_service` |
| Q2 — Top-N 14 días | `top_services_cost_14d_by_org` |
| Q3 — tickets críticos + SLA | `tickets_by_org_date` |
| Q4 — revenue mensual | `revenue_by_org_month` |
| Q5 — tokens GenAI + costo | `genai_tokens_by_org_date` |

`cost_anomaly_mart` funciona como producto analítico adicional.

# Documentación técnica final

## Cloud Provider Analytics

**Materia:** Minería de Datos II — ISTEA  
**Integrante:** Nicolás Granata  
**Versión:** Final v3  
**Fecha de corte:** 09/12/2026

---

## 1. Objetivo

Cloud Provider Analytics implementa un pipeline reproducible para un proveedor de servicios cloud.

La solución integra fuentes batch y eventos de utilización, organiza los datos en un Data Lake y publica productos analíticos para:

- FinOps;
- Soporte;
- Producto / Usage.

Flujo implementado:

**Fuentes → Landing → Bronze → Silver → Gold → AstraDB → Consultas**

La implementación utiliza PySpark 4.0.4 y DataStax AstraDB/Cassandra.

---

## 2. Arquitectura final

El patrón utilizado es **Lambda**:

- fuentes periódicas y maestras: procesamiento batch;
- `usage_events_stream/*.jsonl`: Structured Streaming.

Diagrama:

`docs/arquitectura_final.png`

### Componentes

| Componente | Responsabilidad |
|---|---|
| Landing | conservar archivos originales |
| PySpark Batch | ingerir y tipificar fuentes batch |
| Structured Streaming | procesar eventos JSONL incrementalmente |
| Bronze | mantener grano de origen con metadata técnica |
| Quality / Quarantine | separar registros que no cumplen reglas |
| Silver | normalizar, conformar y enriquecer |
| Gold | publicar productos analíticos |
| AstraDB | servir consultas query-first |
| Evidencias | validar conteos, pruebas y resultados |

---

## 3. Fuentes

El dataset contiene:

- 7 archivos CSV;
- 120 archivos JSONL de eventos.

Fuentes:

- `customers_orgs.csv`
- `users.csv`
- `resources.csv`
- `support_tickets.csv`
- `marketing_touches.csv`
- `nps_surveys.csv`
- `billing_monthly.csv`
- `usage_events_stream/*.jsonl`

En el MVP final se procesan directamente para los productos principales:

- customers;
- users;
- billing;
- support;
- usage events.

Las demás fuentes permanecen inventariadas y disponibles en Landing.

---

## 4. Data Lake

### 4.1 Landing

Responsabilidad:

- conservar las fuentes originales;
- no modificar el contenido;
- permitir reprocesamiento.

### 4.2 Bronze

Responsabilidad:

- mantener el grano de origen;
- aplicar esquema explícito;
- tipificar;
- agregar `source_file`;
- agregar `ingest_ts`;
- deduplicar cuando corresponde;
- particionar cuando aporta valor.

Conteos finales:

| Dataset | Filas |
|---|---:|
| Customers | 80 |
| Users | 800 |
| Billing | 240 |
| Support | 1.000 |
| Usage | 43.200 |

### 4.3 Silver

Responsabilidad:

- normalizar;
- validar tipos;
- enriquecer con dimensiones;
- tratar nulos según contexto;
- producir features analíticas;
- separar registros inválidos.

Conteos:

| Dataset | Filas |
|---|---:|
| Customers | 80 |
| Usage | 41.162 |
| Support | 1.000 |
| Billing | 240 |

### 4.4 Gold

Productos:

| Producto | Grano | Filas |
|---|---|---:|
| `org_daily_usage_by_service` | organización + fecha + servicio | 11.050 |
| `revenue_by_org_month` | organización + mes | 240 |
| `cost_anomaly_mart` | organización + fecha + servicio | 11.050 |
| `tickets_by_org_date` | organización + fecha + severidad | 984 |
| `genai_tokens_by_org_date` | organización + fecha | 1.131 |
| `top_services_cost_14d_by_org` | organización + fin de ventana + ranking | 262 |

---

## 5. Structured Streaming

La ingesta de `usage_events_stream` utiliza:

- esquema explícito;
- `event_time`;
- watermark;
- deduplicación por `event_id`;
- checkpoint;
- `availableNow=True`;
- salida Parquet.

### Watermark

Se evaluaron tolerancias de:

- 120 minutos;
- 1 día;
- 7 días;
- 30 días;
- 60 días.

Se seleccionó:

**86.400 minutos / 60 días**

Resultado:

- 43.200 eventos procesados;
- 43.200 `event_id` distintos;
- 0 descartes por watermark.

La decisión es válida para el dataset académico. No se considera una configuración productiva definitiva porque no existe un timestamp real de llegada.

---

## 6. Calidad y quarantine

### 6.1 Usage

Controles principales:

- `event_id` obligatorio;
- `unit` obligatorio cuando existe `value`;
- conversión numérica controlada;
- flag para `cost_usd_increment < -0.01`.

Resultado:

**2.038 registros en quarantine**

### 6.2 Support

Se validan:

- `ticket_id`;
- `org_id`;
- `created_at`;
- `severity`;
- conversión de `sla_breached`;
- conversión de `csat`.

Resultado:

**0 registros en quarantine**

Los nulos en `resolved_at` y `csat` se consideran válidos cuando corresponden al contexto.

### 6.3 Billing

Se validan:

- `invoice_id`;
- `org_id`;
- `month`;
- subtotal;
- impuestos;
- currency;
- `exchange_rate_to_usd`.

Resultado:

**0 registros en quarantine**

Los créditos nulos se completan con cero y se conserva trazabilidad de la imputación.

---

## 7. Analítica

Se utiliza una capacidad analítica explicable para detectar costos extremos.

### Método

**Percentil 99 por servicio**

Razón:

- los servicios poseen distintas escalas de costo;
- el umbral por servicio evita comparar distribuciones heterogéneas;
- es reproducible y fácil de auditar.

También se conservan flags independientes para costos negativos.

El resultado se materializa en:

`cost_anomaly_mart`

La solución no presenta este método como un modelo predictivo.

---

## 8. Revenue

La fuente `billing_monthly` se normaliza a USD utilizando el tipo de cambio provisto.

Fórmulas:

```text
credits_filled = 0 cuando credits es nulo

revenue_local =
    subtotal
    - credits_filled
    + taxes

revenue_usd =
    revenue_local
    * exchange_rate_to_usd
```

Producto:

`revenue_by_org_month`

---

## 9. Serving query-first

Keyspace:

`cloud_provider_analytics`

El modelo Cassandra se diseña según los patrones de consulta.

### Q1 — Costo y requests por organización, servicio y rango

Tabla:

`org_daily_usage_by_service`

Primary key:

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

### Q2 — Top-N servicios últimos 14 días

Tabla:

`top_services_cost_14d_by_org`

Primary key:

```sql
PRIMARY KEY ((org_id, window_end_date), rank)
```

El ranking se precalcula en Spark para evitar agregaciones globales en Cassandra.

### Q3 — Tickets críticos y SLA breach

Tabla:

`tickets_by_org_date`

Primary key:

```sql
PRIMARY KEY ((org_id, severity), ticket_date)
```

### Q4 — Revenue mensual

Tabla:

`revenue_by_org_month`

Primary key:

```sql
PRIMARY KEY (org_id, month)
```

### Q5 — GenAI diario

Tabla:

`genai_tokens_by_org_date`

Primary key:

```sql
PRIMARY KEY (org_id, usage_date)
```

### Producto adicional de anomalías

Tabla:

`cost_anomaly_mart`

Primary key:

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

No se utiliza `ALLOW FILTERING`.

---

## 10. Resultados de las cinco consultas

| Consulta | Filas |
|---|---:|
| Q1 — costos + requests por rango | 60 |
| Q2 — Top-5 servicios por costo | 5 |
| Q3 — tickets críticos + SLA breach | 2 |
| Q4 — revenue mensual USD | 3 |
| Q5 — GenAI diario | 58 |

El CQL reproducible está en:

`cql/03_evaluacion_final.cql`

Los outputs permanecen guardados en:

`notebooks/03_evaluacion_final_mvp.ipynb`

---

## 11. Linaje

### Usage / FinOps

```text
usage_events_stream/*.jsonl
→ Landing
→ Bronze usage_events
→ Quality / Quarantine
→ Silver usage
→ org_daily_usage_by_service
→ top_services_cost_14d_by_org
→ AstraDB
→ Q1 / Q2
```

### Anomalías

```text
usage_events_stream/*.jsonl
→ Bronze
→ Silver
→ P99 por servicio + flags
→ cost_anomaly_mart
→ AstraDB
```

### Billing / Revenue

```text
billing_monthly.csv
→ Landing
→ Bronze billing
→ Quality
→ Silver billing
→ revenue_by_org_month
→ AstraDB
→ Q4
```

### Support

```text
support_tickets.csv
→ Landing
→ Bronze support
→ Quality
→ Silver support
→ tickets_by_org_date
→ AstraDB
→ Q3
```

### GenAI

```text
usage_events_stream/*.jsonl
→ Bronze
→ Silver
→ filtro/agrupación GenAI
→ genai_tokens_by_org_date
→ AstraDB
→ Q5
```

---

## 12. Idempotencia

La solución evita duplicación mediante:

- claves naturales;
- deduplicación por `event_id`;
- checkpoints;
- escritura overwrite donde corresponde;
- upserts Cassandra.

Pruebas finales:

| Control | Resultado |
|---|---|
| Batch customers | OK |
| Batch support | OK |
| Streaming con mismo checkpoint | OK |
| Deduplicación controlada | OK |
| Upsert tabla base AstraDB | OK |
| Upsert Top-N AstraDB | OK |

---

## 13. Observabilidad y pruebas

La observabilidad del MVP se basa en evidencia reproducible:

- conteos por capa;
- progreso de Structured Streaming;
- razones de quarantine;
- validación de claves duplicadas;
- resultados de consultas;
- pruebas de idempotencia;
- `final_summary.json`.

Todas las pruebas registradas en el resumen final quedaron en `true`.

---

## 14. Seguridad

No se versionan:

- Application Tokens;
- contraseñas;
- Secure Connect Bundles;
- `.env` reales;
- dataset completo.

El Application Token se ingresa con entrada oculta durante la ejecución.

El Secure Connect Bundle permanece en el almacenamiento temporal de Colab.

---

## 15. Reproducibilidad

Artefacto principal:

`notebooks/03_evaluacion_final_mvp.ipynb`

Para reproducir:

1. abrir el notebook en Google Colab;
2. cargar el ZIP original del dataset;
3. ejecutar las celdas en orden;
4. disponer de una base AstraDB activa;
5. cargar el Secure Connect Bundle;
6. ingresar el Application Token;
7. ejecutar creación y carga de tablas;
8. ejecutar las cinco consultas;
9. verificar que `Pruebas fallidas` quede vacío;
10. comparar resultados con `evidence/final_summary.json`.

---

## 16. Limpieza y reinicio

El directorio temporal del proyecto es:

`/content/cloud_provider_final`

Para una corrida completamente limpia puede eliminarse y volver a ejecutar el notebook.

Para demostrar idempotencia de Structured Streaming se reutiliza el checkpoint entre la primera corrida y la re-ejecución.

El notebook contiene una función de limpieza que no se ejecuta automáticamente.

---

## 17. Limitaciones

- Google Colab utiliza almacenamiento temporal.
- El watermark académico no representa lateness productiva real.
- La frecuencia de orquestación batch no está definida para producción.
- La política definitiva de retención requiere requisitos de negocio y cumplimiento.
- P99 es analítica descriptiva, no Machine Learning predictivo.
- `estimated_cost_usd` de GenAI utiliza el costo disponible en los eventos; no reconstruye un tarifario externo.
- Cassandra responde consultas predefinidas y no está orientada a exploración ad hoc.
- A mayor escala deben revisarse particionamiento, compactación y archivos pequeños.
- No se incorporan Kafka, Airflow u otras plataformas porque no son necesarias para el alcance académico.

---

## 18. Artefactos relacionados

- `README.md`
- `DECISIONS.md`
- `docs/arquitectura_final.png`
- `docs/diccionario_datos.md`
- `notebooks/03_evaluacion_final_mvp.ipynb`
- `cql/03_evaluacion_final.cql`
- `evidence/final_summary.json`

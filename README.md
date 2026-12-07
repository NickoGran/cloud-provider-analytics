# Cloud Provider Analytics

Proyecto Integrador de **Minería de Datos II — ISTEA**.

**Integrante:** Nicolás Granata

## Objetivo

Cloud Provider Analytics implementa un pipeline de datos para un proveedor de servicios cloud.

La solución integra fuentes batch y eventos de utilización, organiza la información mediante un Data Lake y publica productos analíticos orientados a:

- FinOps;
- Soporte;
- Producto / Usage.

El flujo final implementado es:

**Fuentes → Landing → Bronze → Silver → Gold → AstraDB → Consultas**

Apache Spark / PySpark se utiliza como motor principal de procesamiento y DataStax AstraDB como capa de serving.

---

## Evolución del proyecto

El proyecto se desarrolló de forma acumulativa.

### Evaluación 1 — Diseño y fundación

Se definieron:

- interpretación del caso;
- análisis de las 5V;
- inventario y perfil inicial de fuentes;
- arquitectura Landing / Bronze / Silver / Gold;
- patrón Lambda;
- flujos batch y streaming;
- lógica MapReduce de referencia;
- supuestos, riesgos y mitigaciones.

Notebook:

`notebooks/01_evaluacion_1_fundacion.ipynb`

### Evaluación 2 — MVP técnico mínimo

Se implementaron:

- batch hacia Bronze;
- Structured Streaming;
- esquema explícito;
- watermark;
- deduplicación;
- checkpoints;
- calidad y quarantine;
- Silver;
- features;
- primer mart Gold;
- analítica de anomalías;
- serving inicial en AstraDB;
- consultas CQL;
- idempotencia.

Notebook:

`notebooks/02_evaluacion_2_mvp.ipynb`

### Evaluación final — MVP integrado

La instancia final amplía E2 y completa:

- Support Bronze/Silver;
- Billing Silver;
- `revenue_by_org_month`;
- `tickets_by_org_date`;
- `cost_anomaly_mart`;
- `genai_tokens_by_org_date`;
- producto query-first Top-N de costo a 14 días;
- tablas AstraDB para los cinco patrones de consulta;
- cinco consultas obligatorias;
- nuevas pruebas de idempotencia;
- configuración y mecanismos de limpieza;
- linaje, diccionario de productos y evidencia consolidada.

Notebook ejecutado:

`notebooks/03_evaluacion_final_mvp.ipynb`

---

## Tecnologías

- Google Colab
- Python
- Apache Spark / PySpark 4.0.4
- Spark DataFrames
- Spark Structured Streaming
- CSV
- JSON Lines / JSONL
- Parquet
- Cassandra / DataStax AstraDB
- CQL
- Git / GitHub

---

## Arquitectura final

La solución mantiene un patrón **Lambda**.

```text
FUENTES
├── CSV batch
│   ├── customers_orgs
│   ├── users
│   ├── billing_monthly
│   └── support_tickets
│
└── usage_events_stream/*.jsonl
          │
          ▼
       LANDING
          │
    ┌─────┴─────────────┐
    │                   │
    ▼                   ▼
PySpark batch     Structured Streaming
    │             esquema explícito
    │             watermark
    │             dedupe
    │             checkpoint
    └───────┬───────────┘
            ▼
          BRONZE
         Parquet
            │
            ▼
          SILVER
 calidad + normalización
 enrichment + features
            │
            ▼
           GOLD
 ├── org_daily_usage_by_service
 ├── revenue_by_org_month
 ├── cost_anomaly_mart
 ├── tickets_by_org_date
 ├── genai_tokens_by_org_date
 └── top_services_cost_14d_by_org
            │
            ▼
        ASTRA DB
       query-first
            │
            ▼
    5 consultas CQL
```

Capacidades transversales:

- metadata técnica;
- calidad;
- quarantine;
- linaje;
- idempotencia;
- checkpoints;
- pruebas;
- seguridad de credenciales;
- observabilidad básica.

El diagrama gráfico final se conserva en:

`docs/arquitectura_final.png`

---

## Data Lake

### Landing

Archivos originales provistos por la cátedra.

Se considera inmutable.

### Bronze

Mantiene el grano de las fuentes y agrega:

- esquema explícito;
- tipificación;
- `source_file`;
- `ingest_ts`;
- deduplicación cuando corresponde;
- particionamiento.

### Silver

Contiene datos preparados para consumo analítico:

- normalización;
- casting controlado;
- reglas de calidad;
- enriquecimiento;
- features;
- compatibilidad de esquema.

### Gold

Contiene productos de negocio orientados a consultas.

Productos finales:

| Producto | Grano |
|---|---|
| `org_daily_usage_by_service` | `org_id + usage_date + service` |
| `revenue_by_org_month` | `org_id + month` |
| `cost_anomaly_mart` | `org_id + usage_date + service` |
| `tickets_by_org_date` | `org_id + ticket_date + severity` |
| `genai_tokens_by_org_date` | `org_id + usage_date` |
| `top_services_cost_14d_by_org` | `org_id + window_end_date + rank` |

### Quarantine

Los registros que no superan las reglas de promoción se separan de Silver y conservan `quality_reason`.

---

## Fuentes

El dataset contiene siete CSV y una fuente JSONL fragmentada:

- `customers_orgs.csv`
- `users.csv`
- `resources.csv`
- `support_tickets.csv`
- `marketing_touches.csv`
- `nps_surveys.csv`
- `billing_monthly.csv`
- `usage_events_stream/*.jsonl`

Ejecución final:

- 7 CSV;
- 120 JSONL;
- 43.200 eventos de uso.

El dataset completo no se versiona en GitHub.

---

## Resultados finales

| Evidencia | Resultado |
|---|---:|
| Customers Bronze | 80 |
| Users Bronze | 800 |
| Billing Bronze | 240 |
| Support Bronze | 1.000 |
| Usage Bronze | 43.200 |
| Usage quarantine | 2.038 |
| Support quarantine | 0 |
| Billing quarantine | 0 |
| Usage Silver | 41.162 |
| Support Silver | 1.000 |
| Billing Silver | 240 |
| `org_daily_usage_by_service` | 11.050 |
| `revenue_by_org_month` | 240 |
| `cost_anomaly_mart` | 11.050 |
| `tickets_by_org_date` | 984 |
| `genai_tokens_by_org_date` | 1.131 |
| `top_services_cost_14d_by_org` | 262 |

Resumen versionado:

`evidence/final_summary.json`

---

## Watermark

Se evaluaron tolerancias de:

- 120 minutos;
- 1 día;
- 7 días;
- 30 días;
- 60 días.

El dataset académico no posee un timestamp productivo real de llegada y los archivos JSONL no representan orden cronológico estricto.

Se seleccionó:

**86.400 minutos / 60 días**

Resultado:

- 43.200 eventos procesados;
- 43.200 `event_id` distintos;
- 0 descartes por watermark.

Este valor es válido para el MVP académico y no se propone como valor productivo definitivo.

---

## Calidad

Entre los controles implementados se encuentran:

### Usage

- `event_id` obligatorio;
- `unit` obligatorio cuando existe `value`;
- validación de conversión numérica;
- flag cuando `cost_usd_increment < -0.01`.

Resultado:

**2.038 registros en quarantine**

### Support

Se validan:

- `ticket_id`;
- `org_id`;
- `created_at`;
- `severity`;
- conversión de `sla_breached`;
- conversión de `csat`.

Resultado:

**0 registros en quarantine**

Los nulos en `resolved_at` y `csat` se conservan cuando son contextualmente válidos.

### Billing

Se validan:

- `invoice_id`;
- `org_id`;
- `month`;
- subtotal;
- impuestos;
- moneda;
- exchange rate.

Resultado:

**0 registros en quarantine**

Los créditos nulos se interpretan como ausencia de crédito y se completan con cero, conservando trazabilidad de esa decisión.

---

## Analítica

Se implementa detección de spikes de costo mediante **percentil 99 por servicio**.

El enfoque:

- respeta diferentes escalas entre servicios;
- es reproducible;
- es explicable;
- permite materializar `cost_anomaly_mart`.

No se presenta como modelo predictivo sino como capacidad analítica de detección de valores extremos.

---

## Revenue

La normalización financiera utiliza los campos provistos por `billing_monthly`.

Fórmula:

```text
revenue_local = subtotal - credits + taxes
revenue_usd = revenue_local * exchange_rate_to_usd
```

El resultado se publica en:

`revenue_by_org_month`

---

## Serving query-first en AstraDB

Keyspace:

`cloud_provider_analytics`

Tablas principales:

| Consulta | Tabla |
|---|---|
| Costos y requests por rango | `org_daily_usage_by_service` |
| Top-N servicios últimos 14 días | `top_services_cost_14d_by_org` |
| Tickets críticos y SLA | `tickets_by_org_date` |
| Revenue mensual USD | `revenue_by_org_month` |
| Tokens GenAI y costo | `genai_tokens_by_org_date` |

Producto analítico adicional:

`cost_anomaly_mart`

Script:

`cql/03_evaluacion_final.cql`

No se utiliza `ALLOW FILTERING`.

---

## Cinco consultas obligatorias

La ejecución final produjo:

| Consulta | Filas |
|---|---:|
| Costos y requests por organización/servicio/rango | 60 |
| Top-5 servicios por costo acumulado en 14 días | 5 |
| Tickets críticos y SLA breach en 30 días | 2 |
| Revenue mensual normalizado a USD | 3 |
| Tokens GenAI y costo estimado por día | 58 |

El CQL y los resultados reproducibles permanecen dentro del notebook final.

---

## Idempotencia y pruebas

Resultados finales:

| Prueba | Resultado |
|---|---|
| Batch customers | Correcta |
| Batch support | Correcta |
| Streaming con checkpoint | Correcta |
| Deduplicación controlada | Correcta |
| Upsert base AstraDB | Correcto |
| Upsert Top-N AstraDB | Correcto |
| Claves Gold duplicadas | 0 |
| Cinco consultas con resultados | Sí |

Todas las pruebas registradas en `final_summary.json` finalizaron en `true`.

---

## Estructura del repositorio

```text
cloud-provider-analytics/
│
├── README.md
├── DECISIONS.md
├── .gitignore
│
├── config/
│   └── final_config.example.json
│
├── tests/
│   └── README.md
│
├── notebooks/
│   ├── 01_evaluacion_1_fundacion.ipynb
│   ├── 02_evaluacion_2_mvp.ipynb
│   └── 03_evaluacion_final_mvp.ipynb
│
├── cql/
│   ├── 02_evaluacion_2.cql
│   └── 03_evaluacion_final.cql
│
├── docs/
│   ├── README.md
│   ├── evaluacion_1.pdf
│   ├── arquitectura_v1.png
│   ├── arquitectura_v2.png
│   ├── arquitectura_v2.html
│   ├── arquitectura_final.png
│   ├── documentacion_tecnica_final.md
│   └── diccionario_datos.md
│
├── data/
│   └── README.md
│
└── evidence/
    ├── README.md
    ├── e2_summary.json
    └── final_summary.json
```

Las capas Parquet completas no se versionan porque son regenerables y producen miles de archivos físicos.

---

# Quickstart — Evaluación final

## Requisitos

Se necesita:

- cuenta de Google para Colab;
- `cloud_provider_challenge_dataset_v1.zip` provisto por la cátedra;
- base DataStax AstraDB;
- keyspace `cloud_provider_analytics`;
- Application Token;
- Secure Connect Bundle de la base.

Las credenciales no deben almacenarse en GitHub.

---

## Ejecución completa

1. Abrir `notebooks/03_evaluacion_final_mvp.ipynb` en Google Colab.
2. Ejecutar las celdas en orden.
3. Cargar `cloud_provider_challenge_dataset_v1.zip` cuando Colab lo solicite.
4. Verificar detección de 7 CSV y 120 JSONL.
5. Ejecutar batch hacia Bronze.
6. Ejecutar Structured Streaming con `availableNow`.
7. Revisar watermark, deduplicación y checkpoint.
8. Ejecutar calidad y generar quarantine.
9. Generar Silver.
10. Generar los productos Gold.
11. Verificar que la base AstraDB esté activa.
12. Crear o disponer del keyspace `cloud_provider_analytics`.
13. Cargar el Secure Connect Bundle cuando Colab lo solicite.
14. Ingresar el Application Token mediante la entrada oculta.
15. Ejecutar la creación/carga de tablas query-first.
16. Ejecutar las cinco consultas.
17. Ejecutar las pruebas finales de idempotencia.
18. Verificar que `Pruebas fallidas` sea una lista vacía.
19. Generar `final_summary.json`.
20. Generar `03_evaluacion_final.cql`.

---

## Ejecución limpia

El almacenamiento de Colab es temporal.

Para reiniciar completamente la ejecución puede eliminarse:

`/content/cloud_provider_final`

y volver a cargar el dataset.

Para probar idempotencia de streaming no debe eliminarse el checkpoint entre la primera ejecución y su re-ejecución.

El notebook incluye además una función de limpieza de salidas finales que no se ejecuta automáticamente.

---

## Troubleshooting

### AstraDB hibernada

En cuentas gratuitas AstraDB puede hibernar por inactividad.

Si la conexión devuelve un error de metadata o `401 Unauthorized` y la consola indica que la base está hibernada:

1. ingresar al portal de AstraDB;
2. seleccionar `cloud-provider-analytics`;
3. ejecutar **Resume**;
4. esperar a que la base vuelva a estar activa;
5. reintentar la celda de conexión.

### Secure Connect Bundle

El bundle debe pertenecer a la misma base y región utilizada por el notebook.

No debe descomprimirse.

### Token

El Application Token se ingresa únicamente durante la ejecución y no debe copiarse al repositorio.

---

## Seguridad

El repositorio no contiene:

- Application Tokens;
- contraseñas;
- `.env` reales;
- Secure Connect Bundles;
- credenciales AstraDB;
- dataset completo de la cátedra.

El token se solicita mediante entrada oculta y el SCB permanece sólo en la sesión temporal de Colab.

---

## Limitaciones

La solución corresponde a un MVP académico.

Limitaciones conocidas:

- el watermark depende de la evidencia del dataset y no de lateness productiva;
- Google Colab utiliza almacenamiento temporal;
- la frecuencia productiva de orquestación batch no está definida;
- la retención productiva requiere requisitos de negocio y cumplimiento;
- el método P99 es analítico y explicable, no predictivo;
- Cassandra se modela para las consultas requeridas y no para consultas ad hoc;
- a mayor volumen debería revisarse compactación, cantidad de archivos y particionamiento.

---

## Estado final

**Evaluación 1:** completada.  
**Evaluación 2:** completada.  
**Evaluación final:** MVP técnico integrado y ejecutado.

El pipeline final conecta:

**Landing → Bronze → Silver → Gold → AstraDB → Consultas**

La evidencia principal se encuentra en:

- `notebooks/03_evaluacion_final_mvp.ipynb`
- `cql/03_evaluacion_final.cql`
- `evidence/final_summary.json`

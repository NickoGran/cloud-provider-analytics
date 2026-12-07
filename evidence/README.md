# Evidencias

Esta carpeta conserva evidencias resumidas del Proyecto Integrador **Cloud Provider Analytics**.

Los notebooks ejecutados contienen las salidas completas. Esta carpeta mantiene artefactos compactos para verificar rápidamente los resultados.

---

## Evaluación 1

Notebook:

`notebooks/01_evaluacion_1_fundacion.ipynb`

Evidencias principales:

- inventario de fuentes;
- conteos;
- esquemas;
- nulos;
- duplicados;
- integridad;
- cobertura temporal;
- análisis 5V;
- lógica batch de referencia.

---

## Evaluación 2

Notebook:

`notebooks/02_evaluacion_2_mvp.ipynb`

Resumen:

`e2_summary.json`

Incluye evidencia de:

- batch;
- Structured Streaming;
- watermark;
- deduplicación;
- checkpoints;
- calidad;
- quarantine;
- Silver;
- features;
- Gold;
- particionamiento;
- P99;
- AstraDB;
- CQL;
- idempotencia.

Resultados principales de E2:

| Evidencia | Resultado |
|---|---:|
| CSV | 7 |
| JSONL | 120 |
| Usage Bronze | 43.200 |
| Quarantine | 2.038 |
| Usage Silver | 41.162 |
| Gold base | 11.050 |
| Watermark | 86.400 min |

---

# Evaluación final

Notebook ejecutado:

`notebooks/03_evaluacion_final_mvp.ipynb`

Resumen:

`final_summary.json`

CQL:

`cql/03_evaluacion_final.cql`

La ejecución final completa:

**Landing → Bronze → Silver → Gold → AstraDB → Consultas**

---

## Conteos finales

### Bronze

| Dataset | Filas |
|---|---:|
| Customers | 80 |
| Users | 800 |
| Billing | 240 |
| Support | 1.000 |
| Usage | 43.200 |

### Calidad

| Evidencia | Filas |
|---|---:|
| Usage quarantine | 2.038 |
| Support quarantine | 0 |
| Billing quarantine | 0 |

### Silver

| Dataset | Filas |
|---|---:|
| Customers | 80 |
| Usage | 41.162 |
| Support | 1.000 |
| Billing | 240 |

### Gold

| Producto | Filas |
|---|---:|
| `org_daily_usage_by_service` | 11.050 |
| `revenue_by_org_month` | 240 |
| `cost_anomaly_mart` | 11.050 |
| `tickets_by_org_date` | 984 |
| `genai_tokens_by_org_date` | 1.131 |
| `top_services_cost_14d_by_org` | 262 |

---

## Cinco consultas finales

| Consulta | Resultado |
|---|---:|
| Costos + requests por rango | 60 filas |
| Top-5 servicios por costo 14 días | 5 filas |
| Tickets críticos + SLA breach | 2 filas |
| Revenue mensual USD | 3 filas |
| GenAI diario | 58 filas |

Las salidas están guardadas dentro del notebook final.

---

## Idempotencia final

Todos los controles finalizaron correctamente:

```text
batch_customers: true
batch_support: true
streaming_checkpoint: true
controlled_dedupe: true
astra_base_upsert: true
astra_topn_upsert: true
```

---

## Pruebas finales

`final_summary.json` registra como `true`:

- detección de 7 CSV;
- detección de 120 JSONL;
- 43.200 eventos Bronze;
- 1.000 tickets Bronze;
- 240 registros Billing Bronze;
- unicidad de las claves Gold;
- idempotencia batch;
- idempotencia streaming;
- deduplicación;
- upserts AstraDB;
- resultados para las cinco consultas.

No se registraron pruebas finales fallidas.

---

## Serving final

Keyspace:

`cloud_provider_analytics`

Tablas:

- `org_daily_usage_by_service`
- `top_services_cost_14d_by_org`
- `tickets_by_org_date`
- `revenue_by_org_month`
- `genai_tokens_by_org_date`
- `cost_anomaly_mart`

El modelo sigue el enfoque query-first y evita `ALLOW FILTERING`.

---

## Analítica

Se utiliza percentil 99 por servicio para identificar spikes de costo.

El resultado se materializa en:

`cost_anomaly_mart`

Los costos negativos también conservan un flag independiente.

---

## Seguridad

El repositorio no contiene:

- Application Tokens;
- Secure Connect Bundles;
- contraseñas;
- credenciales;
- dataset completo.

El Application Token se ingresa durante la ejecución mediante entrada oculta.

---

## Reproducibilidad

El notebook final puede ejecutarse desde un entorno limpio utilizando:

- dataset original de la cátedra;
- Google Colab;
- una base AstraDB;
- keyspace `cloud_provider_analytics`;
- Secure Connect Bundle;
- Application Token.

Los productos intermedios se regeneran mediante código y no requieren archivos Parquet versionados.

---

## Artefactos compactos versionados

```text
evidence/
├── README.md
├── e2_summary.json
└── final_summary.json
```

Los notebooks ejecutados actúan como evidencia detallada de logs, conteos, muestras, pruebas y consultas.

# Pruebas del proyecto

Esta carpeta documenta las pruebas automáticas y de idempotencia utilizadas en la evaluación final de **Cloud Provider Analytics**.

La implementación de las pruebas permanece dentro de:

`notebooks/03_evaluacion_final_mvp.ipynb`

El resultado consolidado se versiona en:

`evidence/final_summary.json`

No se duplica la lógica de prueba en archivos separados para evitar mantener dos implementaciones diferentes del mismo MVP académico.

---

## Matriz de pruebas finales

La corrida final validada ejecutó los siguientes controles:

| Prueba | Objetivo | Resultado |
|---|---|---|
| `dataset_csv_count_7` | verificar las 7 fuentes CSV | `true` |
| `dataset_jsonl_count_120` | verificar los 120 archivos JSONL | `true` |
| `usage_bronze_43200` | validar 43.200 eventos en Bronze | `true` |
| `support_bronze_1000` | validar 1.000 tickets en Bronze | `true` |
| `billing_bronze_240` | validar 240 filas Billing en Bronze | `true` |
| `usage_gold_unique` | verificar unicidad del mart Usage | `true` |
| `revenue_gold_unique` | verificar unicidad del mart Revenue | `true` |
| `tickets_gold_unique` | verificar unicidad del mart Support | `true` |
| `cost_anomaly_gold_unique` | verificar unicidad del mart de anomalías | `true` |
| `genai_gold_unique` | verificar unicidad del mart GenAI | `true` |
| `support_batch_idempotent` | re-ejecutar Support sin variar conteo | `true` |
| `streaming_idempotent` | re-ejecutar streaming con el mismo checkpoint | `true` |
| `controlled_stream_dedupe` | validar deduplicación controlada por `event_id` | `true` |
| `astra_base_upsert_idempotent` | repetir upserts en tabla base sin duplicar | `true` |
| `astra_topn_upsert_idempotent` | repetir upserts Top-N sin duplicar | `true` |
| `query_1_has_rows` | comprobar resultado de Q1 | `true` |
| `query_2_has_rows` | comprobar resultado de Q2 | `true` |
| `query_3_has_rows` | comprobar resultado de Q3 | `true` |
| `query_4_has_rows` | comprobar resultado de Q4 | `true` |
| `query_5_has_rows` | comprobar resultado de Q5 | `true` |

Salida final del notebook:

```text
Pruebas fallidas: []
```

---

## Tipos de prueba

### Integridad de entrada

Comprueban que la demostración se ejecute sobre el dataset esperado:

- 7 CSV;
- 120 JSONL;
- 43.200 eventos;
- 1.000 tickets;
- 240 filas Billing.

### Unicidad

Los marts Gold se validan contra su grano esperado para evitar claves duplicadas.

### Idempotencia batch

Support se vuelve a escribir/procesar y se compara el conteo antes y después.

### Idempotencia streaming

Structured Streaming se vuelve a ejecutar con:

- misma entrada;
- misma salida;
- mismo checkpoint.

Los archivos ya procesados no deben volver a incorporarse.

### Deduplicación controlada

Se utiliza un conjunto de prueba con duplicados conocidos y se verifica que el resultado coincida con la cantidad de `event_id` distintos.

### Idempotencia AstraDB

La misma partición se vuelve a cargar mediante upsert y se comprueba que el conteo lógico no aumente.

### Consultas finales

Se valida que cada una de las cinco consultas obligatorias devuelva al menos una fila.

---

## Evidencia reproducible

La evidencia detallada está guardada dentro del notebook ejecutado.

Resumen compacto:

`evidence/final_summary.json`

Resultados de las cinco consultas:

| Consulta | Filas |
|---|---:|
| Q1 — costos + requests | 60 |
| Q2 — Top-5 servicios | 5 |
| Q3 — tickets críticos + SLA | 2 |
| Q4 — revenue mensual | 3 |
| Q5 — GenAI diario | 58 |

---

## Re-ejecución

Para repetir las pruebas:

1. ejecutar `notebooks/03_evaluacion_final_mvp.ipynb` desde el comienzo;
2. cargar el dataset original;
3. completar la conexión a AstraDB;
4. llegar a la sección de pruebas finales;
5. verificar que todas las pruebas sean `True`;
6. confirmar:

```text
Pruebas fallidas: []
```

Para la prueba de idempotencia de streaming no debe eliminarse el checkpoint entre la primera ejecución y la re-ejecución correspondiente.

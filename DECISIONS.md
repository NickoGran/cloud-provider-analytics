# Registro de decisiones

Este documento registra las principales decisiones técnicas adoptadas durante el desarrollo de **Cloud Provider Analytics**.

El proyecto evolucionó de diseño conceptual en E1 a implementación mínima en E2 y MVP integrado en la evaluación final.

---

## D001 — Mantener Landing inmutable

**Estado:** Aceptada e implementada

Los archivos originales se conservan sin modificaciones.

### Motivo

Permite reproducibilidad, trazabilidad y reprocesamiento.

---

## D002 — Utilizar arquitectura Lambda

**Estado:** Aceptada e implementada

Se utilizan:

- batch para maestros y fuentes periódicas;
- Structured Streaming para `usage_events_stream/*.jsonl`.

### Motivo

Las fuentes poseen necesidades diferentes y la solución final implementa ambos caminos dentro de un mismo pipeline.

---

## D003 — Utilizar Apache Spark / PySpark

**Estado:** Aceptada e implementada

PySpark es el motor principal para:

- batch;
- DataFrames;
- joins;
- agregaciones;
- Parquet;
- Structured Streaming;
- watermarks;
- checkpoints;
- calidad.

Versión ejecutada:

**PySpark 4.0.4**

---

## D004 — Utilizar Parquet desde Bronze

**Estado:** Aceptada e implementada

Landing conserva formatos originales.

Bronze, Silver, Gold y quarantine utilizan Parquet.

---

## D005 — Utilizar Landing, Bronze, Silver y Gold

**Estado:** Aceptada e implementada

### Landing
Datos originales.

### Bronze
Estandarización técnica manteniendo el grano.

### Silver
Datos normalizados, validados y enriquecidos.

### Gold
Productos orientados al negocio y al serving.

Productos finales:

- `org_daily_usage_by_service`
- `revenue_by_org_month`
- `cost_anomaly_mart`
- `tickets_by_org_date`
- `genai_tokens_by_org_date`
- `top_services_cost_14d_by_org`

---

## D006 — Incorporar quarantine

**Estado:** Aceptada e implementada

Los registros que no cumplen reglas de promoción se conservan fuera de Silver con `quality_reason`.

Resultado final de Usage:

**2.038 registros**

Support y Billing no generaron registros inválidos bajo las reglas definidas.

---

## D007 — Evitar particionamiento excesivo

**Estado:** Aceptada e implementada

Durante E2 se compararon:

| Estrategia | Archivos |
|---|---:|
| Sin partición | 1 |
| Por mes | 2 |
| Por fecha | 60 |
| Por fecha + servicio | 360 |

### Decisión

Para el mart de usage se utiliza:

`usage_month`

Las nuevas fuentes/marts utilizan particiones temporales de baja cardinalidad cuando aportan valor.

### Motivo

Evitar fragmentación y archivos pequeños sobre un dataset académico reducido.

---

## D008 — Utilizar Cassandra / AstraDB como serving

**Estado:** Aceptada e implementada

Keyspace:

`cloud_provider_analytics`

AstraDB se utiliza como capa final de serving query-first.

---

## D009 — No almacenar el dataset completo en GitHub

**Estado:** Aceptada

El dataset de la cátedra no se versiona.

El repositorio contiene instrucciones reproducibles para cargarlo.

---

## D010 — Watermark de 60 días para el MVP académico

**Estado:** Aceptada para el MVP final

Se evaluaron:

- 120 minutos;
- 1 día;
- 7 días;
- 30 días;
- 60 días.

### Evidencia

La aproximación utilizada produjo:

- P50: 42.608 minutos;
- P95: 81.269 minutos;
- P99: 86.394 minutos;
- máximo: 86.394 minutos.

### Decisión

**86.400 minutos / 60 días**

### Resultado

- 43.200 eventos procesados;
- 43.200 `event_id` distintos;
- 0 descartes por watermark.

### Limitación

No se propone como configuración productiva porque el dataset no posee timestamp real de llegada.

---

## D011 — Mantener costos negativos y marcarlos

**Estado:** Aceptada e implementada

Se utiliza flag cuando:

`cost_usd_increment < -0.01`

### Motivo

Un valor negativo puede representar crédito, ajuste u otra operación financiera válida.

No se elimina silenciosamente.

---

## D012 — Detectar spikes mediante P99 por servicio

**Estado:** Aceptada e implementada en el MVP final

Se utiliza percentil 99 por servicio.

### Motivo

Cada servicio posee una escala de costo diferente.

### Alcance

Es un método analítico simple y explicable.

No se presenta como modelo predictivo.

---

## D013 — Modelar Cassandra con enfoque query-first

**Estado:** Aceptada e implementada

La evaluación final utiliza tablas diferentes según el patrón de acceso.

### Consulta 1

`org_daily_usage_by_service`

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

### Consulta 2

`top_services_cost_14d_by_org`

```sql
PRIMARY KEY ((org_id, window_end_date), rank)
```

### Consulta 3

`tickets_by_org_date`

```sql
PRIMARY KEY ((org_id, severity), ticket_date)
```

### Consulta 4

`revenue_by_org_month`

```sql
PRIMARY KEY (org_id, month)
```

### Consulta 5

`genai_tokens_by_org_date`

```sql
PRIMARY KEY (org_id, usage_date)
```

Producto adicional:

`cost_anomaly_mart`

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

### Motivo

Cada tabla responde directamente su consulta sin depender de `ALLOW FILTERING`.

---

## D014 — Utilizar upserts hacia AstraDB

**Estado:** Aceptada e implementada

Las escrituras utilizan la primary key de Cassandra.

### Motivo

Permite reprocesar la misma información sin crear duplicados lógicos.

### Evidencia final

Las pruebas de upsert de la tabla base y del ranking Top-N mantuvieron los mismos conteos antes y después de la re-ejecución.

---

## D015 — Mantener checkpoints separados para streaming

**Estado:** Aceptada e implementada

El checkpoint permite reconocer archivos ya confirmados.

Resultado:

**43.200 → 43.200**

al re-ejecutar con el mismo checkpoint.

---

## D016 — No almacenar credenciales de AstraDB

**Estado:** Aceptada e implementada

No se versionan:

- Application Tokens;
- contraseñas;
- Secure Connect Bundles;
- `.env` reales.

El token se ingresa mediante entrada oculta.

---

## D017 — No versionar las capas Parquet completas

**Estado:** Aceptada para el proyecto final

Bronze, Silver, Gold y quarantine son regenerables.

### Motivo

Versionar miles de archivos físicos no aporta valor proporcional y aumenta innecesariamente el repositorio.

Se versionan en su lugar:

- notebooks ejecutados;
- CQL;
- resúmenes JSON;
- decisiones;
- documentación.

---

## D018 — Política de retención académica

**Estado:** Aceptada para el MVP final

| Capa | Política |
|---|---|
| Landing | Conservar durante el proyecto |
| Bronze | Regenerable |
| Silver | Regenerable |
| Gold | Regenerable |
| Quarantine | Conservar como evidencia |
| AstraDB | Sin TTL durante el período académico |

Una política productiva requiere información externa al alcance de la consigna.

---

## D019 — Completar `credits` nulos con cero

**Estado:** Aceptada e implementada

En `billing_monthly`, los créditos nulos se interpretan como ausencia de crédito aplicado.

Se conserva un indicador de que el valor original era nulo.

### Motivo

Permite calcular revenue sin perder trazabilidad.

---

## D020 — Normalizar revenue mediante el exchange rate provisto

**Estado:** Aceptada e implementada

Fórmulas:

```text
revenue_local = subtotal - credits + taxes
revenue_usd = revenue_local * exchange_rate_to_usd
```

### Motivo

La fuente ya provee el tipo de cambio necesario para normalizar las facturas.

No se incorpora una fuente externa de FX.

---

## D021 — Precalcular Top-N de 14 días en Spark

**Estado:** Aceptada e implementada

Cassandra no se utiliza para agregaciones globales y ranking en tiempo de consulta.

Spark:

1. filtra la ventana de 14 días;
2. acumula costo por servicio;
3. rankea dentro de cada organización;
4. publica el resultado query-first.

### Motivo

Mantiene Cassandra orientada a lectura eficiente.

---

## D022 — Definir el costo GenAI a partir de los eventos disponibles

**Estado:** Aceptada e implementada

`estimated_cost_usd` representa la suma de `cost_usd_increment` de los eventos GenAI.

### Limitación

No es una reconstrucción independiente de pricing.

---

## D023 — Tratar nulos de Support según contexto

**Estado:** Aceptada e implementada

`resolved_at = null` puede representar un ticket abierto.

`csat = null` puede representar ausencia de encuesta o respuesta.

### Motivo

No todo nulo constituye automáticamente un error de calidad.

---

## D024 — Observabilidad mínima basada en evidencia reproducible

**Estado:** Aceptada e implementada

Se utilizan:

- progreso de Structured Streaming;
- conteos por capa;
- quarantine;
- controles de claves duplicadas;
- resultados de consultas;
- matriz de pruebas;
- `final_summary.json`.

### Motivo

Es suficiente para demostrar el alcance académico sin introducir una plataforma externa de monitoreo.

---

## D025 — No incorporar infraestructura adicional sin necesidad

**Estado:** Aceptada

No se incorporan:

- Kafka real;
- Airflow;
- infraestructura distribuida adicional;
- herramientas externas de observabilidad.

### Motivo

No son necesarias para satisfacer la consigna ni aportan evidencia medible con el dataset disponible.

---

# Decisiones productivas que permanecen abiertas

No bloquean el MVP académico:

- recalibración del watermark con lateness real;
- política definitiva de retención;
- frecuencia y orquestación batch;
- compactación y control de archivos pequeños a mayor escala;
- observabilidad productiva;
- políticas de acceso y cumplimiento;
- evaluación de métodos analíticos adicionales.

Estas decisiones requieren requisitos o evidencia productiva que no forman parte del proyecto académico.

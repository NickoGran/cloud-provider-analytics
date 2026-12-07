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

## 3. Responsabilidad del proyecto

El proyecto es individual.

**Responsable:** Nicolás Granata

Durante el MVP académico concentra las responsabilidades de:

- diseño de arquitectura;
- ingesta batch y streaming;
- transformación Spark;
- reglas de calidad;
- modelado Gold;
- serving Cassandra/AstraDB;
- pruebas e idempotencia;
- seguridad de credenciales;
- documentación;
- preparación de evidencias y demostración.

En un entorno productivo estas responsabilidades deberían separarse entre roles de ingeniería de datos, plataforma, analítica, seguridad y operación.

---

## 4. Fuentes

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

## 5. Data Lake

### 5.1 Landing

Responsabilidad:

- conservar las fuentes originales;
- no modificar el contenido;
- permitir reprocesamiento.

### 5.2 Bronze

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

### 5.3 Silver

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

### 5.4 Gold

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

## 6. Evolución y compatibilidad de esquema

Los eventos de Usage contienen el campo:

`schema_version`

La ejecución final observó y conserva versiones de esquema v1 y v2 dentro del mismo flujo.

El esquema de lectura se define explícitamente mediante `StructType` y utiliza campos nullable para los atributos que pueden no estar presentes en todas las versiones.

Esto permite:

- procesar v1 y v2 con un único esquema compatible;
- evitar inferencia automática;
- conservar `schema_version` para trazabilidad;
- tratar en Silver los campos opcionales y nulos sin modificar Landing.

Ejemplos de campos opcionales dentro del esquema unificado:

- `genai_tokens`;
- `carbon_kg`;
- `unit`;
- `value`.

La compatibilidad se resuelve mediante lectura explícita y normalización posterior, no mediante modificación de los archivos de origen.

---

## 7. Structured Streaming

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

## 8. Calidad y quarantine

### 8.1 Usage

Controles principales:

- `event_id` obligatorio;
- `unit` obligatorio cuando existe `value`;
- conversión numérica controlada;
- flag para `cost_usd_increment < -0.01`.

Resultado:

**2.038 registros en quarantine**

### 8.2 Support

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

### 8.3 Billing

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

## 9. Analítica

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

## 10. Revenue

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

## 11. Serving query-first

Keyspace:

`cloud_provider_analytics`

El modelo Cassandra se diseña según los patrones de consulta.

### Q1 — Costo y requests por organización, servicio y rango

Tabla:

`org_daily_usage_by_service`

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

### Q2 — Top-N servicios últimos 14 días

Tabla:

`top_services_cost_14d_by_org`

```sql
PRIMARY KEY ((org_id, window_end_date), rank)
```

El ranking se precalcula en Spark para evitar agregaciones globales en Cassandra.

### Q3 — Tickets críticos y SLA breach

Tabla:

`tickets_by_org_date`

```sql
PRIMARY KEY ((org_id, severity), ticket_date)
```

### Q4 — Revenue mensual

Tabla:

`revenue_by_org_month`

```sql
PRIMARY KEY (org_id, month)
```

### Q5 — GenAI diario

Tabla:

`genai_tokens_by_org_date`

```sql
PRIMARY KEY (org_id, usage_date)
```

### Producto adicional de anomalías

Tabla:

`cost_anomaly_mart`

```sql
PRIMARY KEY ((org_id, service), usage_date)
```

No se utiliza `ALLOW FILTERING`.

---

## 12. Resultados de las cinco consultas

| Consulta | Filas |
|---|---:|
| Q1 — costos + requests por rango | 60 |
| Q2 — Top-5 servicios por costo | 5 |
| Q3 — tickets críticos + SLA breach | 2 |
| Q4 — revenue mensual USD | 3 |
| Q5 — GenAI diario | 58 |

CQL:

`cql/03_evaluacion_final.cql`

Outputs:

`notebooks/03_evaluacion_final_mvp.ipynb`

---

## 13. Linaje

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

## 14. Idempotencia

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

## 15. Pruebas y observabilidad

La observabilidad del MVP se basa en:

- conteos por capa;
- progreso de Structured Streaming;
- razones de quarantine;
- validación de claves duplicadas;
- resultados de consultas;
- pruebas de idempotencia;
- `final_summary.json`.

La matriz de pruebas está documentada en:

`tests/README.md`

Todas las pruebas finales registradas quedaron en `true`.

---

## 16. Configuración

Los parámetros funcionales no sensibles de la ejecución validada son:

- directorio raíz;
- Landing;
- watermark;
- Top-N;
- ventanas temporales;
- keyspace.

Se publica un ejemplo de configuración externo en:

`config/final_config.example.json`

El archivo no contiene credenciales.

El notebook mantiene el mismo conjunto de valores en memoria para facilitar una ejecución autocontenida en Google Colab. El archivo externo funciona como referencia reproducible para una evolución hacia ejecución parametrizada fuera del notebook.

Las credenciales se mantienen siempre fuera del código y de la configuración versionada.

---

## 17. Seguridad

No se versionan:

- Application Tokens;
- contraseñas;
- Secure Connect Bundles;
- `.env` reales;
- dataset completo.

El Application Token se ingresa con entrada oculta.

El SCB permanece en el almacenamiento temporal de Colab.

---

## 18. Reproducibilidad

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
9. verificar `Pruebas fallidas: []`;
10. comparar con `evidence/final_summary.json`.

---

## 19. Limpieza y reinicio

Directorio temporal:

`/content/cloud_provider_final`

Para una corrida completamente limpia puede eliminarse y volver a ejecutar el notebook.

Para demostrar idempotencia de Structured Streaming se reutiliza el checkpoint entre la primera corrida y la re-ejecución.

El notebook define `limpiar_salidas_finales()` y no la ejecuta automáticamente para evitar borrar evidencia accidentalmente.

La función elimina salidas finales regenerables y conserva Landing y credenciales.

---

## 20. Limitaciones

- Google Colab utiliza almacenamiento temporal.
- El watermark académico no representa lateness productiva real.
- La frecuencia de orquestación batch no está definida para producción.
- La política definitiva de retención requiere requisitos de negocio y cumplimiento.
- P99 es analítica descriptiva, no ML predictivo.
- `estimated_cost_usd` de GenAI utiliza el costo disponible en eventos; no reconstruye un tarifario externo.
- Cassandra responde consultas predefinidas y no está orientada a exploración ad hoc.
- A mayor escala deben revisarse particionamiento, compactación y archivos pequeños.
- La configuración externa se publica como ejemplo; el notebook conserva los mismos valores en memoria para mantener la demo autocontenida.
- No se incorporan Kafka, Airflow u otras plataformas porque no son necesarias para el alcance académico.

---

## 21. Artefactos relacionados

- `README.md`
- `DECISIONS.md`
- `config/final_config.example.json`
- `tests/README.md`
- `docs/arquitectura_final.png`
- `docs/diccionario_datos.md`
- `notebooks/03_evaluacion_final_mvp.ipynb`
- `cql/03_evaluacion_final.cql`
- `evidence/final_summary.json`

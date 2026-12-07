# Datos del proyecto

El dataset completo utilizado por **Cloud Provider Analytics** no se versiona en este repositorio.

## Dataset requerido

Para ejecutar el proyecto se necesita el archivo provisto por la cátedra:

`cloud_provider_challenge_dataset_v1.zip`

Debe obtenerse mediante los canales de la materia.

No se incluye en el repositorio público.

---

## Uso en Google Colab

### Evaluación 1

`notebooks/01_evaluacion_1_fundacion.ipynb`

utiliza el ZIP para exploración, perfilado y diseño inicial.

### Evaluación 2

`notebooks/02_evaluacion_2_mvp.ipynb`

utiliza el mismo ZIP para construir el primer MVP ejecutable.

### Evaluación final

`notebooks/03_evaluacion_final_mvp.ipynb`

es el artefacto principal de reproducción del MVP final.

Durante la ejecución:

1. Colab solicita cargar `cloud_provider_challenge_dataset_v1.zip`;
2. el contenido se descomprime en almacenamiento temporal;
3. los archivos originales se utilizan como Landing;
4. el notebook regenera Bronze, Silver, Gold, quarantine, checkpoints y evidencias.

Directorio temporal principal:

`/content/cloud_provider_final`

Landing utilizada por la ejecución validada:

`/content/cloud_provider_dataset/datalake/landing`

---

## Fuentes disponibles

El dataset contiene:

- `customers_orgs.csv`
- `users.csv`
- `resources.csv`
- `support_tickets.csv`
- `marketing_touches.csv`
- `nps_surveys.csv`
- `billing_monthly.csv`
- `usage_events_stream/*.jsonl`

La corrida final verificó:

- **7 archivos CSV**
- **120 archivos JSONL**
- **43.200 eventos de utilización**

Los productos principales del MVP final utilizan directamente customers, users, billing, support y usage events.

Las otras fuentes se conservan en Landing y permanecen inventariadas como parte del dataset.

---

## Landing

Landing se considera **raw e inmutable**.

No se modifican los archivos originales para corregir problemas de calidad.

Las transformaciones se realizan después:

**Landing → Bronze → Silver → Gold → AstraDB**

Esto permite:

- trazabilidad;
- reprocesamiento;
- comparación con la fuente;
- reconstrucción de las capas derivadas.

---

## Capas regenerables

A partir del dataset original el notebook genera:

- Bronze;
- Silver;
- Gold;
- quarantine;
- checkpoints;
- evidencias;
- archivos CQL/resumen.

Las capas Parquet completas no se versionan porque son regenerables y producen miles de archivos físicos.

---

## AstraDB

Los archivos y credenciales de AstraDB no forman parte del dataset.

Para reproducir el serving final se necesita:

- una base DataStax AstraDB activa;
- keyspace `cloud_provider_analytics`;
- Application Token válido;
- Secure Connect Bundle correspondiente a esa base.

Cada persona que reproduzca el proyecto debe utilizar sus propias credenciales.

El notebook solicita el SCB y el token durante la ejecución.

Si una base gratuita está hibernada, debe ejecutarse **Resume** desde AstraDB antes de reintentar la conexión.

---

## Configuración

Los parámetros funcionales no sensibles de referencia se versionan en:

`config/final_config.example.json`

Las credenciales no forman parte de ese archivo.

---

## Seguridad

No deben versionarse:

- `cloud_provider_challenge_dataset_v1.zip`;
- Secure Connect Bundles;
- Application Tokens;
- contraseñas;
- `.env` reales;
- datos sensibles.

`.gitignore` excluye ZIP y formatos de datos locales.

El repositorio conserva solamente código, configuración no sensible, instrucciones, documentación y evidencia necesaria para reproducir la solución.

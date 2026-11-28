# EA2 · Base de datos de Staging

Esta carpeta conserva la actividad **tal como se entregó**.

| Archivo / carpeta | Descripción |
|---|---|
| `EA2_Staging_Jardineria.pdf` | Informe |
| `EA2_Grupo#_Staging_Jardineria.zip` | Paquete comprimido de la actividad |
| `scripts/` | Origen en MySQL, análisis de calidad y creación del staging |
| `BK/` | Copias de seguridad de `jardineria` y `staging_jardineria` |
| `diagramas/` | Modelo del staging |
| `resultados/` | Salida de los scripts de análisis y de carga |
| `sql/jardineria.sql` | Script de la base origen usado como insumo |

## Corrección aplicada después de esta entrega

El staging de esta actividad tiene **llaves primarias y foráneas** y **limpia y rechaza datos** durante la
carga (quedan 110 pedidos y 285 líneas). Eso es transformación, no staging: un área de staging debe recibir
los datos tal como vienen.

La versión corregida está en la EA3:
[`02_staging_extraccion.sql`](../03_etl_datamart/scripts/02_staging_extraccion.sql). Allí el staging no tiene
restricciones, conserva los 115 pedidos y las 318 líneas, y la limpieza se hace en
[`05_transformacion_carga.sql`](../03_etl_datamart/scripts/05_transformacion_carga.sql).

Para trabajar con el proyecto se debe usar el staging de la EA3.

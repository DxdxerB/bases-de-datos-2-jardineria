# EA3 · Transformación de datos y carga en el data mart final

| Archivo / carpeta | Descripción |
|---|---|
| `EA3_ProcesoETL_Jardineria.pdf` | Informe |
| `EA3_Grupo1_ProcesoETL.zip` | Paquete comprimido entregado |
| `scripts/` | Scripts `01` a `09` y `run_etl.ps1`, que los ejecuta en orden |
| `BK/` | Copias de seguridad de las tres bases |
| `capturas/` | Pantallazos y salida en texto de cada script |
| `diagramas/` | Flujo del ETL y modelo del data mart |
| `insumos/CreacionJardineria-1.rar` | Archivo entregado por la actividad |

| Script | Etapa |
|---|---|
| `01_jardineria_origen.sql` | Crea y carga la base origen |
| `02_staging_extraccion.sql` | Extracción: copia fiel a staging, sin llaves |
| `03_verificacion_staging.sql` | 14 reglas de calidad sobre staging |
| `04_datamart_ddl.sql` | Crea el modelo estrella |
| `05_transformacion_carga.sql` | Limpia, deduplica, enriquece, rechaza y carga |
| `06_validacion_datamart.sql` | Integridad y conciliación |
| `07_preguntas_negocio.sql` | Preguntas del modelo estrella |
| `08_analisis_adicional.sql` | Análisis para la toma de decisiones |
| `09_verificar_restauracion.sql` | Verifica las copias restauradas |

Las copias de `BK/` corresponden al data mart tal como quedó en la EA3. La versión con las correcciones de
calidad está en [`pruebas_calidad_datos`](../pruebas_calidad_datos/).

![Flujo del ETL](diagramas/fig_flujo_etl.png)

# Bases de Datos II · Data mart de ventas de Jardinería

Proyecto integrador (Evidencia de aprendizaje 4) que reúne todas las actividades del curso.

- **Institución:** Institución Universitaria Digital de Antioquia
- **Docente:** Carolina Marquez
- **Aprendiz:** Didier Barreto
- **Año:** 2026

## De qué trata

A partir de la base transaccional **Jardinería** se diseñó un modelo estrella de ventas, se creó una base
intermedia (*staging*), se ejecutó el proceso ETL hacia el data mart `dm_jardineria` y, para cerrar, se
comprobó la calidad de los datos con pruebas SQL.

```
jardineria  ->  staging_jardineria  ->  dm_jardineria  ->  pruebas de calidad
  origen          copia fiel             modelo estrella      detectar, corregir, verificar
```

## Estructura del repositorio

| Carpeta | Actividad | Contenido |
|---|---|---|
| [01_modelo_estrella](01_modelo_estrella/) | EA1. Modelo estrella de un data mart | Informe, diagrama y script de la base origen |
| [02_staging](02_staging/) | EA2. Base de datos de staging | Informe, scripts, copias de seguridad, diagrama y nota de corrección |
| [03_etl_datamart](03_etl_datamart/) | EA3. Transformación y carga en el data mart | Informe, scripts 01 a 09, copias de seguridad, capturas y diagramas |
| [04_integracion_final](04_integracion_final/) | EA4. Proyecto integrador | Documento de entrega con la portada y el enlace |
| [pruebas_calidad_datos](pruebas_calidad_datos/) | Pruebas de calidad de datos | Scripts de pruebas y correcciones, resultados, capturas e informe |

## Cómo reproducirlo (MySQL 8.4, Windows)

```powershell
# 1. ETL completo (crea jardineria, staging_jardineria y dm_jardineria)
powershell -ExecutionPolicy Bypass -File 03_etl_datamart\scripts\run_etl.ps1 -Usuario root

# 2. Pruebas de calidad y correcciones
powershell -ExecutionPolicy Bypass -File pruebas_calidad_datos\run_pruebas.ps1 -Usuario root
```

Ambos piden la contraseña por consola; no se guarda en ningún archivo. Los scripts `01` recrean las bases
(`DROP DATABASE`), así que conviene ejecutarlos en un servidor de práctica. Si la ruta de clonado es muy
larga, Windows puede fallar al abrir archivos: clonar en una carpeta corta, por ejemplo `C:\bd2`.

## Resultados principales

| Indicador | Valor |
|---|---|
| Líneas de venta en el origen | 318 |
| Líneas cargadas en el data mart / rechazadas con motivo | 285 / 33 |
| Ventas en el origen = cargadas + rechazadas | 217.738 = 206.523 + 11.215 |
| Producto más vendido (ventas efectivas) | Thymus Vulgaris, 961 unidades |
| Pruebas del data mart antes de corregir | 16 de 20 aprobadas |
| Pruebas del data mart después de corregir | 20 de 20 aprobadas |

## Evolución entre entregas

En la EA2 el staging tenía llaves primarias y foráneas y además limpiaba y rechazaba datos, lo cual
corresponde a la transformación. En la EA3 se corrigió: el staging es una copia fiel y toda la limpieza
ocurre al cargar el data mart. Las pruebas `S15` y `S16` comprueban esa corrección.

# Pruebas de calidad de datos

55 pruebas SQL sobre las tres capas del proyecto. El análisis de los resultados está en el
[informe de calidad](informe_calidad_datos.md).

| Archivo | Qué hace |
|---|---|
| `sql/00_preparar_resultados.sql` | Crea la base `dq_jardineria`, donde queda cada resultado |
| `sql/01_pruebas_origen.sql` | 19 reglas de perfilado sobre `jardineria` |
| `sql/02_pruebas_staging.sql` | 16 pruebas: el staging es una copia fiel y sin restricciones |
| `sql/03_pruebas_datamart.sql` | 20 pruebas sobre `dm_jardineria` (se ejecuta antes y después) |
| `sql/04_correcciones_datamart.sql` | Corrige las anomalías detectadas |
| `sql/05_resumen.sql` | Resumen por capa y comparación antes / después |
| `run_pruebas.ps1` | Ejecuta todo en orden y guarda las salidas |
| `resultados/` | Salida en texto de cada paso |
| `capturas/` | Pantallazos de la ejecución |
| `BK_dm_jardineria_corregido.sql` | Copia de seguridad del data mart ya corregido |

## Ejecución

Requisito: haber ejecutado antes los scripts `01` a `05` de la EA3.

```powershell
powershell -ExecutionPolicy Bypass -File run_pruebas.ps1 -Usuario root
```

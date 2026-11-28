-- =====================================================================
-- EA3 - Paso 9: VERIFICACION DESPUES DE RESTAURAR LOS BACKUPS (BK/)
-- Comprueba que las tres bases restauradas tienen los mismos datos del ETL.
-- =====================================================================
SET NAMES utf8mb4;

SELECT 'origen (detalle_pedido)' AS capa, COUNT(*) AS lineas FROM jardineria.detalle_pedido
UNION ALL SELECT 'staging (stg_detalle_pedido)', COUNT(*) FROM staging_jardineria.stg_detalle_pedido
UNION ALL SELECT 'data mart (hechos_ventas)', COUNT(*) FROM dm_jardineria.hechos_ventas;

SELECT SUM(monto_venta) AS monto_hechos, COUNT(DISTINCT ID_pedido) AS pedidos FROM dm_jardineria.hechos_ventas;

SELECT codigo_producto, nombre_producto FROM dm_jardineria.dim_producto WHERE codigo_producto IN ('FR-17', 'OR-144');

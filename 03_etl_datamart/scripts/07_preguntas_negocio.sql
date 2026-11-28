-- =====================================================================
-- EA3 - Paso 7: PREGUNTAS DE NEGOCIO DEL MODELO ESTRELLA
-- Venta efectiva = pedido con estado distinto de 'Rechazado' (vista vw_ventas_efectivas).
-- =====================================================================
SET NAMES utf8mb4;
USE dm_jardineria;

-- P1. Producto mas vendido (unidades), ventas efectivas
SELECT p.codigo_producto, p.nombre_producto, p.categoria,
       SUM(v.cantidad_vendida) AS unidades_vendidas, SUM(v.monto_venta) AS ventas
FROM vw_ventas_efectivas v JOIN dim_producto p ON p.ID_producto = v.ID_producto
GROUP BY p.ID_producto, p.codigo_producto, p.nombre_producto, p.categoria
ORDER BY unidades_vendidas DESC LIMIT 5;

-- P2. Ventas por categoria
SELECT p.categoria, SUM(v.cantidad_vendida) AS unidades, SUM(v.monto_venta) AS ventas,
       ROUND(100 * SUM(v.monto_venta) / (SELECT SUM(monto_venta) FROM vw_ventas_efectivas), 1) AS pct_ventas
FROM vw_ventas_efectivas v JOIN dim_producto p ON p.ID_producto = v.ID_producto
GROUP BY p.categoria ORDER BY ventas DESC;

-- P3. Ventas por anio
SELECT t.anio, COUNT(DISTINCT v.ID_pedido) AS pedidos, SUM(v.monto_venta) AS ventas
FROM vw_ventas_efectivas v JOIN dim_tiempo t ON t.ID_tiempo = v.ID_tiempo
GROUP BY t.anio ORDER BY t.anio;

-- ---------- 6.3 Otros analisis para la toma de decisiones ----------
-- Producto con mayor ingreso
SELECT p.nombre_producto, SUM(v.monto_venta) AS ventas
FROM vw_ventas_efectivas v JOIN dim_producto p ON p.ID_producto = v.ID_producto
GROUP BY p.ID_producto, p.nombre_producto ORDER BY ventas DESC LIMIT 5;


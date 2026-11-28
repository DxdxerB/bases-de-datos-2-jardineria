-- =====================================================================
-- EA3 - Paso 8: ANALISIS ADICIONAL PARA LA TOMA DE DECISIONES
-- Clientes, empleados, paises, trimestres y margen bruto ESTIMADO (precio actual del proveedor).
-- =====================================================================
SET NAMES utf8mb4;
USE dm_jardineria;

-- Top clientes
SELECT c.nombre_cliente, c.pais, SUM(v.monto_venta) AS ventas
FROM vw_ventas_efectivas v JOIN dim_cliente c ON c.ID_cliente = v.ID_cliente
GROUP BY c.ID_cliente, c.nombre_cliente, c.pais ORDER BY ventas DESC LIMIT 5;

-- Ventas por empleado (representante)
SELECT e.nombre_completo, e.ciudad_oficina, SUM(v.monto_venta) AS ventas
FROM vw_ventas_efectivas v JOIN dim_empleado e ON e.ID_empleado = v.ID_empleado
GROUP BY e.ID_empleado, e.nombre_completo, e.ciudad_oficina ORDER BY ventas DESC LIMIT 5;

-- Ventas por pais del cliente
SELECT c.pais, SUM(v.monto_venta) AS ventas
FROM vw_ventas_efectivas v JOIN dim_cliente c ON c.ID_cliente = v.ID_cliente
GROUP BY c.pais ORDER BY ventas DESC;

-- Ventas por trimestre y anio
SELECT t.anio, t.trimestre, SUM(v.monto_venta) AS ventas
FROM vw_ventas_efectivas v JOIN dim_tiempo t ON t.ID_tiempo = v.ID_tiempo
GROUP BY t.anio, t.trimestre ORDER BY t.anio, t.trimestre;

-- Margen bruto ESTIMADO por categoria
-- (solo lineas con costo conocido; Aromaticas no tiene precio de proveedor -> sin margen)
SELECT p.categoria, SUM(v.monto_venta) AS ventas,
       SUM(CASE WHEN v.margen_bruto IS NOT NULL THEN v.monto_venta END) AS ventas_con_costo,
       SUM(v.monto_costo) AS costo_estimado, SUM(v.margen_bruto) AS margen_estimado,
       ROUND(100 * SUM(v.margen_bruto) / SUM(CASE WHEN v.margen_bruto IS NOT NULL THEN v.monto_venta END), 1) AS pct_margen_estimado
FROM vw_ventas_efectivas v JOIN dim_producto p ON p.ID_producto = v.ID_producto
GROUP BY p.categoria ORDER BY margen_estimado DESC;

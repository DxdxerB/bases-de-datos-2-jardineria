-- =====================================================================
-- EA3 - Paso 6: VALIDACION DEL DATA MART
-- Integridad, conciliacion origen -> staging -> data mart y estado de los pedidos.
-- =====================================================================
SET NAMES utf8mb4;
USE dm_jardineria;

SELECT 'Conteo por tabla' AS validacion, 'dim_tiempo' AS objeto, COUNT(*) AS resultado FROM dim_tiempo UNION ALL
SELECT 'Conteo por tabla', 'dim_producto', COUNT(*) FROM dim_producto UNION ALL
SELECT 'Conteo por tabla', 'dim_cliente', COUNT(*) FROM dim_cliente UNION ALL
SELECT 'Conteo por tabla', 'dim_empleado', COUNT(*) FROM dim_empleado UNION ALL
SELECT 'Conteo por tabla', 'hechos_ventas', COUNT(*) FROM hechos_ventas;

SELECT 'Hechos sin tiempo' AS regla, COUNT(*) AS violaciones FROM hechos_ventas h LEFT JOIN dim_tiempo d ON d.ID_tiempo = h.ID_tiempo WHERE d.ID_tiempo IS NULL
UNION ALL SELECT 'Hechos sin producto', COUNT(*) FROM hechos_ventas h LEFT JOIN dim_producto d ON d.ID_producto = h.ID_producto WHERE d.ID_producto IS NULL
UNION ALL SELECT 'Hechos sin cliente', COUNT(*) FROM hechos_ventas h LEFT JOIN dim_cliente d ON d.ID_cliente = h.ID_cliente WHERE d.ID_cliente IS NULL
UNION ALL SELECT 'Hechos sin empleado', COUNT(*) FROM hechos_ventas h LEFT JOIN dim_empleado d ON d.ID_empleado = h.ID_empleado WHERE d.ID_empleado IS NULL
UNION ALL SELECT 'monto_venta <> cantidad x precio', COUNT(*) FROM hechos_ventas WHERE monto_venta <> cantidad_vendida * precio_unitario
UNION ALL SELECT 'margen <> venta - costo', COUNT(*) FROM hechos_ventas WHERE margen_bruto <> monto_venta - monto_costo
UNION ALL SELECT 'Dimensiones con NULL / vacios',
   (SELECT COUNT(*) FROM dim_producto WHERE dimensiones = '' OR proveedor = '' OR categoria = '')
 + (SELECT COUNT(*) FROM dim_cliente WHERE region = '' OR pais = '' OR nombre_contacto = '')
 + (SELECT COUNT(*) FROM dim_empleado WHERE puesto = '');

-- Conciliacion de extremo a extremo: origen -> staging -> data mart
SELECT (SELECT COUNT(*) FROM jardineria.detalle_pedido)                 AS lineas_origen,
       (SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido)     AS lineas_staging,
       (SELECT COUNT(*) FROM hechos_ventas)                             AS lineas_cargadas,
       (SELECT COUNT(*) FROM staging_jardineria.etl_rechazados WHERE tabla_origen = 'detalle_pedido') AS lineas_rechazadas;

SELECT (SELECT SUM(cantidad * precio_unidad) FROM jardineria.detalle_pedido)         AS monto_origen,
       (SELECT SUM(monto_venta) FROM hechos_ventas)                                  AS monto_cargado,
       (SELECT SUM(monto) FROM staging_jardineria.etl_rechazados WHERE tabla_origen = 'detalle_pedido') AS monto_rechazado,
       (SELECT SUM(cantidad) FROM jardineria.detalle_pedido)                         AS unidades_origen,
       (SELECT SUM(cantidad_vendida) FROM hechos_ventas)                             AS unidades_cargadas;

-- Pedidos y lineas por estado (que se hizo con los "Rechazado")
SELECT estado_pedido, COUNT(DISTINCT ID_pedido) AS pedidos, COUNT(*) AS lineas,
       SUM(monto_venta) AS monto, SUM(cantidad_vendida) AS unidades
FROM hechos_ventas GROUP BY estado_pedido ORDER BY estado_pedido;


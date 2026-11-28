-- =====================================================================
-- EA3 - Paso 3: VERIFICACION de disponibilidad y consistencia de staging
-- Solo LEE staging. Cada hallazgo se guarda en etl_calidad_staging con
-- el tratamiento que se le dara en la transformacion (script 05).
-- =====================================================================
SET NAMES utf8mb4;
USE staging_jardineria;

-- 3.1 Disponibilidad: las 7 tablas existen y tienen datos
SELECT 'stg_oficina' AS tabla, COUNT(*) AS registros FROM stg_oficina UNION ALL
SELECT 'stg_empleado', COUNT(*) FROM stg_empleado UNION ALL
SELECT 'stg_categoria_producto', COUNT(*) FROM stg_categoria_producto UNION ALL
SELECT 'stg_producto', COUNT(*) FROM stg_producto UNION ALL
SELECT 'stg_cliente', COUNT(*) FROM stg_cliente UNION ALL
SELECT 'stg_pedido', COUNT(*) FROM stg_pedido UNION ALL
SELECT 'stg_detalle_pedido', COUNT(*) FROM stg_detalle_pedido;

-- 3.2 Consistencia: reglas de calidad -> tabla de hallazgos
DROP TABLE IF EXISTS etl_calidad_staging;
CREATE TABLE etl_calidad_staging (
  id_regla     INT AUTO_INCREMENT PRIMARY KEY,
  regla        VARCHAR(90)  NOT NULL,
  registros    INT          NOT NULL,
  tratamiento  VARCHAR(120) NOT NULL
);

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Claves duplicadas en staging (copia fiel)',
       (SELECT COUNT(*) FROM (SELECT ID_pedido, ID_producto FROM stg_detalle_pedido GROUP BY 1,2 HAVING COUNT(*)>1) x)
     + (SELECT COUNT(*) FROM (SELECT ID_producto FROM stg_producto GROUP BY 1 HAVING COUNT(*)>1) y),
       'Ninguno: no se requiere accion';

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Producto con categoria numerica (ID) en vez de nombre', COUNT(*),
       'Normalizar: se traduce el ID al nombre de la categoria'
FROM stg_producto WHERE Categoria REGEXP '^[0-9]+$';

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Pedidos de un cliente que no existe', COUNT(*),
       'Rechazar: etl_rechazados (no se cargan al hecho)'
FROM stg_pedido p WHERE NOT EXISTS (SELECT 1 FROM stg_cliente c WHERE c.ID_cliente = p.ID_cliente);

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Detalles cuyo pedido no existe', COUNT(*),
       'Rechazar: etl_rechazados'
FROM stg_detalle_pedido d WHERE NOT EXISTS (SELECT 1 FROM stg_pedido p WHERE p.ID_pedido = d.ID_pedido);

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Detalles cuyo pedido pertenece a un cliente inexistente', COUNT(*),
       'Rechazar: etl_rechazados'
FROM stg_detalle_pedido d JOIN stg_pedido p ON p.ID_pedido = d.ID_pedido
WHERE NOT EXISTS (SELECT 1 FROM stg_cliente c WHERE c.ID_cliente = p.ID_cliente);

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Clientes duplicados (mismo nombre, contacto y telefono)', COUNT(*),
       'Deduplicar: un solo registro en dim_cliente (cliente maestro)'
FROM stg_cliente c
WHERE c.ID_cliente > (SELECT MIN(c2.ID_cliente) FROM stg_cliente c2
                      WHERE c2.nombre_cliente = c.nombre_cliente
                        AND c2.nombre_contacto <=> c.nombre_contacto
                        AND c2.apellido_contacto <=> c.apellido_contacto
                        AND c2.telefono = c.telefono);

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Textos vacios o NULL en columnas de dimension',
       (SELECT COUNT(*) FROM stg_producto WHERE dimensiones IS NULL OR TRIM(dimensiones) = '')
     + (SELECT COUNT(*) FROM stg_empleado WHERE apellido2 IS NULL OR TRIM(apellido2) = '')
     + (SELECT COUNT(*) FROM stg_producto WHERE proveedor IS NULL OR TRIM(proveedor) = '')
     + (SELECT COUNT(*) FROM stg_cliente WHERE region IS NULL OR TRIM(region) = '')
     + (SELECT COUNT(*) FROM stg_cliente WHERE pais IS NULL OR TRIM(pais) = ''),
       'Enriquecer: se reemplazan por "No especificado" (sin NULL en dimensiones)';

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Textos con caracteres dañados (mojibake)',
       (SELECT COUNT(*) FROM stg_producto WHERE nombre REGEXP 'Ã|Â')
     + (SELECT COUNT(*) FROM stg_cliente WHERE nombre_contacto REGEXP 'Ã|Â'),
       'Limpiar: REPLACE de las secuencias dañadas';

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Pedidos con fecha esperada anterior a la fecha del pedido', COUNT(*),
       'Marcar en hechos_ventas.observacion_calidad (se conserva)'
FROM stg_pedido WHERE fecha_esperada < fecha_pedido;

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Pedidos Entregado sin fecha de entrega', COUNT(*),
       'Marcar en hechos_ventas.observacion_calidad (se conserva)'
FROM stg_pedido WHERE estado = 'Entregado' AND fecha_entrega IS NULL;

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Pedidos con estado Rechazado (por el cliente)', COUNT(*),
       'Cargar con estado_pedido y excluir de los indicadores (vw_ventas_efectivas)'
FROM stg_pedido WHERE estado = 'Rechazado';

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Productos con precio de venta menor al del proveedor', COUNT(*),
       'Ninguno: no se requiere accion'
FROM stg_producto WHERE precio_proveedor IS NOT NULL AND precio_venta < precio_proveedor;

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Productos con precio de proveedor en 0 (costo desconocido)', COUNT(*),
       'Tratar como desconocido: costo y margen quedan NULL (no se inventa 100% de margen)'
FROM stg_producto WHERE precio_proveedor = 0;

INSERT INTO etl_calidad_staging (regla, registros, tratamiento)
SELECT 'Detalles con cantidad o precio no positivo', COUNT(*),
       'Ninguno: no se requiere accion'
FROM stg_detalle_pedido WHERE cantidad <= 0 OR precio_unidad <= 0;

SELECT id_regla, regla, registros FROM etl_calidad_staging ORDER BY id_regla;

-- 3.3 Detalle de los pedidos con fechas incoherentes
SELECT ID_pedido, estado, fecha_pedido, fecha_esperada, fecha_entrega
FROM stg_pedido
WHERE fecha_esperada < fecha_pedido OR (estado = 'Entregado' AND fecha_entrega IS NULL)
ORDER BY ID_pedido;

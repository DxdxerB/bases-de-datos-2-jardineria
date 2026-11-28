-- =====================================================================
-- Paso 2: PRUEBAS DEL STAGING (staging_jardineria). Solo lee.
-- El staging debe ser una copia fiel del origen: mismos registros, mismos
-- valores, sin llaves ni limpieza (correccion aplicada desde la EA3).
-- =====================================================================
SET NAMES utf8mb4;
USE staging_jardineria;
DELETE FROM dq_jardineria.resultados WHERE capa = 'staging';

-- S01-S07: completitud (mismo numero de registros)
INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S01','FIEL','staging','completitud','stg_oficina: mismos registros que el origen',
       ABS((SELECT COUNT(*) FROM jardineria.oficina) - (SELECT COUNT(*) FROM stg_oficina)), 'Repetir la extraccion'
UNION ALL SELECT 'S02','FIEL','staging','completitud','stg_empleado: mismos registros que el origen',
       ABS((SELECT COUNT(*) FROM jardineria.empleado) - (SELECT COUNT(*) FROM stg_empleado)), 'Repetir la extraccion'
UNION ALL SELECT 'S03','FIEL','staging','completitud','stg_categoria_producto: mismos registros que el origen',
       ABS((SELECT COUNT(*) FROM jardineria.Categoria_producto) - (SELECT COUNT(*) FROM stg_categoria_producto)), 'Repetir la extraccion'
UNION ALL SELECT 'S04','FIEL','staging','completitud','stg_producto: mismos registros que el origen',
       ABS((SELECT COUNT(*) FROM jardineria.producto) - (SELECT COUNT(*) FROM stg_producto)), 'Repetir la extraccion'
UNION ALL SELECT 'S05','FIEL','staging','completitud','stg_cliente: mismos registros que el origen',
       ABS((SELECT COUNT(*) FROM jardineria.cliente) - (SELECT COUNT(*) FROM stg_cliente)), 'Repetir la extraccion'
UNION ALL SELECT 'S06','FIEL','staging','completitud','stg_pedido: mismos registros que el origen',
       ABS((SELECT COUNT(*) FROM jardineria.pedido) - (SELECT COUNT(*) FROM stg_pedido)), 'Repetir la extraccion'
UNION ALL SELECT 'S07','FIEL','staging','completitud','stg_detalle_pedido: mismos registros que el origen',
       ABS((SELECT COUNT(*) FROM jardineria.detalle_pedido) - (SELECT COUNT(*) FROM stg_detalle_pedido)), 'Repetir la extraccion';

-- S08-S14: exactitud (ninguna fila del origen falta ni cambio en staging)
INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S08','FIEL','staging','exactitud','stg_oficina: valores identicos al origen',
       (SELECT COUNT(*) FROM (SELECT ID_oficina, Descripcion, ciudad, pais, region FROM jardineria.oficina
                              EXCEPT SELECT ID_oficina, Descripcion, ciudad, pais, region FROM stg_oficina) a), 'Repetir la extraccion';

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S09','FIEL','staging','exactitud','stg_empleado: valores identicos al origen',
       (SELECT COUNT(*) FROM (SELECT ID_empleado, nombre, apellido1, apellido2, puesto, ID_oficina FROM jardineria.empleado
                              EXCEPT SELECT ID_empleado, nombre, apellido1, apellido2, puesto, ID_oficina FROM stg_empleado) a), 'Repetir la extraccion';

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S10','FIEL','staging','exactitud','stg_categoria_producto: valores identicos al origen',
       (SELECT COUNT(*) FROM (SELECT Id_Categoria, Desc_Categoria, descripcion_texto FROM jardineria.Categoria_producto
                              EXCEPT SELECT Id_Categoria, Desc_Categoria, descripcion_texto FROM stg_categoria_producto) a), 'Repetir la extraccion';

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S11','FIEL','staging','exactitud','stg_producto: valores identicos al origen',
       (SELECT COUNT(*) FROM (SELECT ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor FROM jardineria.producto
                              EXCEPT SELECT ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor FROM stg_producto) a), 'Repetir la extraccion';

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S12','FIEL','staging','exactitud','stg_cliente: valores identicos al origen',
       (SELECT COUNT(*) FROM (SELECT ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono, ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito FROM jardineria.cliente
                              EXCEPT SELECT ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono, ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito FROM stg_cliente) a), 'Repetir la extraccion';

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S13','FIEL','staging','exactitud','stg_pedido: valores identicos al origen',
       (SELECT COUNT(*) FROM (SELECT ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, ID_cliente FROM jardineria.pedido
                              EXCEPT SELECT ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, ID_cliente FROM stg_pedido) a), 'Repetir la extraccion';

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S14','FIEL','staging','exactitud','stg_detalle_pedido: valores identicos al origen',
       (SELECT COUNT(*) FROM (SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea FROM jardineria.detalle_pedido
                              EXCEPT SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea FROM stg_detalle_pedido) a), 'Repetir la extraccion';

-- S15-S16: el staging no restringe ni limpia
INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'S15','FIEL','staging','validez','Tablas stg_ sin llaves primarias ni foraneas',
       (SELECT COUNT(*) FROM information_schema.table_constraints
         WHERE table_schema='staging_jardineria' AND table_name LIKE 'stg%'), 'El staging no debe tener restricciones'
UNION ALL SELECT 'S16','FIEL','staging','consistencia','Las anomalias del origen siguen visibles',
       IF((SELECT COUNT(*) FROM stg_pedido p WHERE NOT EXISTS (SELECT 1 FROM stg_cliente c WHERE c.ID_cliente=p.ID_cliente)) = 5
          AND (SELECT COUNT(*) FROM stg_producto WHERE Categoria REGEXP '^[0-9]+$') = 1, 0, 1), 'La limpieza corresponde a la transformacion';

UPDATE dq_jardineria.resultados SET estado = IF(hallazgos=0,'APRUEBA','FALLA') WHERE capa='staging';
SELECT codigo, dimension, prueba, hallazgos, estado FROM dq_jardineria.resultados WHERE capa='staging' ORDER BY codigo;

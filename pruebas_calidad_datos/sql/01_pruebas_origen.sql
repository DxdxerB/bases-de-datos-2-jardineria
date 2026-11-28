-- =====================================================================
-- Paso 1: PERFILADO DEL ORIGEN (base jardineria). Solo lee.
-- Estado: ANOMALIA si hay registros que incumplen, OK si no.
-- =====================================================================
SET NAMES utf8mb4;
USE jardineria;
DELETE FROM dq_jardineria.resultados WHERE capa = 'origen';

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'O01','PERFIL','origen','validez','Producto con categoria numerica en vez de nombre',
       (SELECT COUNT(*) FROM producto WHERE Categoria REGEXP '^[0-9]+$'), 'ETL: se traduce al nombre'
UNION ALL SELECT 'O02','PERFIL','origen','integridad','Pedidos de un cliente que no existe',
       (SELECT COUNT(*) FROM pedido p WHERE NOT EXISTS (SELECT 1 FROM cliente c WHERE c.ID_cliente=p.ID_cliente)), 'ETL: se rechazan'
UNION ALL SELECT 'O03','PERFIL','origen','integridad','Lineas de detalle cuyo pedido no existe',
       (SELECT COUNT(*) FROM detalle_pedido d WHERE NOT EXISTS (SELECT 1 FROM pedido p WHERE p.ID_pedido=d.ID_pedido)), 'ETL: se rechazan'
UNION ALL SELECT 'O04','PERFIL','origen','integridad','Pagos de un cliente que no existe',
       (SELECT COUNT(*) FROM pago g WHERE NOT EXISTS (SELECT 1 FROM cliente c WHERE c.ID_cliente=g.ID_cliente)), 'Fuera del modelo (pago no se carga). Corregir en origen'
UNION ALL SELECT 'O05','PERFIL','origen','completitud','Pedidos sin ninguna linea de detalle',
       (SELECT COUNT(*) FROM pedido p WHERE NOT EXISTS (SELECT 1 FROM detalle_pedido d WHERE d.ID_pedido=p.ID_pedido)), 'No generan hechos. Revisar en origen'
UNION ALL SELECT 'O06','PERFIL','origen','unicidad','Clientes repetidos (nombre, contacto y telefono)',
       (SELECT COALESCE(SUM(n-1),0) FROM (SELECT COUNT(*) n FROM cliente GROUP BY nombre_cliente,nombre_contacto,apellido_contacto,telefono HAVING COUNT(*)>1) x), 'ETL: se fusionan en un cliente maestro'
UNION ALL SELECT 'O07','PERFIL','origen','unicidad','Numero de linea repetido dentro de un pedido',
       (SELECT COUNT(*) FROM (SELECT ID_pedido FROM detalle_pedido GROUP BY ID_pedido,numero_linea HAVING COUNT(*)>1) y), 'No afecta el grano (pedido + producto). Corregir en origen'
UNION ALL SELECT 'O08','PERFIL','origen','completitud','Textos vacios o NULL en columnas de dimension',
       (SELECT COUNT(*) FROM producto WHERE COALESCE(TRIM(dimensiones),'')='')
     + (SELECT COUNT(*) FROM producto WHERE COALESCE(TRIM(proveedor),'')='')
     + (SELECT COUNT(*) FROM empleado WHERE COALESCE(TRIM(apellido2),'')='')
     + (SELECT COUNT(*) FROM cliente WHERE COALESCE(TRIM(region),'')='')
     + (SELECT COUNT(*) FROM cliente WHERE COALESCE(TRIM(pais),'')=''), 'ETL: "No especificado"'
UNION ALL SELECT 'O09','PERFIL','origen','validez','Textos con caracteres dañados',
       (SELECT COUNT(*) FROM producto WHERE nombre REGEXP 'Ã|Â') + (SELECT COUNT(*) FROM cliente WHERE nombre_contacto REGEXP 'Ã|Â'), 'ETL: REPLACE'
UNION ALL SELECT 'O10','PERFIL','origen','validez','Nombres de producto con espacios dobles',
       (SELECT COUNT(*) FROM producto WHERE nombre LIKE '%  %'), 'Correccion en data mart (paso 4)'
UNION ALL SELECT 'O11','PERFIL','origen','consistencia','Dimensiones de producto con espacios junto al guion',
       (SELECT COUNT(*) FROM producto WHERE dimensiones REGEXP '[0-9] +- *[0-9]|[0-9] *- +[0-9]'), 'Correccion en data mart (paso 4)'
UNION ALL SELECT 'O12','PERFIL','origen','consistencia','Clientes con pais en ingles (oficinas en español)',
       (SELECT COUNT(*) FROM cliente WHERE pais IN ('Spain','France','United Kingdom','USA')), 'Correccion en data mart (paso 4)'
UNION ALL SELECT 'O13','PERFIL','origen','consistencia','Fecha esperada anterior a la fecha del pedido',
       (SELECT COUNT(*) FROM pedido WHERE fecha_esperada < fecha_pedido), 'ETL: se marcan en observacion_calidad'
UNION ALL SELECT 'O14','PERFIL','origen','consistencia','Fecha de entrega anterior a la fecha del pedido',
       (SELECT COUNT(*) FROM pedido WHERE fecha_entrega < fecha_pedido), 'ETL: se marcan en observacion_calidad'
UNION ALL SELECT 'O15','PERFIL','origen','completitud','Pedidos Entregado sin fecha de entrega',
       (SELECT COUNT(*) FROM pedido WHERE estado='Entregado' AND fecha_entrega IS NULL), 'ETL: se marcan en observacion_calidad'
UNION ALL SELECT 'O16','PERFIL','origen','consistencia','Pedidos no entregados que tienen fecha de entrega',
       (SELECT COUNT(*) FROM pedido WHERE estado<>'Entregado' AND fecha_entrega IS NOT NULL), 'Marcado en data mart (paso 4)'
UNION ALL SELECT 'O17','PERFIL','origen','completitud','Productos con precio de proveedor en 0',
       (SELECT COUNT(*) FROM producto WHERE precio_proveedor=0), 'ETL: costo y margen quedan NULL'
UNION ALL SELECT 'O18','PERFIL','origen','validez','Lineas con cantidad o precio no positivo',
       (SELECT COUNT(*) FROM detalle_pedido WHERE cantidad<=0 OR precio_unidad<=0), 'No requiere accion'
UNION ALL SELECT 'O19','PERFIL','origen','exactitud','Precio de venta menor que el del proveedor',
       (SELECT COUNT(*) FROM producto WHERE precio_venta < precio_proveedor), 'No requiere accion';

UPDATE dq_jardineria.resultados SET estado = IF(hallazgos=0,'OK','ANOMALIA') WHERE capa='origen';
SELECT codigo, dimension, prueba, hallazgos, estado FROM dq_jardineria.resultados WHERE capa='origen' ORDER BY codigo;

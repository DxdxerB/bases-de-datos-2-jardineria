USE jardineria;

SELECT 'oficina' AS tabla, COUNT(*) AS registros FROM oficina UNION ALL
SELECT 'empleado', COUNT(*) FROM empleado UNION ALL
SELECT 'Categoria_producto', COUNT(*) FROM Categoria_producto UNION ALL
SELECT 'cliente', COUNT(*) FROM cliente UNION ALL
SELECT 'pedido', COUNT(*) FROM pedido UNION ALL
SELECT 'producto', COUNT(*) FROM producto UNION ALL
SELECT 'detalle_pedido', COUNT(*) FROM detalle_pedido UNION ALL
SELECT 'pago', COUNT(*) FROM pago;

SELECT CASE WHEN Categoria REGEXP '^[0-9]+$' THEN 'ID numerico' ELSE 'Nombre de categoria' END AS tipo_valor,
       COUNT(*) AS productos
FROM producto GROUP BY 1;
SELECT Categoria, COUNT(*) AS productos FROM producto GROUP BY Categoria ORDER BY productos DESC;

SELECT 'pedido -> cliente inexistente' AS regla, COUNT(*) AS registros
FROM pedido p LEFT JOIN cliente c ON c.ID_cliente = p.ID_cliente WHERE c.ID_cliente IS NULL
UNION ALL
SELECT 'pago -> cliente inexistente', COUNT(*)
FROM pago p LEFT JOIN cliente c ON c.ID_cliente = p.ID_cliente WHERE c.ID_cliente IS NULL
UNION ALL
SELECT 'detalle_pedido -> pedido inexistente', COUNT(*)
FROM detalle_pedido d LEFT JOIN pedido p ON p.ID_pedido = d.ID_pedido WHERE p.ID_pedido IS NULL
UNION ALL
SELECT 'detalle_pedido -> producto inexistente', COUNT(*)
FROM detalle_pedido d LEFT JOIN producto p ON p.ID_producto = d.ID_producto WHERE p.ID_producto IS NULL
UNION ALL
SELECT 'cliente -> empleado inexistente', COUNT(*)
FROM cliente c LEFT JOIN empleado e ON e.ID_empleado = c.ID_empleado_rep_ventas
WHERE c.ID_empleado_rep_ventas IS NOT NULL AND e.ID_empleado IS NULL
UNION ALL
SELECT 'empleado -> oficina inexistente', COUNT(*)
FROM empleado e LEFT JOIN oficina o ON o.ID_oficina = e.ID_oficina WHERE o.ID_oficina IS NULL;

SELECT p.ID_cliente, COUNT(*) AS pedidos_huerfanos
FROM pedido p LEFT JOIN cliente c ON c.ID_cliente = p.ID_cliente
WHERE c.ID_cliente IS NULL GROUP BY p.ID_cliente;
SELECT p.ID_cliente, COUNT(*) AS pagos_huerfanos, SUM(p.total) AS total
FROM pago p LEFT JOIN cliente c ON c.ID_cliente = p.ID_cliente
WHERE c.ID_cliente IS NULL GROUP BY p.ID_cliente;

SELECT nombre_cliente, nombre_contacto, apellido_contacto, telefono, COUNT(*) AS veces,
       GROUP_CONCAT(ID_cliente ORDER BY ID_cliente) AS ids
FROM cliente GROUP BY nombre_cliente, nombre_contacto, apellido_contacto, telefono HAVING COUNT(*) > 1;

SELECT 'empleado.apellido2' AS campo, COUNT(*) AS vacios FROM empleado WHERE apellido2 = '' UNION ALL
SELECT 'oficina.linea_direccion2', COUNT(*) FROM oficina WHERE linea_direccion2 = '' UNION ALL
SELECT 'cliente.linea_direccion2 (NULL)', COUNT(*) FROM cliente WHERE linea_direccion2 IS NULL UNION ALL
SELECT 'cliente.region (NULL)', COUNT(*) FROM cliente WHERE region IS NULL UNION ALL
SELECT 'cliente.pais (NULL)', COUNT(*) FROM cliente WHERE pais IS NULL UNION ALL
SELECT 'cliente.codigo_postal (NULL)', COUNT(*) FROM cliente WHERE codigo_postal IS NULL UNION ALL
SELECT 'cliente.nombre_contacto (NULL)', COUNT(*) FROM cliente WHERE nombre_contacto IS NULL;

SELECT 'pedido.fecha_entrega NULL' AS campo, COUNT(*) AS n FROM pedido WHERE fecha_entrega IS NULL UNION ALL
SELECT 'pedido.comentarios NULL', COUNT(*) FROM pedido WHERE comentarios IS NULL UNION ALL
SELECT 'producto.dimensiones NULL', COUNT(*) FROM producto WHERE dimensiones IS NULL UNION ALL
SELECT 'producto.proveedor NULL', COUNT(*) FROM producto WHERE proveedor IS NULL UNION ALL
SELECT 'producto.descripcion NULL', COUNT(*) FROM producto WHERE descripcion IS NULL UNION ALL
SELECT 'producto.precio_proveedor NULL', COUNT(*) FROM producto WHERE precio_proveedor IS NULL UNION ALL
SELECT 'Categoria_producto.descripcion_html NULL', COUNT(*) FROM Categoria_producto WHERE descripcion_html IS NULL UNION ALL
SELECT 'Categoria_producto.imagen NULL', COUNT(*) FROM Categoria_producto WHERE imagen IS NULL;

SELECT estado, COUNT(*) AS pedidos, SUM(fecha_entrega IS NULL) AS sin_fecha_entrega FROM pedido GROUP BY estado;
SELECT COUNT(*) AS entrega_anterior_al_pedido FROM pedido WHERE fecha_entrega < fecha_pedido;
SELECT MIN(fecha_pedido) AS primer_pedido, MAX(fecha_pedido) AS ultimo_pedido FROM pedido;
SELECT YEAR(fecha_pedido) AS anio, COUNT(*) AS pedidos FROM pedido GROUP BY 1 ORDER BY 1;

SELECT COUNT(*) AS precio_venta_menor_proveedor FROM producto WHERE precio_proveedor IS NOT NULL AND precio_venta < precio_proveedor;
SELECT COUNT(*) AS stock_negativo FROM producto WHERE cantidad_en_stock < 0;
SELECT COUNT(*) AS cantidad_o_precio_invalido FROM detalle_pedido WHERE cantidad <= 0 OR precio_unidad <= 0;
SELECT COUNT(*) AS dimensiones_con_coma FROM producto WHERE dimensiones LIKE '%,%';
SELECT COUNT(*) AS dimensiones_texto_no_numerico FROM producto WHERE dimensiones IS NOT NULL AND dimensiones NOT REGEXP '^[0-9]+([,.][0-9]+)?$';

SELECT COUNT(*) AS productos_sin_ventas FROM producto p WHERE NOT EXISTS (SELECT 1 FROM detalle_pedido d WHERE d.ID_producto = p.ID_producto);
SELECT COUNT(*) AS pedidos_sin_detalle FROM pedido p WHERE NOT EXISTS (SELECT 1 FROM detalle_pedido d WHERE d.ID_pedido = p.ID_pedido);
SELECT COUNT(*) AS clientes_sin_pedidos FROM cliente c WHERE NOT EXISTS (SELECT 1 FROM pedido p WHERE p.ID_cliente = c.ID_cliente);

SELECT MAX(CHAR_LENGTH(descripcion)) AS max_desc_producto FROM producto;
SELECT MAX(CHAR_LENGTH(comentarios)) AS max_comentario_pedido FROM pedido;
SELECT MAX(CHAR_LENGTH(descripcion_texto)) AS max_desc_categoria FROM Categoria_producto;

SELECT ID_pedido, estado, fecha_pedido, fecha_esperada, fecha_entrega
FROM pedido WHERE fecha_esperada < fecha_pedido OR (estado = 'Entregado' AND fecha_entrega IS NULL) ORDER BY ID_pedido;
SELECT 'producto.nombre' AS campo, ID_producto AS clave, nombre AS valor FROM producto WHERE nombre REGEXP 'Ã|Â'
UNION ALL
SELECT 'cliente.nombre_contacto', ID_cliente, nombre_contacto FROM cliente WHERE nombre_contacto REGEXP 'Ã|Â';

SELECT COUNT(DISTINCT fax) AS fax_distintos, COUNT(*) AS clientes FROM cliente;
SELECT COUNT(DISTINCT forma_pago) AS formas_pago FROM pago;

-- =====================================================================
-- Paso 4: CORRECCION de las anomalias detectadas en el paso 3.
-- Solo modifica dm_jardineria (origen y staging se conservan) y puede
-- ejecutarse varias veces con el mismo resultado.
-- =====================================================================
SET NAMES utf8mb4;
USE dm_jardineria;
START TRANSACTION;

-- D11: espacios dobles en nombres de producto
UPDATE dim_producto
SET nombre_producto = TRIM(REGEXP_REPLACE(nombre_producto, ' {2,}', ' '))
WHERE nombre_producto LIKE '%  %';

-- D12: formato de dimensiones "130 - 150" -> "130-150"
UPDATE dim_producto
SET dimensiones = REGEXP_REPLACE(dimensiones, ' *- *', '-')
WHERE dimensiones REGEXP '[0-9] +- *[0-9]|[0-9] *- +[0-9]';

-- D13: un solo catalogo de paises (en español) para clientes y oficinas
UPDATE dim_cliente
SET pais = CASE pais WHEN 'Spain' THEN 'España' WHEN 'USA' THEN 'EEUU' WHEN 'France' THEN 'Francia'
                     WHEN 'United Kingdom' THEN 'Reino Unido' ELSE pais END
WHERE pais IN ('Spain','USA','France','United Kingdom');

UPDATE dim_empleado SET pais_oficina = 'Reino Unido' WHERE pais_oficina = 'Inglaterra';

-- D14: pedidos no entregados que traen fecha de entrega: se conservan y se marcan
UPDATE hechos_ventas h
JOIN staging_jardineria.stg_pedido s ON s.ID_pedido = h.ID_pedido
SET h.observacion_calidad = CONCAT_WS('; ', h.observacion_calidad, 'No entregado con fecha de entrega')
WHERE s.estado <> 'Entregado' AND s.fecha_entrega IS NOT NULL
  AND COALESCE(h.observacion_calidad, '') NOT LIKE '%No entregado con fecha de entrega%';

COMMIT;

SELECT pais, COUNT(*) AS clientes FROM dim_cliente GROUP BY pais ORDER BY clientes DESC;
SELECT pais_oficina, COUNT(*) AS empleados FROM dim_empleado GROUP BY pais_oficina ORDER BY empleados DESC;

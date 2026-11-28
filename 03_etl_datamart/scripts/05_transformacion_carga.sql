-- =====================================================================
-- EA3 - Paso 5: TRANSFORMACION Y CARGA  (staging_jardineria -> dm_jardineria)
-- Aqui ocurre TODA la limpieza (T de ETL): normalizar, deduplicar,
-- enriquecer y rechazar. Los rechazados quedan en etl_rechazados.
-- Orden: dimensiones primero, hechos al final (necesita las llaves subrogadas).
-- =====================================================================
SET NAMES utf8mb4;
SET SESSION cte_max_recursion_depth = 5000;   -- el calendario genera ~1.461 filas
USE staging_jardineria;

-- ---------- Tablas de apoyo/auditoria ----------
DROP TABLE IF EXISTS etl_rechazados;
CREATE TABLE etl_rechazados (
  ID_rechazo    INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
  tabla_origen  VARCHAR(30)  NOT NULL,
  clave_origen  VARCHAR(60)  NOT NULL,
  monto         DECIMAL(17,2) NULL,
  motivo        VARCHAR(120) NOT NULL,
  fecha_rechazo DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

DROP TABLE IF EXISTS etl_map_cliente;
CREATE TABLE etl_map_cliente (          -- ID de origen -> cliente maestro (deduplicacion)
  ID_cliente INT NOT NULL PRIMARY KEY,
  cod_maestro INT NOT NULL
);

DROP TABLE IF EXISTS etl_control_carga;
CREATE TABLE etl_control_carga (
  destino         VARCHAR(30) NOT NULL,
  reg_staging     INT         NOT NULL,
  cargados        INT         NOT NULL,
  rechazados      INT         NOT NULL,
  fusionados      INT         NOT NULL DEFAULT 0,
  monto_staging   DECIMAL(18,2) NULL,
  monto_cargado   DECIMAL(18,2) NULL,
  monto_rechazado DECIMAL(18,2) NULL,
  resultado       VARCHAR(10) NOT NULL DEFAULT '',
  fecha_ejecucion DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Se vacian las tablas del data mart para poder re-ejecutar el ETL
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE dm_jardineria.hechos_ventas;
TRUNCATE TABLE dm_jardineria.dim_tiempo;
TRUNCATE TABLE dm_jardineria.dim_producto;
TRUNCATE TABLE dm_jardineria.dim_cliente;
TRUNCATE TABLE dm_jardineria.dim_empleado;
SET FOREIGN_KEY_CHECKS = 1;

-- =====================================================================
-- 5.1 DIM_TIEMPO  (enriquecimiento: se GENERA el calendario completo
--     desde el 1-ene del primer anio hasta el 31-dic del ultimo anio con pedidos)
-- =====================================================================
INSERT INTO dm_jardineria.dim_tiempo
  (ID_tiempo, fecha, dia, mes, nombre_mes, trimestre, anio, dia_semana, nombre_dia, es_fin_de_semana)
WITH RECURSIVE cal (f) AS (
  SELECT MAKEDATE(YEAR(MIN(fecha_pedido)), 1) FROM stg_pedido
  UNION ALL
  SELECT f + INTERVAL 1 DAY FROM cal
  WHERE f < (SELECT MAKEDATE(YEAR(MAX(fecha_pedido)), 1) + INTERVAL 1 YEAR - INTERVAL 1 DAY FROM stg_pedido)
)
SELECT YEAR(f) * 10000 + MONTH(f) * 100 + DAY(f),
       f, DAY(f), MONTH(f),
       ELT(MONTH(f), 'Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto',
                     'Septiembre','Octubre','Noviembre','Diciembre'),
       QUARTER(f), YEAR(f), WEEKDAY(f) + 1,
       ELT(WEEKDAY(f) + 1, 'Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo'),
       WEEKDAY(f) >= 5
FROM cal;

-- =====================================================================
-- 5.2 DIM_EMPLEADO  (desnormaliza la oficina dentro del empleado)
-- =====================================================================
INSERT INTO dm_jardineria.dim_empleado
  (cod_empleado, nombre_completo, puesto, oficina, ciudad_oficina, pais_oficina)
SELECT e.ID_empleado,
       TRIM(CONCAT_WS(' ', TRIM(e.nombre), TRIM(e.apellido1), NULLIF(TRIM(e.apellido2), ''))),
       COALESCE(NULLIF(TRIM(e.puesto), ''), 'No especificado'),
       o.Descripcion, o.ciudad, o.pais
FROM stg_empleado e
JOIN stg_oficina o ON o.ID_oficina = e.ID_oficina;

-- =====================================================================
-- 5.3 DIM_PRODUCTO  (normaliza categoria, corrige mojibake, evita NULL)
-- =====================================================================
INSERT INTO dm_jardineria.dim_producto
  (codigo_producto, nombre_producto, categoria, descripcion_categoria,
   dimensiones, proveedor, precio_venta, precio_proveedor)
SELECT p.ID_producto,
       TRIM(REPLACE(REPLACE(p.nombre, 'Âª', 'ª'), 'Ã“', 'Ó')),
       c.Desc_Categoria,                                              -- categoria SIEMPRE como nombre
       COALESCE(NULLIF(TRIM(c.descripcion_texto), ''), 'No especificada'),
       COALESCE(NULLIF(TRIM(p.dimensiones), ''), 'No especificado'),
       COALESCE(NULLIF(TRIM(p.proveedor), ''), 'No especificado'),
       p.precio_venta, NULLIF(p.precio_proveedor, 0)      -- 0 = costo desconocido -> NULL
FROM stg_producto p
JOIN stg_categoria_producto c
  ON (p.Categoria REGEXP '^[0-9]+$' AND c.Id_Categoria = CAST(p.Categoria AS UNSIGNED))
  OR (p.Categoria NOT REGEXP '^[0-9]+$' AND c.Desc_Categoria = p.Categoria);

-- =====================================================================
-- 5.4 DIM_CLIENTE  (deduplica: un registro por cliente maestro)
-- =====================================================================
INSERT INTO etl_map_cliente (ID_cliente, cod_maestro)
SELECT ID_cliente,
       MIN(ID_cliente) OVER (PARTITION BY nombre_cliente, nombre_contacto, apellido_contacto, telefono)
FROM stg_cliente;

INSERT INTO dm_jardineria.dim_cliente
  (cod_cliente, cod_clientes_fusionados, nombre_cliente, nombre_contacto, apellido_contacto,
   ciudad, region, pais, codigo_postal, limite_credito)
SELECT c.ID_cliente,
       (SELECT GROUP_CONCAT(m2.ID_cliente ORDER BY m2.ID_cliente) FROM etl_map_cliente m2 WHERE m2.cod_maestro = c.ID_cliente),
       TRIM(c.nombre_cliente),
       COALESCE(NULLIF(TRIM(REPLACE(c.nombre_contacto, 'Ã§', 'ç')), ''), 'No especificado'),
       COALESCE(NULLIF(TRIM(c.apellido_contacto), ''), 'No especificado'),
       TRIM(c.ciudad),
       COALESCE(NULLIF(TRIM(c.region), ''), 'No especificada'),
       COALESCE(NULLIF(TRIM(c.pais), ''), 'No especificado'),
       COALESCE(NULLIF(TRIM(c.codigo_postal), ''), 'No especificado'),
       c.limite_credito
FROM stg_cliente c
JOIN etl_map_cliente m ON m.ID_cliente = c.ID_cliente AND m.cod_maestro = c.ID_cliente;

-- =====================================================================
-- 5.5 RECHAZOS (antes de cargar hechos) - validacion de integridad referencial
-- =====================================================================
INSERT INTO etl_rechazados (tabla_origen, clave_origen, monto, motivo)
SELECT 'pedido', CONCAT('ID_pedido=', p.ID_pedido),
       NULL,   -- el monto se registra en sus lineas (detalle_pedido) para no duplicarlo
       CONCAT('Cliente inexistente (ID_cliente=', p.ID_cliente, ')')
FROM stg_pedido p
WHERE NOT EXISTS (SELECT 1 FROM stg_cliente c WHERE c.ID_cliente = p.ID_cliente);

INSERT INTO etl_rechazados (tabla_origen, clave_origen, monto, motivo)
SELECT 'detalle_pedido', CONCAT('ID_pedido=', d.ID_pedido, ', ID_producto=', d.ID_producto),
       d.cantidad * d.precio_unidad,
       CASE WHEN p.ID_pedido IS NULL THEN 'Pedido inexistente'
            ELSE 'Pedido padre rechazado (cliente inexistente)' END
FROM stg_detalle_pedido d
LEFT JOIN stg_pedido p ON p.ID_pedido = d.ID_pedido
WHERE p.ID_pedido IS NULL
   OR NOT EXISTS (SELECT 1 FROM stg_cliente c WHERE c.ID_cliente = p.ID_cliente);

INSERT INTO etl_rechazados (tabla_origen, clave_origen, monto, motivo)
SELECT 'detalle_pedido', CONCAT('ID_pedido=', d.ID_pedido, ', ID_producto=', d.ID_producto),
       d.cantidad * d.precio_unidad, 'Producto inexistente'
FROM stg_detalle_pedido d
JOIN stg_pedido p ON p.ID_pedido = d.ID_pedido
WHERE EXISTS (SELECT 1 FROM stg_cliente c WHERE c.ID_cliente = p.ID_cliente)
  AND NOT EXISTS (SELECT 1 FROM stg_producto pr WHERE pr.ID_producto = d.ID_producto);

-- =====================================================================
-- 5.6 HECHOS_VENTAS  (grano: una linea de pedido)
--     monto = cantidad x precio_unidad ; costo/margen = ESTIMACION con el
--     precio ACTUAL del proveedor (el origen no guarda el costo historico).
--     Si el precio del proveedor es 0 se considera desconocido (NULL): sin margen.
-- =====================================================================
INSERT INTO dm_jardineria.hechos_ventas
  (ID_tiempo, ID_producto, ID_cliente, ID_empleado, ID_pedido, estado_pedido,
   cantidad_vendida, precio_unitario, costo_unitario,
   monto_venta, monto_costo, margen_bruto, observacion_calidad)
SELECT dt.ID_tiempo, dp.ID_producto, dc.ID_cliente, de.ID_empleado, d.ID_pedido, p.estado,
       d.cantidad, d.precio_unidad, NULLIF(sp.precio_proveedor, 0),
       d.cantidad * d.precio_unidad,
       d.cantidad * NULLIF(sp.precio_proveedor, 0),
       d.cantidad * (d.precio_unidad - NULLIF(sp.precio_proveedor, 0)),
       NULLIF(CONCAT_WS('; ',
         CASE WHEN p.fecha_esperada < p.fecha_pedido THEN 'Fecha esperada anterior al pedido' END,
         CASE WHEN p.fecha_entrega IS NOT NULL AND p.fecha_entrega < p.fecha_pedido THEN 'Entrega anterior al pedido' END,
         CASE WHEN p.estado = 'Entregado' AND p.fecha_entrega IS NULL THEN 'Entregado sin fecha de entrega' END), '')
FROM stg_detalle_pedido d
JOIN stg_pedido   p   ON p.ID_pedido = d.ID_pedido
JOIN etl_map_cliente m ON m.ID_cliente = p.ID_cliente
JOIN stg_cliente  sc  ON sc.ID_cliente = m.cod_maestro
JOIN stg_producto sp  ON sp.ID_producto = d.ID_producto
JOIN dm_jardineria.dim_tiempo   dt ON dt.fecha = p.fecha_pedido
JOIN dm_jardineria.dim_producto dp ON dp.codigo_producto = d.ID_producto
JOIN dm_jardineria.dim_cliente  dc ON dc.cod_cliente = m.cod_maestro
JOIN dm_jardineria.dim_empleado de ON de.cod_empleado = sc.ID_empleado_rep_ventas;

-- =====================================================================
-- 5.7 CONTROL DE CARGA:  staging = cargados + rechazados (+ fusionados)
-- =====================================================================
INSERT INTO etl_control_carga (destino, reg_staging, cargados, rechazados, fusionados)
SELECT 'dim_tiempo (generada)', 0, (SELECT COUNT(*) FROM dm_jardineria.dim_tiempo), 0, 0;
INSERT INTO etl_control_carga (destino, reg_staging, cargados, rechazados, fusionados)
SELECT 'dim_empleado', (SELECT COUNT(*) FROM stg_empleado), (SELECT COUNT(*) FROM dm_jardineria.dim_empleado), 0, 0;
INSERT INTO etl_control_carga (destino, reg_staging, cargados, rechazados, fusionados)
SELECT 'dim_producto', (SELECT COUNT(*) FROM stg_producto), (SELECT COUNT(*) FROM dm_jardineria.dim_producto), 0, 0;
INSERT INTO etl_control_carga (destino, reg_staging, cargados, rechazados, fusionados)
SELECT 'dim_cliente', (SELECT COUNT(*) FROM stg_cliente), (SELECT COUNT(*) FROM dm_jardineria.dim_cliente), 0,
       (SELECT COUNT(*) FROM etl_map_cliente WHERE ID_cliente <> cod_maestro);
INSERT INTO etl_control_carga (destino, reg_staging, cargados, rechazados, fusionados)
SELECT 'hechos_ventas (lineas)', (SELECT COUNT(*) FROM stg_detalle_pedido),
       (SELECT COUNT(*) FROM dm_jardineria.hechos_ventas),
       (SELECT COUNT(*) FROM etl_rechazados WHERE tabla_origen = 'detalle_pedido'), 0;

UPDATE etl_control_carga SET
  monto_staging   = (SELECT SUM(cantidad * precio_unidad) FROM stg_detalle_pedido),
  monto_cargado   = (SELECT SUM(monto_venta) FROM dm_jardineria.hechos_ventas),
  monto_rechazado = (SELECT COALESCE(SUM(monto), 0) FROM etl_rechazados WHERE tabla_origen = 'detalle_pedido')
WHERE destino LIKE 'hechos_ventas%';

UPDATE etl_control_carga
SET resultado = CASE
  WHEN destino LIKE 'dim_tiempo%' THEN 'GENERADA'
  WHEN destino LIKE 'hechos_ventas%'
       THEN IF(reg_staging = cargados + rechazados AND monto_staging = monto_cargado + monto_rechazado, 'CUADRA', 'NO CUADRA')
  ELSE IF(reg_staging = cargados + rechazados + fusionados, 'CUADRA', 'NO CUADRA') END;

SELECT destino, reg_staging, cargados, rechazados, fusionados, resultado FROM etl_control_carga;
SELECT destino, monto_staging, monto_cargado, monto_rechazado FROM etl_control_carga WHERE destino LIKE 'hechos%';
SELECT tabla_origen, motivo, COUNT(*) AS registros, SUM(monto) AS monto
FROM etl_rechazados GROUP BY tabla_origen, motivo ORDER BY tabla_origen, motivo;

SET NAMES utf8mb4;

DROP DATABASE IF EXISTS staging_jardineria;
CREATE DATABASE staging_jardineria CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE staging_jardineria;

CREATE TABLE stg_oficina (
  ID_oficina   INT         NOT NULL,
  descripcion  VARCHAR(10) NOT NULL,
  ciudad       VARCHAR(30) NOT NULL,
  pais         VARCHAR(50) NOT NULL,
  region       VARCHAR(50) NULL,
  fecha_carga  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_oficina)
);

CREATE TABLE stg_empleado (
  ID_empleado  INT          NOT NULL,
  nombre       VARCHAR(50)  NOT NULL,
  apellido1    VARCHAR(50)  NOT NULL,
  apellido2    VARCHAR(50)  NULL,
  nombre_completo VARCHAR(152) NOT NULL,
  puesto       VARCHAR(50)  NULL,
  ID_oficina   INT          NOT NULL,
  fecha_carga  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_empleado),
  CONSTRAINT fk_stg_emp_oficina FOREIGN KEY (ID_oficina) REFERENCES stg_oficina (ID_oficina)
);

CREATE TABLE stg_categoria_producto (
  ID_categoria      INT          NOT NULL,
  desc_categoria    VARCHAR(50)  NOT NULL,
  descripcion_texto VARCHAR(100) NULL,
  fecha_carga       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_categoria)
);

CREATE TABLE stg_producto (
  ID_producto      VARCHAR(15)   NOT NULL,
  nombre           VARCHAR(70)   NOT NULL,
  ID_categoria     INT           NOT NULL,
  categoria_origen VARCHAR(50)   NOT NULL,
  dimensiones      VARCHAR(25)   NULL,
  proveedor        VARCHAR(50)   NULL,
  precio_venta     DECIMAL(15,2) NOT NULL,
  precio_proveedor DECIMAL(15,2) NULL,
  fecha_carga      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_producto),
  CONSTRAINT fk_stg_prod_cat FOREIGN KEY (ID_categoria) REFERENCES stg_categoria_producto (ID_categoria)
);

CREATE TABLE stg_cliente (
  ID_cliente             INT           NOT NULL,
  nombre_cliente         VARCHAR(50)   NOT NULL,
  nombre_contacto        VARCHAR(30)   NULL,
  apellido_contacto      VARCHAR(30)   NULL,
  ciudad                 VARCHAR(50)   NOT NULL,
  region                 VARCHAR(50)   NULL,
  pais                   VARCHAR(50)   NULL,
  codigo_postal          VARCHAR(10)   NULL,
  limite_credito         DECIMAL(15,2) NULL,
  ID_empleado_rep_ventas INT           NULL,
  ID_cliente_maestro     INT           NOT NULL,
  fecha_carga            DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_cliente),
  CONSTRAINT fk_stg_cli_emp FOREIGN KEY (ID_empleado_rep_ventas) REFERENCES stg_empleado (ID_empleado)
);

CREATE TABLE stg_pedido (
  ID_pedido           INT         NOT NULL,
  ID_cliente          INT         NOT NULL,
  fecha_pedido        DATE        NOT NULL,
  fecha_esperada      DATE        NOT NULL,
  fecha_entrega       DATE        NULL,
  estado              VARCHAR(15) NOT NULL,
  observacion_calidad VARCHAR(100) NULL,
  fecha_carga         DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_pedido),
  CONSTRAINT fk_stg_ped_cli FOREIGN KEY (ID_cliente) REFERENCES stg_cliente (ID_cliente)
);

CREATE TABLE stg_detalle_pedido (
  ID_pedido     INT           NOT NULL,
  ID_producto   VARCHAR(15)   NOT NULL,
  cantidad      INT           NOT NULL,
  precio_unidad DECIMAL(15,2) NOT NULL,
  numero_linea  SMALLINT      NOT NULL,
  monto_linea   DECIMAL(17,2) NOT NULL,
  fecha_carga   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_pedido, ID_producto),
  CONSTRAINT fk_stg_det_ped  FOREIGN KEY (ID_pedido)   REFERENCES stg_pedido (ID_pedido),
  CONSTRAINT fk_stg_det_prod FOREIGN KEY (ID_producto) REFERENCES stg_producto (ID_producto)
);

CREATE TABLE stg_rechazados (
  ID_rechazo    INT          NOT NULL AUTO_INCREMENT,
  tabla_origen  VARCHAR(30)  NOT NULL,
  clave_origen  VARCHAR(60)  NOT NULL,
  motivo        VARCHAR(120) NOT NULL,
  fecha_rechazo DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_rechazo)
);

CREATE TABLE stg_control_carga (
  ID_control          INT         NOT NULL AUTO_INCREMENT,
  tabla_destino       VARCHAR(30) NOT NULL,
  registros_origen    INT         NOT NULL,
  registros_cargados  INT         NOT NULL,
  registros_rechazados INT        NOT NULL,
  cuadra              VARCHAR(2)  NOT NULL,
  fecha_ejecucion     DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (ID_control)
);

INSERT INTO stg_oficina (ID_oficina, descripcion, ciudad, pais, region)
SELECT ID_oficina, Descripcion, ciudad, pais, NULLIF(TRIM(region), '')
FROM jardineria.oficina;

INSERT INTO stg_empleado (ID_empleado, nombre, apellido1, apellido2, nombre_completo, puesto, ID_oficina)
SELECT ID_empleado, TRIM(nombre), TRIM(apellido1), NULLIF(TRIM(apellido2), ''),
       TRIM(CONCAT_WS(' ', nombre, apellido1, NULLIF(TRIM(apellido2), ''))),
       puesto, ID_oficina
FROM jardineria.empleado;

INSERT INTO stg_categoria_producto (ID_categoria, desc_categoria, descripcion_texto)
SELECT Id_Categoria, Desc_Categoria, descripcion_texto
FROM jardineria.Categoria_producto;

INSERT INTO stg_producto (ID_producto, nombre, ID_categoria, categoria_origen, dimensiones,
                          proveedor, precio_venta, precio_proveedor)
SELECT p.ID_producto,

       TRIM(REPLACE(REPLACE(p.nombre, 'Âª', 'ª'), 'Ã“', 'Ó')),
       CASE WHEN p.Categoria REGEXP '^[0-9]+$' THEN CAST(p.Categoria AS UNSIGNED) ELSE c.Id_Categoria END,
       p.Categoria,
       NULLIF(TRIM(p.dimensiones), ''),
       p.proveedor, p.precio_venta, p.precio_proveedor
FROM jardineria.producto p
LEFT JOIN jardineria.Categoria_producto c ON c.Desc_Categoria = p.Categoria;

INSERT INTO stg_cliente (ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, ciudad, region,
                         pais, codigo_postal, limite_credito, ID_empleado_rep_ventas, ID_cliente_maestro)
SELECT ID_cliente, TRIM(nombre_cliente),
       NULLIF(TRIM(REPLACE(nombre_contacto, 'Ã§', 'ç')), ''),
       NULLIF(TRIM(apellido_contacto), ''),
       TRIM(ciudad), NULLIF(TRIM(region), ''), NULLIF(TRIM(pais), ''), NULLIF(TRIM(codigo_postal), ''),
       limite_credito, ID_empleado_rep_ventas,
       MIN(ID_cliente) OVER (PARTITION BY nombre_cliente, nombre_contacto, apellido_contacto, telefono)
FROM jardineria.cliente;

INSERT INTO stg_rechazados (tabla_origen, clave_origen, motivo)
SELECT 'pedido', CONCAT('ID_pedido=', p.ID_pedido), CONCAT('Cliente inexistente en origen (ID_cliente=', p.ID_cliente, ')')
FROM jardineria.pedido p
WHERE NOT EXISTS (SELECT 1 FROM jardineria.cliente c WHERE c.ID_cliente = p.ID_cliente);

INSERT INTO stg_pedido (ID_pedido, ID_cliente, fecha_pedido, fecha_esperada, fecha_entrega, estado, observacion_calidad)
SELECT p.ID_pedido, p.ID_cliente, p.fecha_pedido, p.fecha_esperada, p.fecha_entrega, p.estado,
       CASE
         WHEN p.fecha_esperada < p.fecha_pedido
           THEN 'Fecha esperada anterior a la fecha del pedido'
         WHEN p.fecha_entrega IS NOT NULL AND p.fecha_entrega < p.fecha_pedido
           THEN 'Fecha de entrega anterior a la fecha del pedido'
         WHEN p.estado = 'Entregado' AND p.fecha_entrega IS NULL
           THEN 'Pedido entregado sin fecha de entrega'
       END
FROM jardineria.pedido p
WHERE EXISTS (SELECT 1 FROM jardineria.cliente c WHERE c.ID_cliente = p.ID_cliente);

INSERT INTO stg_rechazados (tabla_origen, clave_origen, motivo)
SELECT 'detalle_pedido', CONCAT('ID_pedido=', d.ID_pedido, ', ID_producto=', d.ID_producto),
       CASE WHEN p.ID_pedido IS NULL THEN 'Pedido inexistente en origen'
            ELSE 'Pedido padre rechazado (cliente inexistente)' END
FROM jardineria.detalle_pedido d
LEFT JOIN jardineria.pedido p ON p.ID_pedido = d.ID_pedido
WHERE p.ID_pedido IS NULL
   OR NOT EXISTS (SELECT 1 FROM jardineria.cliente c WHERE c.ID_cliente = p.ID_cliente);

INSERT INTO stg_detalle_pedido (ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea, monto_linea)
SELECT d.ID_pedido, d.ID_producto, d.cantidad, d.precio_unidad, d.numero_linea, d.cantidad * d.precio_unidad
FROM jardineria.detalle_pedido d
WHERE EXISTS (SELECT 1 FROM stg_pedido sp WHERE sp.ID_pedido = d.ID_pedido);

INSERT INTO stg_control_carga (tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra)
SELECT 'stg_oficina', (SELECT COUNT(*) FROM jardineria.oficina), (SELECT COUNT(*) FROM stg_oficina), 0, 'SI';
INSERT INTO stg_control_carga (tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra)
SELECT 'stg_empleado', (SELECT COUNT(*) FROM jardineria.empleado), (SELECT COUNT(*) FROM stg_empleado), 0, 'SI';
INSERT INTO stg_control_carga (tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra)
SELECT 'stg_categoria_producto', (SELECT COUNT(*) FROM jardineria.Categoria_producto), (SELECT COUNT(*) FROM stg_categoria_producto), 0, 'SI';
INSERT INTO stg_control_carga (tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra)
SELECT 'stg_producto', (SELECT COUNT(*) FROM jardineria.producto), (SELECT COUNT(*) FROM stg_producto), 0, 'SI';
INSERT INTO stg_control_carga (tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra)
SELECT 'stg_cliente', (SELECT COUNT(*) FROM jardineria.cliente), (SELECT COUNT(*) FROM stg_cliente), 0, 'SI';
INSERT INTO stg_control_carga (tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra)
SELECT 'stg_pedido', (SELECT COUNT(*) FROM jardineria.pedido), (SELECT COUNT(*) FROM stg_pedido),
       (SELECT COUNT(*) FROM stg_rechazados WHERE tabla_origen = 'pedido'), 'SI';
INSERT INTO stg_control_carga (tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra)
SELECT 'stg_detalle_pedido', (SELECT COUNT(*) FROM jardineria.detalle_pedido), (SELECT COUNT(*) FROM stg_detalle_pedido),
       (SELECT COUNT(*) FROM stg_rechazados WHERE tabla_origen = 'detalle_pedido'), 'SI';

UPDATE stg_control_carga
SET cuadra = IF(registros_origen = registros_cargados + registros_rechazados, 'SI', 'NO');

SELECT tabla_destino, registros_origen, registros_cargados, registros_rechazados, cuadra
FROM stg_control_carga ORDER BY ID_control;

SELECT tabla_origen, motivo, COUNT(*) AS registros
FROM stg_rechazados GROUP BY tabla_origen, motivo ORDER BY tabla_origen, motivo;

SELECT 'stg_empleado sin oficina' AS regla, COUNT(*) AS violaciones
FROM stg_empleado e LEFT JOIN stg_oficina o ON o.ID_oficina = e.ID_oficina WHERE o.ID_oficina IS NULL
UNION ALL
SELECT 'stg_producto sin categoria', COUNT(*)
FROM stg_producto p LEFT JOIN stg_categoria_producto c ON c.ID_categoria = p.ID_categoria WHERE c.ID_categoria IS NULL
UNION ALL
SELECT 'stg_cliente sin representante', COUNT(*)
FROM stg_cliente c LEFT JOIN stg_empleado e ON e.ID_empleado = c.ID_empleado_rep_ventas
WHERE c.ID_empleado_rep_ventas IS NOT NULL AND e.ID_empleado IS NULL
UNION ALL
SELECT 'stg_pedido sin cliente', COUNT(*)
FROM stg_pedido p LEFT JOIN stg_cliente c ON c.ID_cliente = p.ID_cliente WHERE c.ID_cliente IS NULL
UNION ALL
SELECT 'stg_detalle sin pedido', COUNT(*)
FROM stg_detalle_pedido d LEFT JOIN stg_pedido p ON p.ID_pedido = d.ID_pedido WHERE p.ID_pedido IS NULL
UNION ALL
SELECT 'stg_detalle sin producto', COUNT(*)
FROM stg_detalle_pedido d LEFT JOIN stg_producto p ON p.ID_producto = d.ID_producto WHERE p.ID_producto IS NULL;

SELECT c.desc_categoria, COUNT(*) AS productos
FROM stg_producto p JOIN stg_categoria_producto c ON c.ID_categoria = p.ID_categoria
GROUP BY c.desc_categoria ORDER BY productos DESC;
SELECT SUM(apellido2 = '') AS apellido2_vacios, SUM(apellido2 IS NULL) AS apellido2_null FROM stg_empleado;
SELECT SUM(dimensiones = '') AS dimensiones_vacias, SUM(dimensiones IS NULL) AS dimensiones_null FROM stg_producto;
SELECT ID_cliente, nombre_cliente, ID_cliente_maestro FROM stg_cliente WHERE ID_cliente <> ID_cliente_maestro;

SELECT (SELECT COUNT(*) FROM stg_producto WHERE nombre REGEXP 'Ã|Â')
     + (SELECT COUNT(*) FROM stg_cliente  WHERE nombre_contacto REGEXP 'Ã|Â') AS registros_con_mojibake;
SELECT ID_producto, nombre FROM stg_producto WHERE ID_producto IN ('FR-17', 'OR-144');
SELECT ID_cliente, nombre_contacto FROM stg_cliente WHERE ID_cliente = 31;

SELECT ID_pedido, estado, fecha_pedido, fecha_esperada, fecha_entrega, observacion_calidad
FROM stg_pedido WHERE observacion_calidad IS NOT NULL ORDER BY ID_pedido;

SELECT (SELECT SUM(cantidad * precio_unidad) FROM jardineria.detalle_pedido)                       AS monto_origen,
       (SELECT SUM(monto_linea) FROM stg_detalle_pedido)                                           AS monto_cargado,
       (SELECT SUM(d.cantidad * d.precio_unidad) FROM jardineria.detalle_pedido d
         WHERE NOT EXISTS (SELECT 1 FROM stg_pedido p WHERE p.ID_pedido = d.ID_pedido))            AS monto_rechazado;
SELECT (SELECT SUM(cantidad) FROM jardineria.detalle_pedido) AS unidades_origen,
       (SELECT SUM(cantidad) FROM stg_detalle_pedido)        AS unidades_cargadas;

SELECT p.nombre, SUM(d.cantidad) AS unidades_vendidas
FROM stg_detalle_pedido d JOIN stg_producto p ON p.ID_producto = d.ID_producto
GROUP BY p.ID_producto, p.nombre ORDER BY unidades_vendidas DESC LIMIT 5;
SELECT c.desc_categoria, COUNT(*) AS total_productos
FROM stg_producto p JOIN stg_categoria_producto c ON c.ID_categoria = p.ID_categoria
GROUP BY c.desc_categoria ORDER BY total_productos DESC;
SELECT YEAR(pe.fecha_pedido) AS anio, SUM(d.monto_linea) AS ventas
FROM stg_detalle_pedido d JOIN stg_pedido pe ON pe.ID_pedido = d.ID_pedido
GROUP BY YEAR(pe.fecha_pedido) ORDER BY ventas DESC;

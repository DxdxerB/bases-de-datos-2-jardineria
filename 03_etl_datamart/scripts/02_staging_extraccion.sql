-- =====================================================================
-- EA3 - Paso 2: EXTRACCION  (jardineria  ->  staging_jardineria)
-- Staging = copia fiel del origen. NO tiene PK, FK ni restricciones
-- NOT NULL y NO limpia ni rechaza datos: toda la limpieza ocurre
-- despues, en la transformacion (script 05).
-- Motor: MySQL 8.4
-- =====================================================================
SET NAMES utf8mb4;

DROP DATABASE IF EXISTS staging_jardineria;
CREATE DATABASE staging_jardineria CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE staging_jardineria;

-- ---------- Tablas de staging (misma estructura del origen, sin llaves) ----------
CREATE TABLE stg_oficina (
  ID_oficina   INT,
  Descripcion  VARCHAR(10),
  ciudad       VARCHAR(30),
  pais         VARCHAR(50),
  region       VARCHAR(50),
  fecha_carga  DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE stg_empleado (
  ID_empleado  INT,
  nombre       VARCHAR(50),
  apellido1    VARCHAR(50),
  apellido2    VARCHAR(50),
  puesto       VARCHAR(50),
  ID_oficina   INT,
  fecha_carga  DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE stg_categoria_producto (
  Id_Categoria      INT,
  Desc_Categoria    VARCHAR(50),
  descripcion_texto TEXT,
  fecha_carga       DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE stg_producto (
  ID_producto      VARCHAR(15),
  nombre           VARCHAR(70),
  Categoria        VARCHAR(50),
  dimensiones      VARCHAR(25),
  proveedor        VARCHAR(50),
  precio_venta     DECIMAL(15,2),
  precio_proveedor DECIMAL(15,2),
  fecha_carga      DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE stg_cliente (
  ID_cliente             INT,
  nombre_cliente         VARCHAR(50),
  nombre_contacto        VARCHAR(30),
  apellido_contacto      VARCHAR(30),
  telefono               VARCHAR(15),   -- se trae solo para detectar clientes duplicados
  ciudad                 VARCHAR(50),
  region                 VARCHAR(50),
  pais                   VARCHAR(50),
  codigo_postal          VARCHAR(10),
  ID_empleado_rep_ventas INT,
  limite_credito         DECIMAL(15,2),
  fecha_carga            DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE stg_pedido (
  ID_pedido      INT,
  fecha_pedido   DATE,
  fecha_esperada DATE,
  fecha_entrega  DATE,
  estado         VARCHAR(15),
  ID_cliente     INT,
  fecha_carga    DATETIME DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE stg_detalle_pedido (
  ID_pedido     INT,
  ID_producto   VARCHAR(15),
  cantidad      INT,
  precio_unidad DECIMAL(15,2),
  numero_linea  SMALLINT,
  fecha_carga   DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- ---------- Tablas de auditoria del ETL (viven junto a staging) ----------
CREATE TABLE etl_control_extraccion (
  tabla           VARCHAR(30) NOT NULL,
  reg_origen      INT         NOT NULL,
  reg_staging     INT         NOT NULL,
  suma_origen     DECIMAL(18,2) NULL,   -- total de control (monto o suma de IDs)
  suma_staging    DECIMAL(18,2) NULL,
  resultado       VARCHAR(10) NOT NULL,
  fecha_ejecucion DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------- Extraccion: INSERT ... SELECT sin modificar los valores ----------
INSERT INTO stg_oficina (ID_oficina, Descripcion, ciudad, pais, region)
SELECT ID_oficina, Descripcion, ciudad, pais, region FROM jardineria.oficina;

INSERT INTO stg_empleado (ID_empleado, nombre, apellido1, apellido2, puesto, ID_oficina)
SELECT ID_empleado, nombre, apellido1, apellido2, puesto, ID_oficina FROM jardineria.empleado;

INSERT INTO stg_categoria_producto (Id_Categoria, Desc_Categoria, descripcion_texto)
SELECT Id_Categoria, Desc_Categoria, descripcion_texto FROM jardineria.Categoria_producto;

INSERT INTO stg_producto (ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor)
SELECT ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor
FROM jardineria.producto;

INSERT INTO stg_cliente (ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono,
                         ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito)
SELECT ID_cliente, nombre_cliente, nombre_contacto, apellido_contacto, telefono,
       ciudad, region, pais, codigo_postal, ID_empleado_rep_ventas, limite_credito
FROM jardineria.cliente;

INSERT INTO stg_pedido (ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, ID_cliente)
SELECT ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, ID_cliente FROM jardineria.pedido;

INSERT INTO stg_detalle_pedido (ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea)
SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea FROM jardineria.detalle_pedido;

-- ---------- Control de la extraccion: origen = staging (conteo y total) ----------
INSERT INTO etl_control_extraccion (tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado)
SELECT 'oficina', (SELECT COUNT(*) FROM jardineria.oficina), (SELECT COUNT(*) FROM stg_oficina),
       (SELECT SUM(ID_oficina) FROM jardineria.oficina), (SELECT SUM(ID_oficina) FROM stg_oficina), '';
INSERT INTO etl_control_extraccion (tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado)
SELECT 'empleado', (SELECT COUNT(*) FROM jardineria.empleado), (SELECT COUNT(*) FROM stg_empleado),
       (SELECT SUM(ID_empleado) FROM jardineria.empleado), (SELECT SUM(ID_empleado) FROM stg_empleado), '';
INSERT INTO etl_control_extraccion (tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado)
SELECT 'categoria_producto', (SELECT COUNT(*) FROM jardineria.Categoria_producto), (SELECT COUNT(*) FROM stg_categoria_producto),
       (SELECT SUM(Id_Categoria) FROM jardineria.Categoria_producto), (SELECT SUM(Id_Categoria) FROM stg_categoria_producto), '';
INSERT INTO etl_control_extraccion (tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado)
SELECT 'producto', (SELECT COUNT(*) FROM jardineria.producto), (SELECT COUNT(*) FROM stg_producto),
       (SELECT SUM(precio_venta) FROM jardineria.producto), (SELECT SUM(precio_venta) FROM stg_producto), '';
INSERT INTO etl_control_extraccion (tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado)
SELECT 'cliente', (SELECT COUNT(*) FROM jardineria.cliente), (SELECT COUNT(*) FROM stg_cliente),
       (SELECT SUM(limite_credito) FROM jardineria.cliente), (SELECT SUM(limite_credito) FROM stg_cliente), '';
INSERT INTO etl_control_extraccion (tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado)
SELECT 'pedido', (SELECT COUNT(*) FROM jardineria.pedido), (SELECT COUNT(*) FROM stg_pedido),
       (SELECT SUM(ID_pedido) FROM jardineria.pedido), (SELECT SUM(ID_pedido) FROM stg_pedido), '';
INSERT INTO etl_control_extraccion (tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado)
SELECT 'detalle_pedido', (SELECT COUNT(*) FROM jardineria.detalle_pedido), (SELECT COUNT(*) FROM stg_detalle_pedido),
       (SELECT SUM(cantidad * precio_unidad) FROM jardineria.detalle_pedido),
       (SELECT SUM(cantidad * precio_unidad) FROM stg_detalle_pedido), '';

UPDATE etl_control_extraccion
SET resultado = IF(reg_origen = reg_staging AND COALESCE(suma_origen,0) = COALESCE(suma_staging,0), 'CUADRA', 'NO CUADRA');

SELECT tabla, reg_origen, reg_staging, suma_origen, suma_staging, resultado
FROM etl_control_extraccion ORDER BY tabla;

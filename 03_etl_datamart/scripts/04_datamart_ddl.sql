-- =====================================================================
-- EA3 - Paso 4: CREACION DEL DATA MART  (modelo estrella de la EA1)
-- 4 dimensiones + 1 tabla de hechos (grano: una linea de pedido).
-- Llaves subrogadas (AUTO_INCREMENT) y llave natural del origen en cada dimension.
-- Dimensiones desnormalizadas y hechos aditivos (medidas que se pueden sumar).
-- =====================================================================
SET NAMES utf8mb4;

DROP DATABASE IF EXISTS dm_jardineria;
CREATE DATABASE dm_jardineria CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE dm_jardineria;

CREATE TABLE dim_tiempo (
  ID_tiempo     INT          NOT NULL,            -- AAAAMMDD (clave inteligente solo para tiempo)
  fecha         DATE         NOT NULL,
  dia           TINYINT      NOT NULL,
  mes           TINYINT      NOT NULL,
  nombre_mes    VARCHAR(20)  NOT NULL,
  trimestre     TINYINT      NOT NULL,
  anio          SMALLINT     NOT NULL,
  dia_semana    TINYINT      NOT NULL,            -- 1 = lunes ... 7 = domingo
  nombre_dia    VARCHAR(20)  NOT NULL,
  es_fin_de_semana BOOLEAN   NOT NULL,
  PRIMARY KEY (ID_tiempo),
  UNIQUE KEY uq_dim_tiempo_fecha (fecha)
);

CREATE TABLE dim_producto (
  ID_producto        INT          NOT NULL AUTO_INCREMENT,
  codigo_producto    VARCHAR(15)  NOT NULL,       -- llave natural (origen)
  nombre_producto    VARCHAR(70)  NOT NULL,
  categoria          VARCHAR(50)  NOT NULL,
  descripcion_categoria VARCHAR(500) NOT NULL,
  dimensiones        VARCHAR(25)  NOT NULL,
  proveedor          VARCHAR(50)  NOT NULL,
  precio_venta       DECIMAL(15,2) NOT NULL,
  precio_proveedor   DECIMAL(15,2) NULL,
  PRIMARY KEY (ID_producto),
  UNIQUE KEY uq_dim_producto_codigo (codigo_producto)
);

CREATE TABLE dim_cliente (
  ID_cliente         INT          NOT NULL AUTO_INCREMENT,
  cod_cliente        INT          NOT NULL,       -- llave natural (cliente maestro)
  cod_clientes_fusionados VARCHAR(30) NOT NULL,   -- IDs de origen que representa (p. ej. '5,11')
  nombre_cliente     VARCHAR(50)  NOT NULL,
  nombre_contacto    VARCHAR(30)  NOT NULL,
  apellido_contacto  VARCHAR(30)  NOT NULL,
  ciudad             VARCHAR(50)  NOT NULL,
  region             VARCHAR(50)  NOT NULL,
  pais               VARCHAR(50)  NOT NULL,
  codigo_postal      VARCHAR(10)  NOT NULL,
  limite_credito     DECIMAL(15,2) NULL,
  PRIMARY KEY (ID_cliente),
  UNIQUE KEY uq_dim_cliente_cod (cod_cliente)
);

CREATE TABLE dim_empleado (
  ID_empleado    INT          NOT NULL AUTO_INCREMENT,
  cod_empleado   INT          NOT NULL,           -- llave natural (origen)
  nombre_completo VARCHAR(152) NOT NULL,
  puesto         VARCHAR(50)  NOT NULL,
  oficina        VARCHAR(10)  NOT NULL,
  ciudad_oficina VARCHAR(30)  NOT NULL,
  pais_oficina   VARCHAR(50)  NOT NULL,
  PRIMARY KEY (ID_empleado),
  UNIQUE KEY uq_dim_empleado_cod (cod_empleado)
);

CREATE TABLE hechos_ventas (
  ID_venta        INT           NOT NULL AUTO_INCREMENT,
  ID_tiempo       INT           NOT NULL,
  ID_producto     INT           NOT NULL,
  ID_cliente      INT           NOT NULL,
  ID_empleado     INT           NOT NULL,
  ID_pedido       INT           NOT NULL,         -- dimension degenerada
  estado_pedido   VARCHAR(15)   NOT NULL,         -- Entregado / Pendiente / Rechazado
  cantidad_vendida INT          NOT NULL,
  precio_unitario DECIMAL(15,2) NOT NULL,
  costo_unitario  DECIMAL(15,2) NULL,             -- ESTIMADO: precio ACTUAL del proveedor
  monto_venta     DECIMAL(17,2) NOT NULL,
  monto_costo     DECIMAL(17,2) NULL,             -- ESTIMADO
  margen_bruto    DECIMAL(17,2) NULL,             -- ESTIMADO = monto_venta - monto_costo
  observacion_calidad VARCHAR(100) NULL,
  PRIMARY KEY (ID_venta),
  UNIQUE KEY uq_hechos_grano (ID_pedido, ID_producto),
  KEY ix_hv_tiempo (ID_tiempo),
  KEY ix_hv_cliente (ID_cliente),
  KEY ix_hv_empleado (ID_empleado),
  CONSTRAINT fk_hv_tiempo   FOREIGN KEY (ID_tiempo)   REFERENCES dim_tiempo (ID_tiempo),
  CONSTRAINT fk_hv_producto FOREIGN KEY (ID_producto) REFERENCES dim_producto (ID_producto),
  CONSTRAINT fk_hv_cliente  FOREIGN KEY (ID_cliente)  REFERENCES dim_cliente (ID_cliente),
  CONSTRAINT fk_hv_empleado FOREIGN KEY (ID_empleado) REFERENCES dim_empleado (ID_empleado)
);

-- Vista de ventas efectivas (excluye pedidos rechazados por el cliente)
CREATE OR REPLACE VIEW vw_ventas_efectivas AS
SELECT * FROM hechos_ventas WHERE estado_pedido <> 'Rechazado';

SHOW TABLES;

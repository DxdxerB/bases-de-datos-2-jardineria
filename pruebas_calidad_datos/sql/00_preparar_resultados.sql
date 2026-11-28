-- =====================================================================
-- Pruebas de calidad de datos - Paso 0: tabla donde queda cada resultado
-- =====================================================================
SET NAMES utf8mb4;
DROP DATABASE IF EXISTS dq_jardineria;
CREATE DATABASE dq_jardineria CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

CREATE TABLE dq_jardineria.resultados (
  codigo      VARCHAR(4)   NOT NULL,
  fase        VARCHAR(8)   NOT NULL,   -- PERFIL / FIEL / ANTES / DESPUES
  capa        VARCHAR(10)  NOT NULL,   -- origen / staging / datamart
  dimension   VARCHAR(14)  NOT NULL,   -- completitud, unicidad, integridad, validez, consistencia, exactitud
  prueba      VARCHAR(90)  NOT NULL,
  hallazgos   INT          NOT NULL,   -- registros que incumplen (0 = limpio)
  tratamiento VARCHAR(140) NOT NULL,
  estado      VARCHAR(10)  NOT NULL DEFAULT '',
  PRIMARY KEY (codigo, fase)
);

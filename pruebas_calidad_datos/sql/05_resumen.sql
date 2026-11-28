-- =====================================================================
-- Paso 5: RESUMEN de todas las pruebas
-- =====================================================================
SET NAMES utf8mb4;
USE dq_jardineria;

SELECT capa, fase, COUNT(*) AS pruebas,
       SUM(estado IN ('APRUEBA','OK')) AS sin_hallazgos,
       SUM(estado IN ('FALLA','ANOMALIA')) AS con_hallazgos
FROM resultados
GROUP BY capa, fase
ORDER BY FIELD(capa,'origen','staging','datamart'), FIELD(fase,'PERFIL','FIEL','ANTES','DESPUES');

-- Anomalias del data mart: antes y despues de corregir
SELECT a.codigo, a.prueba, a.hallazgos AS antes, d.hallazgos AS despues, d.estado, a.tratamiento
FROM resultados a
JOIN resultados d ON d.codigo = a.codigo AND d.fase = 'DESPUES'
WHERE a.fase = 'ANTES' AND a.estado = 'FALLA'
ORDER BY a.codigo;

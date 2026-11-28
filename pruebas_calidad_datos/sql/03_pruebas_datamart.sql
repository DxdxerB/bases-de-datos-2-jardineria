-- =====================================================================
-- Paso 3: PRUEBAS DEL DATA MART (dm_jardineria). Solo lee el data mart.
-- Se ejecuta dos veces: SET @fase='ANTES' (detecta) y, despues de las
-- correcciones del paso 4, SET @fase='DESPUES' (verifica).
-- =====================================================================
SET NAMES utf8mb4;
USE dm_jardineria;
SET @fase = COALESCE(@fase, 'DESPUES');
DELETE FROM dq_jardineria.resultados WHERE capa = 'datamart' AND fase = @fase;

INSERT INTO dq_jardineria.resultados (codigo, fase, capa, dimension, prueba, hallazgos, tratamiento)
SELECT 'D01',@fase,'datamart','completitud','Dimensiones sin textos vacios',
       (SELECT COUNT(*) FROM dim_producto WHERE TRIM(nombre_producto)='' OR TRIM(categoria)='' OR TRIM(dimensiones)='' OR TRIM(proveedor)='')
     + (SELECT COUNT(*) FROM dim_cliente WHERE TRIM(nombre_cliente)='' OR TRIM(ciudad)='' OR TRIM(region)='' OR TRIM(pais)='')
     + (SELECT COUNT(*) FROM dim_empleado WHERE TRIM(nombre_completo)='' OR TRIM(puesto)='' OR TRIM(ciudad_oficina)='' OR TRIM(pais_oficina)=''),
       'Reemplazar por "No especificado"'
UNION ALL SELECT 'D02',@fase,'datamart','completitud','Costo NULL solo si el proveedor no tiene precio',
       (SELECT COUNT(*) FROM hechos_ventas h JOIN dim_producto p ON p.ID_producto=h.ID_producto
         WHERE (h.monto_costo IS NULL) <> (p.precio_proveedor IS NULL)), 'Revisar la carga de hechos'
UNION ALL SELECT 'D03',@fase,'datamart','unicidad','Codigo de producto repetido',
       (SELECT COUNT(*)-COUNT(DISTINCT codigo_producto) FROM dim_producto), 'Deduplicar'
UNION ALL SELECT 'D04',@fase,'datamart','unicidad','Cliente repetido (nombre y contacto)',
       (SELECT COUNT(*)-COUNT(DISTINCT nombre_cliente,nombre_contacto,apellido_contacto) FROM dim_cliente), 'Deduplicar'
UNION ALL SELECT 'D05',@fase,'datamart','unicidad','Linea de venta repetida (pedido + producto)',
       (SELECT COUNT(*)-COUNT(DISTINCT ID_pedido,ID_producto) FROM hechos_ventas), 'Deduplicar'
UNION ALL SELECT 'D06',@fase,'datamart','integridad','Hechos sin alguna de sus cuatro dimensiones',
       (SELECT COUNT(*) FROM hechos_ventas h
          LEFT JOIN dim_tiempo t ON t.ID_tiempo=h.ID_tiempo
          LEFT JOIN dim_producto p ON p.ID_producto=h.ID_producto
          LEFT JOIN dim_cliente c ON c.ID_cliente=h.ID_cliente
          LEFT JOIN dim_empleado e ON e.ID_empleado=h.ID_empleado
         WHERE t.ID_tiempo IS NULL OR p.ID_producto IS NULL OR c.ID_cliente IS NULL OR e.ID_empleado IS NULL), 'Rechazar y recargar'
UNION ALL SELECT 'D07',@fase,'datamart','validez','Cantidad o precio no positivo',
       (SELECT COUNT(*) FROM hechos_ventas WHERE cantidad_vendida<=0 OR precio_unitario<=0), 'Rechazar'
UNION ALL SELECT 'D08',@fase,'datamart','validez','Estado de pedido fuera del dominio',
       (SELECT COUNT(*) FROM hechos_ventas WHERE estado_pedido NOT IN ('Entregado','Pendiente','Rechazado')), 'Normalizar'
UNION ALL SELECT 'D09',@fase,'datamart','completitud','Dias faltantes en el calendario',
       (SELECT DATEDIFF(MAX(fecha),MIN(fecha))+1-COUNT(*) FROM dim_tiempo), 'Regenerar dim_tiempo'
UNION ALL SELECT 'D10',@fase,'datamart','validez','Textos con caracteres dañados',
       (SELECT COUNT(*) FROM dim_producto WHERE CONCAT(nombre_producto,proveedor,descripcion_categoria) REGEXP 'Ã|Â')
     + (SELECT COUNT(*) FROM dim_cliente WHERE CONCAT(nombre_cliente,nombre_contacto,apellido_contacto,ciudad) REGEXP 'Ã|Â'), 'REPLACE'
UNION ALL SELECT 'D11',@fase,'datamart','validez','Nombres de producto con espacios dobles',
       (SELECT COUNT(*) FROM dim_producto WHERE nombre_producto LIKE '%  %'), 'Compactar los espacios'
UNION ALL SELECT 'D12',@fase,'datamart','consistencia','Dimensiones con espacios junto al guion',
       (SELECT COUNT(*) FROM dim_producto WHERE dimensiones REGEXP '[0-9] +- *[0-9]|[0-9] *- +[0-9]'), 'Unificar el formato como "n-n"'
UNION ALL SELECT 'D13',@fase,'datamart','consistencia','Paises fuera del catalogo unico en español',
       (SELECT COUNT(*) FROM dim_cliente WHERE pais NOT IN ('España','EEUU','Francia','Australia','Reino Unido','Japón','No especificado'))
     + (SELECT COUNT(*) FROM dim_empleado WHERE pais_oficina NOT IN ('España','EEUU','Francia','Australia','Reino Unido','Japón','No especificado')),
       'Homologar los paises en ambas dimensiones'
UNION ALL SELECT 'D14',@fase,'datamart','consistencia','No entregados con fecha de entrega sin marcar',
       (SELECT COUNT(*) FROM hechos_ventas h JOIN staging_jardineria.stg_pedido s ON s.ID_pedido=h.ID_pedido
         WHERE s.estado<>'Entregado' AND s.fecha_entrega IS NOT NULL
           AND COALESCE(h.observacion_calidad,'') NOT LIKE '%No entregado con fecha de entrega%'), 'Marcar en observacion_calidad'
UNION ALL SELECT 'D15',@fase,'datamart','exactitud','monto_venta = cantidad x precio',
       (SELECT COUNT(*) FROM hechos_ventas WHERE monto_venta<>cantidad_vendida*precio_unitario), 'Recalcular'
UNION ALL SELECT 'D16',@fase,'datamart','exactitud','margen_bruto = monto_venta - monto_costo',
       (SELECT COUNT(*) FROM hechos_ventas WHERE margen_bruto<>monto_venta-monto_costo), 'Recalcular'
UNION ALL SELECT 'D17',@fase,'datamart','exactitud','Lineas: staging = cargadas + rechazadas',
       ABS((SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido) - (SELECT COUNT(*) FROM hechos_ventas)
         - (SELECT COUNT(*) FROM staging_jardineria.etl_rechazados WHERE tabla_origen='detalle_pedido')), 'Revisar rechazos'
UNION ALL SELECT 'D18',@fase,'datamart','exactitud','Dinero: origen = cargado + rechazado',
       IF((SELECT SUM(cantidad*precio_unidad) FROM jardineria.detalle_pedido)
          = (SELECT SUM(monto_venta) FROM hechos_ventas)
          + (SELECT SUM(monto) FROM staging_jardineria.etl_rechazados WHERE tabla_origen='detalle_pedido'), 0, 1), 'Revisar la carga'
UNION ALL SELECT 'D19',@fase,'datamart','exactitud','Clientes: staging = cargados + fusionados',
       ABS((SELECT COUNT(*) FROM staging_jardineria.stg_cliente) - (SELECT COUNT(*) FROM dim_cliente)
         - (SELECT COUNT(*) FROM staging_jardineria.etl_map_cliente WHERE ID_cliente<>cod_maestro)), 'Revisar la deduplicacion'
UNION ALL SELECT 'D20',@fase,'datamart','exactitud','Productos y empleados completos',
       ABS((SELECT COUNT(*) FROM staging_jardineria.stg_producto) - (SELECT COUNT(*) FROM dim_producto))
     + ABS((SELECT COUNT(*) FROM staging_jardineria.stg_empleado) - (SELECT COUNT(*) FROM dim_empleado)), 'Recargar las dimensiones';

UPDATE dq_jardineria.resultados SET estado = IF(hallazgos=0,'APRUEBA','FALLA') WHERE capa='datamart' AND fase=@fase;
SELECT codigo, dimension, prueba, hallazgos, estado FROM dq_jardineria.resultados WHERE capa='datamart' AND fase=@fase ORDER BY codigo;

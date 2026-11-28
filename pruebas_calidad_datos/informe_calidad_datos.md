# Informe de calidad de datos

## 1. Método

Se aplicó el ciclo **perfilar → detectar → corregir → verificar** en MySQL 8.4, sobre seis dimensiones:
completitud, unicidad, integridad, validez, consistencia y exactitud. Cada prueba cuenta los registros que
incumplen una regla (0 = sin hallazgos) y guarda el resultado en `dq_jardineria.resultados`.

| Capa | Pruebas | Qué se comprueba | Resultado |
|---|---|---|---|
| Origen | 19 | Perfilado de la base transaccional | 17 reglas con anomalías, 2 sin hallazgos |
| Staging | 16 | Copia fiel del origen | 16 de 16 aprobadas |
| Data mart (antes) | 20 | Calidad de lo que se analiza | 16 aprobadas, 4 fallan |
| Data mart (después) | 20 | Verificación de las correcciones | 20 de 20 aprobadas |

## 2. Anomalías del origen y su tratamiento

| Código | Anomalía | Registros | Tratamiento |
|---|---|---|---|
| O01 | Categoría numérica en vez de nombre | 1 | El ETL la traduce al nombre |
| O02 | Pedidos de un cliente inexistente | 5 | El ETL los rechaza con su motivo |
| O03 | Líneas cuyo pedido no existe | 21 | El ETL las rechaza |
| O04 | Pagos de un cliente inexistente | 1 | La tabla `pago` está fuera del modelo; corregir en origen |
| O05 | Pedidos sin líneas de detalle | 13 | No generan hechos; revisar en origen |
| O06 | Clientes repetidos | 1 | El ETL los fusiona en un cliente maestro |
| O07 | Número de línea repetido en un pedido | 3 | No afecta el grano (pedido + producto); corregir en origen |
| O08 | Textos vacíos o NULL | 83 | El ETL escribe «No especificado» |
| O09 | Caracteres dañados | 3 | El ETL los reemplaza |
| O10 | Nombres de producto con espacios dobles | 38 | El ETL quita los finales; los internos se corrigen aquí (D11) |
| O11 | Dimensiones con espacios junto al guion | 41 | Se corrige aquí (D12) |
| O12 | Países de clientes en inglés | 34 | Se corrige aquí (D13) |
| O13 | Fecha esperada anterior al pedido | 4 | El ETL los marca |
| O14 | Entrega anterior al pedido | 3 | El ETL los marca |
| O15 | Entregado sin fecha de entrega | 3 | El ETL los marca |
| O16 | No entregado con fecha de entrega | 16 | Se marca aquí (D14) |
| O17 | Precio de proveedor en 0 | 10 | Costo y margen quedan NULL |

Sin hallazgos: cantidades o precios no positivos (O18) y precio de venta menor al del proveedor (O19).

## 3. Anomalías detectadas en el data mart y corregidas

La EA3 validaba integridad y montos. Estas pruebas encontraron cuatro problemas que esas validaciones no
cubrían:

| Código | Anomalía | Antes | Después | Corrección |
|---|---|---|---|---|
| D11 | Nombres de producto con espacios dobles | 11 | 0 | Compactar espacios |
| D12 | Dimensiones escritas como «130 - 150» y «130-150» | 41 | 0 | Un solo formato `n-n` |
| D13 | Países en dos idiomas (`Spain` en clientes, `España` en oficinas) | 36 | 0 | Catálogo único en español |
| D14 | Líneas de pedidos no entregados con fecha de entrega, sin marcar | 38 | 0 | Marca en `observacion_calidad` |

La más importante es **D13**: al cruzar ventas por país del cliente y país de la oficina, `Spain` y `España`
aparecían como países distintos.

Las correcciones:

- modifican solo el data mart; el origen y el staging se conservan para poder auditar;
- se pueden repetir sin cambiar el resultado;
- no alteran las cifras: siguen siendo 285 líneas y 206.523 en ventas (174.116 efectivas).

## 4. Evidencias

### Perfilado del origen
![Perfilado del origen](capturas/01_perfilado_origen.png)

### Pruebas del staging
![Pruebas del staging](capturas/02_pruebas_staging.png)

### Data mart antes de corregir
![Antes](capturas/03_datamart_antes.png)

### Correcciones
![Correcciones](capturas/04_correcciones.png)

### Data mart después de corregir
![Después](capturas/05_datamart_despues.png)

### Resumen
![Resumen](capturas/06_resumen.png)

## 5. Pendientes y limitaciones

- Los registros rechazados (cliente 38 y pedidos inexistentes) deben corregirse en el sistema de origen.
- El margen es una estimación: el origen guarda el precio actual del proveedor, no el costo al momento de la
  venta. Por eso algunas líneas muestran margen negativo.
- La corrección se ejecuta después del ETL. Una mejora sería incorporar estas reglas a
  `05_transformacion_carga.sql`.

## 6. Conclusiones

- El staging cumple su función: es idéntico al origen y deja visibles los errores.
- El ETL ya resolvía la integridad referencial, los duplicados y los caracteres dañados.
- Probar la consistencia entre dimensiones, además de las llaves y los montos, permitió detectar y corregir
  cuatro anomalías adicionales.

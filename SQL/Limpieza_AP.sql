/* =====================================================
   03 - LIMPIEZA DE DATOS
   Proyecto: Auditoría de presupuestos vs convenios
   Objetivo: corregir los errores detectados en la exploración
             (ver Exploracion_AP.sql). Cada corrección indica
             el código del hallazgo que resuelve (P2, AF1, etc.).
   Método: cada cambio se hace dentro de una transacción
           (BEGIN TRAN). Se revisa el resultado con un SELECT
           antes de confirmar con COMMIT o deshacer con ROLLBACK.
   Orden de ejecución (por las FK, de menor a mayor riesgo):
     1. Normalización de formatos
     2. Completado de datos faltantes
     3. Reasignación de referencias
     4. Eliminación de duplicados
   ===================================================== */

USE AuditoriaPresupuestos;

/* =====================================================
   BLOQUE 1: NORMALIZACIÓN DE FORMATOS
   ===================================================== */

/* -----------------------------------------------------
   Prestadores
   ----------------------------------------------------- */

/* P2. Normalizar tipo_prestador
   - prestador_id 2: 'Clinica' -> 'Clínica'
   - prestador_id 6: 'SANATORIO' -> 'Sanatorio'
   - prestador_id 8: 'Consultorio ' -> 'Consultorio'
   - prestador_id 9: 'Centro de Diagnostico' -> 'Centro de diagnóstico' */

BEGIN TRAN;

UPDATE Prestadores
SET tipo_prestador = 'Clínica'
OUTPUT deleted.prestador_id,
       deleted.tipo_prestador AS antes,
       inserted.tipo_prestador AS despues
WHERE prestador_id = 2;

UPDATE Prestadores
SET tipo_prestador = 'Sanatorio'
OUTPUT deleted.prestador_id,
	deleted.tipo_prestador AS ANTES,
	inserted.tipo_prestador AS DESPUES
WHERE prestador_id = 6;

UPDATE Prestadores
SET tipo_prestador = 'Consultorio'
OUTPUT deleted.prestador_id,
	deleted.tipo_prestador AS ANTES,
	inserted.tipo_prestador AS DESPUES
WHERE prestador_id = 8;

UPDATE Prestadores
SET tipo_prestador = 'Centro de diagnóstico'
OUTPUT deleted.prestador_id,
deleted.tipo_prestador AS ANTES,
inserted.tipo_prestador AS DESPUES
WHERE prestador_id = 9;

COMMIT;

SELECT * FROM Prestadores

/* P3. Normalizar localidad
   - prestador_id 2: 'Lanus' -> 'Lanús'
   - prestador_id 10: 'Avellaneda ' -> 'Avellaneda'*/

BEGIN TRAN

UPDATE Prestadores
SET localidad = 'Lanús'
OUTPUT deleted.prestador_id,
deleted.localidad AS ANTES,
inserted.localidad AS DESPUES
WHERE prestador_id = 2;

UPDATE Prestadores
SET localidad = TRIM(localidad)
OUTPUT deleted.prestador_id,
DATALENGTH(deleted.localidad) AS ANTES,
DATALENGTH(inserted.localidad) AS DESPUES
WHERE prestador_id = 10;

COMMIT;


/* P4. Normalizar cuit
   - prestador_id 2: '30000000020' -> '30-00000002-0'*/

BEGIN TRAN

UPDATE Prestadores
SET cuit = '30-00000002-0'
OUTPUT deleted.prestador_id,
deleted.cuit AS ANTES,
inserted.cuit AS DESPUES
WHERE prestador_id = 2;

COMMIT;


/* -----------------------------------------------------
   Afiliados
   ----------------------------------------------------- */

/* AF4. Normalizar nro_afiliado
   - afiliado_id 11: 'af000111' -> 'AF-000111'*/

BEGIN TRAN

UPDATE Afiliados
SET nro_afiliado = 'AF-000111'
OUTPUT deleted.afiliado_id,
deleted.nro_afiliado AS ANTES,
inserted.nro_afiliado AS DESPUES
WHERE afiliado_id = 11;

COMMIT;

/* -----------------------------------------------------
   Convenios
   ----------------------------------------------------- */

/* CV4. Normalizar estado
   - convenio_id 6: 'activo' -> 'Activo'*/

BEGIN TRAN

UPDATE Convenios
SET estado = 'Activo'
OUTPUT deleted.convenio_id,
deleted.estado AS ANTES,
inserted.estado AS DESPUES
WHERE convenio_id = 6;

COMMIT;

/* -----------------------------------------------------
   Presupuestos
   ----------------------------------------------------- */

/* PS3. Normalizar nro_presupuesto
   - presupuesto_id 35: ' PRE-2026-0129' -> 'PRE-2026-0129'*/

BEGIN TRAN

UPDATE Presupuestos
SET nro_presupuesto = TRIM(nro_presupuesto)
OUTPUT deleted.presupuesto_id,
       deleted.nro_presupuesto AS antes,
       inserted.nro_presupuesto AS despues,
       LEN(deleted.nro_presupuesto) AS largo_antes,
       LEN(inserted.nro_presupuesto) AS largo_despues
WHERE presupuesto_id = 35;

COMMIT;

/* PS5. Normalizar estado
   - presupuesto_id 8: 'pendiente' -> 'Pendiente'
   - presupuesto_id 27: 'Pendiente ' -> 'Pendiente'(eliminar espacio final)
   - presupuesto_id 20: 'En analisis' -> 'En análisis'*/

BEGIN TRAN

UPDATE Presupuestos
SET estado = 'Pendiente'
OUTPUT deleted.presupuesto_id,
deleted.estado AS ANTES,
inserted.estado AS DESPUES
WHERE presupuesto_id = 8;

UPDATE Presupuestos
SET estado = 'Pendiente'
OUTPUT deleted.presupuesto_id,
deleted.estado AS ANTES,
inserted.estado AS DESPUES
WHERE presupuesto_id = 27;

UPDATE Presupuestos
SET estado = 'En análisis'
OUTPUT deleted.presupuesto_id,
deleted.estado AS ANTES,
inserted.estado AS DESPUES
WHERE presupuesto_id = 20;

COMMIT;

SELECT @@TRANCOUNT

SELECT presupuesto_id, estado, DATALENGTH(estado) AS largo
FROM Presupuestos
WHERE presupuesto_id = 27;

/* PS5. Normalizar canal_ingreso
   - presupuesto_id 12: 'mail' -> 'Mail'
   - presupuesto_id 36: 'E-mail' -> 'Mail'*/

SELECT * FROM Presupuestos

BEGIN TRAN

UPDATE Presupuestos
SET canal_ingreso = 'Mail'
OUTPUT deleted.presupuesto_id,
deleted.canal_ingreso AS ANTES,
inserted.canal_ingreso AS DESPUES
WHERE presupuesto_id IN(12,36);

COMMIT;



/* =====================================================
   BLOQUE 2: COMPLETADO Y CORRECCIÓN DE DATOS
   ===================================================== */

/* -----------------------------------------------------
   Prestadores
   ----------------------------------------------------- */

/* P1. Completar datos faltantes (datos del padrón de prestadores, simulado)
   - prestador_id 9: CUIT vacío y localidad NULL -> '30-00000009-0' y 'Avellaneda'
     (ejecutado previamente)
   - prestador_id 10: fecha_alta NULL -> '2026-02-01' */

BEGIN TRAN

UPDATE Prestadores
SET cuit = '30-00000009-0',
    localidad = 'Avellaneda'
WHERE prestador_id = 9;

UPDATE Prestadores
	SET fecha_alta = '2026-02-01'
	OUTPUT deleted.prestador_id,
	deleted.fecha_alta AS ANTES,
	inserted.fecha_alta AS DESPUES
WHERE prestador_id = 10;

COMMIT;


/* -----------------------------------------------------
   Practicas
   ----------------------------------------------------- */

/* PR1. Completar datos faltantes (criterio del área médica, simulado)
   - practica_id 15: complejidad NULL -> 'Baja' */


BEGIN TRAN 

UPDATE Practicas
	SET  complejidad = 'Baja'
	OUTPUT deleted.practica_id,
	deleted.complejidad AS ANTES,
	inserted.complejidad AS DESPUES
WHERE practica_id = 15;

COMMIT;

SELECT @@TRANCOUNT


/* -----------------------------------------------------
   Afiliados
   ----------------------------------------------------- */

/* AF2. Completar datos faltantes (datos del sector de afiliaciones, simulado)
   - afiliado_id 12: plan_id NULL -> 1 (Plan Base)
   - afiliado_id 20: fecha_alta NULL -> '2024-05-10'
     (anterior a su presupuesto 23, recibido el 2026-10-05)*/

SELECT * FROM Afiliados

BEGIN TRAN

UPDATE Afiliados
SET plan_id = 1
	OUTPUT deleted.afiliado_id,
	deleted.plan_id AS ANTES,
	inserted.plan_id AS DESPUES
WHERE afiliado_id = 12;


UPDATE Afiliados
SET fecha_alta = '2024-05-10'
	OUTPUT deleted.afiliado_id,
	deleted.fecha_alta AS ANTES,
	inserted.fecha_alta AS DESPUES
WHERE afiliado_id = 20;

COMMIT;

SELECT @@TRANCOUNT

/* AF3. Corregir fecha de alta futura (error de carga en el mes, simulado)
   - afiliado_id 14: fecha_alta '2026-11-20' -> '2026-01-20'
     (anterior a su presupuesto 29, recibido el 2026-10-13; resuelve también PS10) */

SELECT * FROM Afiliados
BEGIN TRAN

UPDATE Afiliados
SET fecha_alta = '2026-01-20'
OUTPUT deleted.afiliado_id,
deleted.fecha_alta AS ANTES,
inserted.fecha_alta AS DESPUES
WHERE afiliado_id = 14;

COMMIT;

SELECT @@TRANCOUNT

SELECT p.presupuesto_id, p.fecha_recepcion, a.afiliado_id, a.fecha_alta
FROM Presupuestos p
INNER JOIN Afiliados a ON p.afiliado_id = a.afiliado_id
WHERE p.fecha_recepcion < a.fecha_alta;


/* -----------------------------------------------------
   Convenios
   ----------------------------------------------------- */

/* CV2. Completar estado faltante (dato del área de contrataciones, simulado)
   - convenio_id 9: estado NULL -> 'Activo' */

SELECT * FROM Convenios

BEGIN TRAN

UPDATE Convenios
SET estado = 'Activo'
OUTPUT deleted.convenio_id,
deleted.estado AS ANTES,
inserted.estado AS DESPUES
WHERE convenio_id = 9;

COMMIT;

SELECT @@TRANCOUNT

/* CV3. Corregir fecha de fin anterior a la de inicio (error de carga en el año, simulado)
   - convenio_id 8: fecha_fin '2025-08-31' -> '2026-08-31' */

SELECT * FROM Convenios

BEGIN TRAN

UPDATE Convenios
SET fecha_fin = '2026-08-31'
OUTPUT deleted.convenio_id,
deleted.fecha_fin AS ANTES,
inserted.fecha_fin AS DESPUES
WHERE convenio_id = 8;


COMMIT;

SELECT @@TRANCOUNT

/* -----------------------------------------------------
   ConvenioPracticas
   ----------------------------------------------------- */

/* CP1. Completar valores convenidos faltantes (dato del área de contrataciones, simulado)
   - convenio_practica_id 34 (convenio 8, práctica 7 - Ecografía abdominal):
     valor_convenido NULL -> 34000
   - convenio_practica_id 37 (convenio 9, práctica 4 - Perfil lipídico):
     valor_convenido NULL -> 6200 */

EXEC sp_help 'ConvenioPracticas'

BEGIN TRAN

UPDATE ConvenioPracticas
SET valor_convenido = 34000
OUTPUT deleted.convenio_practica_id,
	deleted.valor_convenido AS ANTES,
	inserted.valor_convenido AS DESPUES
WHERE convenio_practica_id = 34;

UPDATE ConvenioPracticas
SET valor_convenido = 6200
OUTPUT deleted.convenio_practica_id,
	deleted.valor_convenido AS ANTES,
	inserted.valor_convenido AS DESPUES
WHERE convenio_practica_id = 37;

COMMIT;

SELECT @@TRANCOUNT

/* -----------------------------------------------------
   Presupuestos
   ----------------------------------------------------- */

/* PS1. Completar datos faltantes
   - presupuesto_id 23: estado NULL -> 'Pendiente'
     (verificado con el sector correspondiente, simulado)
   - presupuesto_id 39: canal_ingreso NULL -> 'No informado'
     (no se puede determinar el canal; se completa para no perder el registro) */


BEGIN TRAN

UPDATE Presupuestos
SET estado = 'Pendiente'
OUTPUT deleted.presupuesto_id,
	deleted.estado AS ANTES,
	inserted.estado AS DESPUES
WHERE presupuesto_id = 23;


UPDATE Presupuestos
SET canal_ingreso = 'No informado'
OUTPUT deleted.presupuesto_id,
	deleted.canal_ingreso AS ANTES,
	inserted.canal_ingreso AS DESPUES
WHERE presupuesto_id = 39;


COMMIT;

SELECT @@TRANCOUNT


/* PS4. Corregir fecha de recepción futura (simulado)
   - presupuesto_id 34: fecha_recepcion '2026-12-01' -> '2026-10-19'
     (la numeración es correlativa: queda entre PRE-2026-0127, recibido el
      2026-10-19, y PRE-2026-0129, recibido el 2026-10-20) */

SELECT * FROM Presupuestos

BEGIN TRAN

UPDATE Presupuestos
SET fecha_recepcion = '2026-10-19'
OUTPUT deleted.presupuesto_id,
	deleted.fecha_recepcion AS ANTES,
	inserted.fecha_recepcion AS DESPUES
WHERE presupuesto_id = 34;

COMMIT;

SELECT @@TRANCOUNT



/* -----------------------------------------------------
   PresupuestoDetalle
   ----------------------------------------------------- */

/* PD1. Completar valor unitario faltante (dato informado por el prestador, simulado)
   - detalle_id 55 (presupuesto 40, práctica 5 - Hormona tiroidea):
     valor_unitario NULL -> 9900
     (se usa el valor que informa el prestador, no el convenido) */

SELECT * FROM PresupuestoDetalle
WHERE valor_unitario IS NULL


BEGIN TRAN

UPDATE PresupuestoDetalle
SET valor_unitario = 9900
OUTPUT deleted.detalle_id,
	deleted.valor_unitario AS ANTES,
	inserted.valor_unitario AS DESPUES
WHERE detalle_id = 55;

COMMIT;

SELECT @@TRANCOUNT

/* PD2. Corregir cantidad y valor imposibles (confirmado con el prestador, simulado)
   - detalle_id 41 (presupuesto 31, práctica 3 - Glucemia): cantidad 0 -> 1
   - detalle_id 42 (presupuesto 32, práctica 1 - Consulta médica):
     valor_unitario -14500 -> 14500 (error de signo) */

BEGIN TRAN

UPDATE PresupuestoDetalle
SET cantidad = 1
OUTPUT deleted.detalle_id,
	deleted.cantidad AS ANTES,
	inserted.cantidad AS DESPUES
WHERE detalle_id = 41;


UPDATE PresupuestoDetalle
SET valor_unitario = 14500
OUTPUT deleted.detalle_id,
	deleted.valor_unitario AS ANTES,
	inserted.valor_unitario AS DESPUES
WHERE detalle_id = 42;

COMMIT;

SELECT @@TRANCOUNT;


/* =====================================================
   BLOQUE 3: REASIGNACIÓN DE REFERENCIAS
   Se reasignan los registros que usan duplicados al
   registro correcto, para poder eliminarlos en el bloque 4.
   ===================================================== */

/* -----------------------------------------------------
   Afiliados
   ----------------------------------------------------- */

/* AF5. Reasignar afiliado del plan duplicado al plan correcto
   - afiliado_id 11: plan_id 5 ('plan integral ', duplicado) -> 2 ('Plan Integral') */

select * from Afiliados

exec sp_help 'Afiliados'

BEGIN TRAN

UPDATE Afiliados
SET plan_id = 2
OUTPUT deleted.afiliado_id,
	deleted.plan_id AS ANTES,
	inserted.plan_id AS DESPUES
WHERE afiliado_id = 11;

COMMIT;

SELECT @@TRANCOUNT

/* -----------------------------------------------------
   Presupuestos
   ----------------------------------------------------- */

/* PS11. Reasignar presupuestos asociados a registros duplicados
   - presupuesto_id 18: prestador_id 7 (duplicado) -> 2 (Clínica Puerto Austral)
   - presupuesto_id 33: afiliado_id 17 (duplicado) -> 1 (AF-000101) */

SELECT * FROM Presupuestos


BEGIN TRAN

UPDATE Presupuestos
SET prestador_id = 2
OUTPUT deleted.presupuesto_id,
	deleted.prestador_id AS ANTES,
	inserted.prestador_id AS DESPUES
WHERE presupuesto_id = 18;


UPDATE Presupuestos
SET afiliado_id = 1
OUTPUT deleted.presupuesto_id,
	deleted.afiliado_id AS ANTES,
	inserted.afiliado_id AS DESPUES
WHERE presupuesto_id = 33;

COMMIT;

SELECT @@TRANCOUNT


/* -----------------------------------------------------
   PresupuestoDetalle
   ----------------------------------------------------- */

/* PD4. Reasignar detalle de la práctica duplicada a la práctica correcta
   - detalle_id 34 (presupuesto 25): practica_id 14 (duplicado) -> 7 (Ecografía abdominal)
     Se puede reasignar porque el presupuesto 25 no tiene otra línea con la práctica 7. */

BEGIN TRAN

UPDATE PresupuestoDetalle
SET practica_id = 7
OUTPUT deleted.detalle_id,
	deleted.practica_id AS ANTES,
	inserted.practica_id AS DESPUES
WHERE detalle_id = 34;

COMMIT;

SELECT @@TRANCOUNT


/* =====================================================
   BLOQUE 4: ELIMINACIÓN DE DUPLICADOS
   Se eliminan los registros duplicados, ya aislados en el
   bloque 3. Orden: primero tablas hijas, después madres.
   ===================================================== */

/* -----------------------------------------------------
   PresupuestoDetalle
   ----------------------------------------------------- */

/* PS2. Eliminar la línea de detalle del presupuesto duplicado
   - detalle_id 23: línea del presupuesto_id 17 (duplicado de PRE-2026-0111).
     Se elimina antes que el presupuesto por la FK. */



BEGIN TRAN

	DELETE FROM PresupuestoDetalle
	OUTPUT deleted.*,
		deleted.presupuesto_id
	WHERE detalle_id = 23;

COMMIT;

SELECT @@TRANCOUNT


/* PD3. Eliminar línea de detalle repetida
   - detalle_id 54: línea repetida del presupuesto_id 39. */

BEGIN TRAN

	DELETE FROM PresupuestoDetalle
	OUTPUT deleted.*
	WHERE detalle_id = 54;

COMMIT;

SELECT @@TRANCOUNT

/* -----------------------------------------------------
   Presupuestos
   ----------------------------------------------------- */

/* PS2. Eliminar presupuesto duplicado
   - presupuesto_id 17: duplicado de PRE-2026-0111 (se conserva el presupuesto_id 16).
     Su línea de detalle ya se eliminó (detalle_id 23). */

BEGIN TRAN

	DELETE FROM Presupuestos
		OUTPUT deleted.*
	WHERE presupuesto_id = 17;
COMMIT;

SELECT @@TRANCOUNT


/* -----------------------------------------------------
   ConvenioPracticas
   ----------------------------------------------------- */

/* CP2. Eliminar práctica cargada dos veces en el mismo convenio
   - convenio_practica_id 32: convenio 7, práctica 13, valor 9200
     (se conserva la fila 31, con el valor correcto de 8500). */

BEGIN TRAN

	DELETE FROM ConvenioPracticas
	OUTPUT deleted.*
	WHERE convenio_practica_id = 32;

COMMIT;

SELECT @@TRANCOUNT

/* CP4. Eliminar fila que usa la práctica duplicada
   - convenio_practica_id 22: convenio 4, práctica 14 (duplicado de la práctica 7).
     No se reasigna porque el convenio 4 ya tiene la práctica 7 (fila 19). */

BEGIN TRAN

	DELETE FROM ConvenioPracticas
		OUTPUT deleted.*
	WHERE convenio_practica_id = 22;

COMMIT;

SELECT @@TRANCOUNT


/* -----------------------------------------------------
   Prestadores
   ----------------------------------------------------- */

/* P5. Eliminar prestador duplicado
   - prestador_id 7: 'Clínica Puerto Austral SRL', duplicado del prestador_id 2
     (mismo CUIT). Su presupuesto (18) se reasignó al prestador 2 en el bloque 3. */

SELECT * FROM Prestadores

SELECT OBJECT_NAME(parent_object_id) AS tabla_hija,
		OBJECT_NAME(referenced_object_id) AS tabla_madre
FROM sys.foreign_keys
WHERE OBJECT_NAME(referenced_object_id) = 'Prestadores'; --se relaciona con tabla de convenios y presupuestos

SELECT * FROM Convenios WHERE prestador_id = 7;
SELECT * FROM Presupuestos WHERE prestador_id = 7;

BEGIN TRAN

	DELETE FROM Prestadores
		OUTPUT deleted.*
	WHERE prestador_id = 7;

COMMIT;

SELECT @@TRANCOUNT


/* -----------------------------------------------------
   Afiliados
   ----------------------------------------------------- */

/* AF1. Eliminar afiliado duplicado
   - afiliado_id 17: 'AF-000101', duplicado del afiliado_id 1.
     Su presupuesto (33) se reasignó al afiliado 1 en el bloque 3. */


SELECT * FROM Afiliados

SELECT
	OBJECT_NAME(parent_object_id) AS TablaHija,
	OBJECT_NAME(referenced_object_id) AS TablaMadre
FROM sys.foreign_keys
WHERE OBJECT_NAME(referenced_object_id) = 'Afiliados'

SELECT * FROM Presupuestos WHERE afiliado_id = 17;

BEGIN TRAN

	DELETE FROM Afiliados
		OUTPUT deleted.*
	WHERE afiliado_id = 17
COMMIT;

SELECT @@TRANCOUNT


/* -----------------------------------------------------
   Planes
   ----------------------------------------------------- */

/* PL1. Eliminar plan duplicado
   - plan_id 5: 'plan integral ', duplicado del plan_id 2 ('Plan Integral').
     Su afiliado (11) se reasignó al plan 2 en el bloque 3. */

SELECT
	OBJECT_NAME(parent_object_id) AS TablaHija,
	OBJECT_NAME(referenced_object_id) AS TablaMadre
FROM sys.foreign_keys
WHERE OBJECT_NAME(referenced_object_id) = 'Planes'

SELECT * FROM Afiliados WHERE plan_id = 5

BEGIN TRAN
	DELETE FROM Planes
		OUTPUT deleted.*
	WHERE plan_id = 5;
COMMIT;

SELECT @@TRANCOUNT;


/* -----------------------------------------------------
   Practicas
   ----------------------------------------------------- */

/* PR2. Eliminar práctica duplicada
   - practica_id 14: 'img002 ', duplicado de la práctica 7 (IMG002, Ecografía abdominal).
     Sus referencias se resolvieron antes: en ConvenioPracticas se eliminó la fila 22
     (CP4) y en PresupuestoDetalle se reasignó el detalle 34 a la práctica 7 (PD4). */

SELECT * FROM Practicas

SELECT
	OBJECT_NAME(parent_object_id) AS TablaHija,
	OBJECT_NAME(referenced_object_id) AS TablaMadre
FROM sys.foreign_keys
WHERE OBJECT_NAME(referenced_object_id) = 'Practicas'

SELECT * FROM PresupuestoDetalle WHERE practica_id = 14;
SELECT * FROM ConvenioPracticas WHERE practica_id = 14;

BEGIN TRAN
	DELETE FROM Practicas
		OUTPUT deleted.*
	WHERE practica_id = 14;
COMMIT;

SELECT @@TRANCOUNT


/* =====================================================
   BLOQUE 5: MEJORAS AL DISEÑO
   Se agregan restricciones para evitar que los errores
   corregidos vuelvan a cargarse (ver OD1 en la exploración).
   - NOT NULL en las FK obligatorias
   - UNIQUE en campos que identifican un registro
   Nota: los NOT NULL van antes que los UNIQUE, porque
   SQL Server no permite modificar una columna que ya
   forma parte de una restricción UNIQUE.
   ===================================================== */

/* -----------------------------------------------------
   5.1 NOT NULL en las FK (resuelve OD1)
   Evita cargar registros sin su relación, como el
   afiliado sin plan detectado en AF2.
   ----------------------------------------------------- */
BEGIN TRAN;

ALTER TABLE Afiliados
ALTER COLUMN plan_id INT NOT NULL;

ALTER TABLE Convenios
ALTER COLUMN prestador_id INT NOT NULL;

ALTER TABLE ConvenioPracticas
ALTER COLUMN convenio_id INT NOT NULL;

ALTER TABLE ConvenioPracticas
ALTER COLUMN practica_id INT NOT NULL;

ALTER TABLE Presupuestos
ALTER COLUMN prestador_id INT NOT NULL;

ALTER TABLE Presupuestos
ALTER COLUMN afiliado_id INT NOT NULL;

ALTER TABLE PresupuestoDetalle
ALTER COLUMN presupuesto_id INT NOT NULL;

ALTER TABLE PresupuestoDetalle
ALTER COLUMN practica_id INT NOT NULL;

COMMIT;

/* -----------------------------------------------------
   5.2 UNIQUE en campos identificadores
   Evita duplicados como los detectados en PL1, P5, PR2,
   AF1, PS2 y CP2. Por la collation de la base, también
   rechaza variantes con distinta mayúscula o espacios
   al final (ej.: 'plan integral ' vs 'Plan Integral').
   ----------------------------------------------------- */
BEGIN TRAN;

ALTER TABLE Planes
ADD UNIQUE (nombre_plan);

ALTER TABLE Prestadores
ADD UNIQUE (cuit);

ALTER TABLE Practicas
ADD UNIQUE (codigo_practica);

ALTER TABLE Afiliados
ADD UNIQUE (nro_afiliado);

ALTER TABLE Convenios
ADD UNIQUE (nro_convenio);

ALTER TABLE Presupuestos
ADD UNIQUE (nro_presupuesto);

ALTER TABLE ConvenioPracticas
ADD UNIQUE (convenio_id, practica_id);

COMMIT;

/* -----------------------------------------------------
   5.3 Verificación
   ----------------------------------------------------- */

/* No debe quedar ninguna transacción abierta (resultado esperado: 0) */
SELECT @@TRANCOUNT;

/* Ninguna FK debe aceptar NULL (resultado esperado: vacío) */
SELECT TABLE_NAME, COLUMN_NAME, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME LIKE '%_id'
  AND IS_NULLABLE = 'YES';

/* Cada tabla debe tener una sola restricción UNIQUE
   (resultado esperado: 7 tablas; sysdiagrams es del sistema) */
SELECT TABLE_NAME, CONSTRAINT_NAME
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE CONSTRAINT_TYPE = 'UNIQUE'
ORDER BY TABLE_NAME;

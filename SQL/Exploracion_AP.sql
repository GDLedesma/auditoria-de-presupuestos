/* =====================================================
   02 - EXPLORACIÓN Y CALIDAD DE DATOS
   Proyecto: Auditoría de presupuestos vs convenios
   Objetivo: detectar errores antes de la limpieza.
   No se modifica ningún dato en este script.
   ===================================================== */

USE AuditoriaPresupuestos;

/* Tablas de la base */
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE';

/* Vista general de todas las tablas */
SELECT * FROM Planes;
SELECT * FROM Prestadores;
SELECT * FROM Practicas;
SELECT * FROM Afiliados;
SELECT * FROM Convenios;
SELECT * FROM ConvenioPracticas;
SELECT * FROM Presupuestos;
SELECT * FROM PresupuestoDetalle;


/* =====================================================
   TABLA: Planes
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'Planes';
SELECT * FROM Planes;

/* PL1. Qué reviso: nombres de plan duplicados
   Hallazgo: plan_id 5 ('plan integral ') es un duplicado mal escrito
             del plan_id 2 ('Plan Integral'): minúscula y espacio al final.
             El GROUP BY los agrupa juntos porque la collation no distingue
             mayúsculas e ignora los espacios finales.
             El plan_id 5 es usado por el afiliado_id 11.
   Acción: eliminar el plan_id 5 después de reasignar sus afiliados
           al plan_id 2 (ver AF5). */
SELECT nombre_plan, COUNT(*) AS cantidad
FROM Planes
GROUP BY nombre_plan
HAVING COUNT(*) > 1;

SELECT * FROM Afiliados WHERE plan_id = 5;

/* PL2. Qué reviso: planes inactivos con afiliados activos
   Hallazgo: plan_id 4 ('Plan Joven') está inactivo. Su único afiliado
             (afiliado_id 9) también está inactivo: es coherente, no es error.
   Acción: ninguna. */
SELECT p.plan_id, p.nombre_plan, a.afiliado_id, a.activo AS afiliado_activo
FROM Planes p
JOIN Afiliados a ON p.plan_id = a.plan_id
WHERE p.activo = 0;


/* =====================================================
   TABLA: Prestadores
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'Prestadores';
SELECT * FROM Prestadores;

/* Tablas relacionadas con Prestadores (para evaluar el impacto de la limpieza) */
SELECT OBJECT_NAME(parent_object_id) AS tabla_que_usa,
       OBJECT_NAME(referenced_object_id) AS tabla_referenciada
FROM sys.foreign_keys
WHERE OBJECT_NAME(parent_object_id) = 'Prestadores'
   OR OBJECT_NAME(referenced_object_id) = 'Prestadores';

/* P1. Qué reviso: campos obligatorios vacíos o nulos
   Hallazgo: prestador_id 9 tiene CUIT vacío ('') y localidad NULL.
             El NOT NULL no lo detecta porque '' es un valor válido.
             prestador_id 10 tiene fecha_alta NULL.
   Acción: completar con datos del padrón de prestadores (simulado).
           Prestador 9: ver Limpieza_AP.sql. */
SELECT *
FROM Prestadores
WHERE cuit IS NULL OR cuit = ''
   OR localidad IS NULL OR localidad = ''
   OR fecha_alta IS NULL;

/* P2. Qué reviso: valores distintos en tipo_prestador
        (COLLATE para distinguir mayúsculas; DATALENGTH para detectar
         espacios al final, que el GROUP BY no muestra)
   Hallazgo: prestador_id 2 tiene 'Clinica' sin tilde.
             prestador_id 9 tiene 'Centro de Diagnostico' sin tilde y con mayúscula.
             prestador_id 6 tiene 'SANATORIO' en mayúsculas.
             prestador_id 8 tiene 'Consultorio ' con un espacio al final.
   Acción: normalizar a 'Clínica', 'Centro de diagnóstico', 'Sanatorio'
           y 'Consultorio'. */
SELECT tipo_prestador COLLATE Latin1_General_CS_AS AS tipo_prestador, COUNT(*) AS cantidad
FROM Prestadores
GROUP BY tipo_prestador COLLATE Latin1_General_CS_AS;

SELECT prestador_id, tipo_prestador
FROM Prestadores
WHERE DATALENGTH(tipo_prestador) <> DATALENGTH(TRIM(tipo_prestador));

/* P3. Qué reviso: valores distintos en localidad
   Hallazgo: prestador_id 2 tiene 'Lanus' sin tilde.
             prestador_id 10 tiene 'Avellaneda ' con un espacio al final
             (el GROUP BY no lo muestra, se detecta con DATALENGTH).
             (El NULL del prestador_id 9 ya está en P1.)
   Acción: normalizar a 'Lanús' y quitar el espacio con TRIM. */
SELECT localidad, COUNT(*) AS cantidad
FROM Prestadores
GROUP BY localidad;

SELECT prestador_id, localidad
FROM Prestadores
WHERE DATALENGTH(localidad) <> DATALENGTH(TRIM(localidad));

/* P4. Qué reviso: formato del CUIT (esperado: 00-00000000-0)
   Hallazgo: prestador_id 2 tiene el CUIT sin guiones ('30000000020').
             (El CUIT vacío del prestador_id 9 ya está en P1.)
   Acción: normalizar a '30-00000002-0'. */
SELECT prestador_id, razon_social, cuit
FROM Prestadores
WHERE cuit NOT LIKE '[0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9]';

/* P5. Qué reviso: prestadores duplicados (mismo CUIT sin importar el formato)
   Hallazgo: prestador_id 2 ('Clínica Puerto Austral S.R.L.') y prestador_id 7
             ('Clínica Puerto Austral SRL') tienen el mismo CUIT escrito en distinto
             formato: son el mismo prestador.
             El prestador 2 tiene el convenio 2 y varios presupuestos.
             El prestador 7 no tiene convenio y es usado por el presupuesto_id 18.
   Acción: se conserva el prestador_id 2 (registro original y con convenio).
           Corregir sus datos (P2, P3 y P4), reasignar el presupuesto 18 al
           prestador 2 (ver PS11) y después eliminar el prestador 7. */
SELECT REPLACE(cuit, '-', '') AS cuit_sin_guiones, COUNT(*) AS cantidad
FROM Prestadores
GROUP BY REPLACE(cuit, '-', '')
HAVING COUNT(*) > 1;

SELECT * FROM Prestadores WHERE prestador_id IN (2, 7);
SELECT * FROM Convenios WHERE prestador_id = 7;
SELECT * FROM Presupuestos WHERE prestador_id = 7;

/* P6. Qué reviso: duplicados por razón social exacta
   Hallazgo: no se detectan duplicados. El duplicado de P5 está escrito distinto
             ('S.R.L.' y 'SRL'), por lo que una búsqueda por nombre no alcanza.
             Por eso el control principal se hace por CUIT.
   Acción: ninguna (ver P5). */
SELECT razon_social, COUNT(*) AS cantidad
FROM Prestadores
GROUP BY razon_social
HAVING COUNT(*) > 1;


/* =====================================================
   TABLA: Practicas
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'Practicas';
SELECT * FROM Practicas;

/* PR1. Qué reviso: campos nulos o vacíos
   Hallazgo: practica_id 15 tiene complejidad NULL.
   Acción: completar según criterio del área médica (simulado): Fondo de ojo = Baja. */
SELECT *
FROM Practicas
WHERE codigo_practica = ''
   OR especialidad IS NULL OR especialidad = ''
   OR complejidad IS NULL OR complejidad = '';

/* PR2. Qué reviso: códigos de práctica duplicados
   Hallazgo: practica_id 14 ('img002 ') es un duplicado mal cargado de la
             practica_id 7 ('IMG002', Ecografía abdominal): minúscula, espacio
             al final y descripción sin tilde. El GROUP BY los agrupa porque la
             collation no distingue mayúsculas e ignora los espacios finales.
             La práctica 14 es usada en ConvenioPracticas (convenio_practica_id 22)
             y en PresupuestoDetalle (detalle_id 34).
   Acción: se conserva la práctica 7 (registro original y con formato correcto).
           En ConvenioPracticas se elimina la fila 22 (ver CP4) y en
           PresupuestoDetalle se reasigna el detalle 34 a la práctica 7 (ver PD4).
           Después se elimina la práctica 14. */
SELECT codigo_practica, COUNT(*) AS cantidad
FROM Practicas
GROUP BY codigo_practica
HAVING COUNT(*) > 1;

SELECT * FROM Practicas WHERE codigo_practica = 'IMG002';
SELECT * FROM ConvenioPracticas WHERE practica_id = 14;
SELECT * FROM PresupuestoDetalle WHERE practica_id = 14;

/* PR3. Qué reviso: valores distintos en especialidad
   Hallazgo: practica_id 14 tiene 'Diag. por imagenes' (abreviada y sin tildes).
   Acción: se resuelve al eliminar la práctica 14 (ver PR2). */
SELECT especialidad, COUNT(*) AS cantidad
FROM Practicas
GROUP BY especialidad;

/* PR4. Qué reviso: valores distintos en complejidad
   Hallazgo: practica_id 15 tiene complejidad NULL.
             practica_id 14 tiene 'media' en minúscula, pero el GROUP BY
             no lo muestra porque la collation de la base no distingue
             mayúsculas (CI). Se detecta con COLLATE.
   Acción: el NULL se resuelve en PR1.
           La minúscula se resuelve al eliminar la práctica 14 (ver PR2). */
SELECT complejidad COLLATE Latin1_General_CS_AS AS complejidad, COUNT(*) AS cantidad
FROM Practicas
GROUP BY complejidad COLLATE Latin1_General_CS_AS;


/* =====================================================
   TABLA: Afiliados
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'Afiliados';
SELECT * FROM Afiliados;

/* Tablas relacionadas con Afiliados (para evaluar el impacto de la limpieza) */
SELECT OBJECT_NAME(parent_object_id) AS tabla_que_usa,
       OBJECT_NAME(referenced_object_id) AS tabla_referenciada
FROM sys.foreign_keys
WHERE OBJECT_NAME(parent_object_id) = 'Afiliados'
   OR OBJECT_NAME(referenced_object_id) = 'Afiliados';

/* AF1. Qué reviso: números de afiliado duplicados
   Hallazgo: AF-000101 está cargado dos veces (afiliado_id 1 y 17),
             con los mismos datos. El id 17 es usado por el presupuesto_id 33.
   Acción: se conserva el id 1 (registro original).
           Reasignar el presupuesto 33 al afiliado_id 1 (ver PS11)
           y después eliminar el id 17. */
SELECT nro_afiliado, COUNT(*) AS cantidad
FROM Afiliados
GROUP BY nro_afiliado
HAVING COUNT(*) > 1;

SELECT * FROM Afiliados WHERE nro_afiliado = 'AF-000101';
SELECT * FROM Presupuestos WHERE afiliado_id = 17;

/* AF2. Qué reviso: valores nulos o vacíos en nro_afiliado, plan_id y fecha_alta
        (nro_afiliado es NOT NULL según sp_help, solo se buscan vacíos)
   Hallazgo: afiliado_id 12 tiene plan_id NULL.
             afiliado_id 20 tiene fecha_alta NULL.
   Acción: se consultan los datos con el sector correspondiente (simulado)
           para actualizarlos. */
SELECT *
FROM Afiliados
WHERE nro_afiliado = ''
   OR plan_id IS NULL
   OR fecha_alta IS NULL;

/* AF3. Qué reviso: fechas de alta posteriores a la fecha actual
   Hallazgo: afiliado_id 14 tiene fecha_alta 2026-11-20 (fecha futura).
             Probable error de carga en el mes.
   Acción: verificar la fecha correcta con el sector correspondiente (simulado)
           y actualizarla. */
SELECT *
FROM Afiliados
WHERE fecha_alta > GETDATE();

/* AF4. Qué reviso: formato del nro_afiliado (esperado: AF-000000, 9 caracteres)
   Hallazgo: afiliado_id 11 tiene nro_afiliado 'af000111':
             en minúscula y sin guion.
   Acción: normalizar a 'AF-000111'. */
SELECT afiliado_id, nro_afiliado, LEN(nro_afiliado) AS largo
FROM Afiliados
WHERE LEN(nro_afiliado) <> 9;

/* AF5. Qué reviso: validez del plan asignado a cada afiliado
   Hallazgo: afiliado_id 11 está asignado al plan_id 5 ('plan integral '),
             que es un duplicado mal escrito del plan_id 2 ('Plan Integral').
             afiliado_id 9 está en el plan_id 4 ('Plan Joven', inactivo),
             pero el afiliado también está inactivo: es coherente, no es error.
   Acción: reasignar el afiliado 11 al plan_id 2.
           El plan duplicado se trata en PL1.
   Nota: no se verifican planes inexistentes porque la FK con Planes lo impide. */
SELECT a.afiliado_id, a.nro_afiliado, a.activo AS afiliado_activo,
       p.plan_id, p.nombre_plan, p.activo AS plan_activo
FROM Afiliados a
LEFT JOIN Planes p ON a.plan_id = p.plan_id;


/* =====================================================
   TABLA: Convenios
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'Convenios';
SELECT * FROM Convenios;

/* Tablas relacionadas con Convenios (para evaluar el impacto de la limpieza) */
SELECT OBJECT_NAME(parent_object_id) AS tabla_que_usa,
       OBJECT_NAME(referenced_object_id) AS tabla_referenciada
FROM sys.foreign_keys
WHERE OBJECT_NAME(parent_object_id) = 'Convenios'
   OR OBJECT_NAME(referenced_object_id) = 'Convenios';

/* CV1. Qué reviso: números de convenio duplicados
   Hallazgo: no se encontraron duplicados.
   Acción: ninguna. */
SELECT nro_convenio, COUNT(*) AS cantidad
FROM Convenios
GROUP BY nro_convenio
HAVING COUNT(*) > 1;

/* CV2. Qué reviso: valores nulos o vacíos en prestador_id, fecha_inicio y estado
   Hallazgo: convenio_id 9 tiene estado NULL.
   Acción: consultar el estado con el área de contrataciones (simulado)
           y actualizarlo. */
SELECT *
FROM Convenios
WHERE prestador_id IS NULL
   OR fecha_inicio IS NULL
   OR estado IS NULL OR estado = '';

/* CV3. Qué reviso: coherencia entre fecha_inicio y fecha_fin
   Hallazgo: convenio_id 8 tiene fecha_inicio (2025-09-01) posterior
             a fecha_fin (2025-08-31). Probable error de carga.
   Acción: consultar las fechas correctas con el área de contrataciones
           (simulado) y corregirlas. */
SELECT *
FROM Convenios
WHERE fecha_inicio > fecha_fin;

/* CV4. Qué reviso: valores distintos en estado
        (COLLATE para distinguir mayúsculas)
   Hallazgo: convenio_id 6 tiene estado 'activo' en minúscula.
             (El NULL del convenio_id 9 ya está en CV2.)
   Acción: normalizar a 'Activo'. */
SELECT estado COLLATE Latin1_General_CS_AS AS estado, COUNT(*) AS cantidad
FROM Convenios
GROUP BY estado COLLATE Latin1_General_CS_AS;

/* CV5. Qué reviso: convenios de prestadores inactivos
   Hallazgo: convenio_id 7 está en estado 'Activo', pero su prestador
             (prestador_id 8, Kinesio Integral Sur) está inactivo.
   Acción: consultar con el área de contrataciones (simulado) si corresponde
           dar de baja el convenio (cargar fecha_fin) o reactivar al prestador. */
SELECT c.convenio_id, c.nro_convenio, c.estado,
       p.prestador_id, p.razon_social, p.activo AS prestador_activo
FROM Convenios c
JOIN Prestadores p ON c.prestador_id = p.prestador_id
WHERE p.activo = 0;

/* CV6. Qué reviso: convenios vencidos por fecha que figuran como 'Activo'
   Hallazgo: convenio_id 3 (vencido el 2025-12-31) y convenio_id 6 (vencido el
             2026-06-30) figuran como 'Activo'. El convenio_id 8 también aparece,
             pero por el error de fechas de CV3.
   Acción: no se modifica. El estado indica la situación administrativa
           (activo/suspendido); la vigencia se determina por las fechas.
           Las consultas de negocio deben filtrar por fecha, no solo por estado. */
SELECT *
FROM Convenios
WHERE fecha_fin < GETDATE();


/* =====================================================
   TABLA: ConvenioPracticas
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'ConvenioPracticas';
SELECT * FROM ConvenioPracticas;

/* CP1. Qué reviso: valores nulos en campos críticos (convenio, práctica y valor convenido)
        (requiere_autorizacion es NOT NULL según la estructura, no se verifica)
   Hallazgo: convenio_practica_id 34 (convenio 8, práctica 7) y
             convenio_practica_id 37 (convenio 9, práctica 4) tienen valor_convenido NULL.
             Sin ese valor no se puede comparar lo que presupuesta el prestador
             contra lo convenido.
   Acción: se consultan los valores convenidos con el sector correspondiente (simulado)
           y se actualizan. */
SELECT *
FROM ConvenioPracticas
WHERE convenio_id IS NULL
   OR practica_id IS NULL
   OR valor_convenido IS NULL;

/* CP2. Qué reviso: misma práctica cargada más de una vez en el mismo convenio
   Hallazgo: convenio_practica_id 31 y 32 tienen el mismo convenio (7) y la misma
             práctica (13), pero distinto valor_convenido (8500 y 9200).
   Acción: el área de contrataciones (simulado) informa que el valor correcto es
           el del id 31. Se elimina el id 32. La tabla no es referenciada por
           otras tablas, por lo que la eliminación no afecta otros registros.
   Lógica:
     1. La CTE identifica los pares convenio-práctica que aparecen más de una vez.
     2. Se cruzan esos pares con la tabla original para ver las filas completas
        y comparar en qué difieren (valor convenido, requiere autorización).
     3. Se ordena por convenio y práctica para que las filas repetidas queden juntas. */
WITH Duplicados AS (
    SELECT convenio_id, practica_id
    FROM ConvenioPracticas
    GROUP BY convenio_id, practica_id
    HAVING COUNT(*) > 1
)
SELECT cp.*
FROM ConvenioPracticas cp
JOIN Duplicados d
  ON cp.convenio_id = d.convenio_id
 AND cp.practica_id = d.practica_id
ORDER BY cp.convenio_id, cp.practica_id;

/* CP3. Qué reviso: valores convenidos fuera de lógica (cero, negativos o desproporcionados)
   Hallazgo: no se encontraron valores en cero, negativos ni desproporcionados.
             Las diferencias de valor entre convenios para una misma práctica
             son leves y esperables (cada prestador negocia su valor).
   Acción: ninguna. */
SELECT p.descripcion,
       MIN(cp.valor_convenido) AS valor_minimo,
       MAX(cp.valor_convenido) AS valor_maximo
FROM ConvenioPracticas cp
INNER JOIN Practicas p ON cp.practica_id = p.practica_id
GROUP BY p.descripcion
ORDER BY p.descripcion;

/* CP4. Qué reviso: prácticas duplicadas (mismo código, distinto id) dentro de un mismo convenio
   Hallazgo: en el convenio 4, la Ecografía abdominal está cargada dos veces:
             convenio_practica_id 19 (practica_id 7, no requiere autorización) y
             convenio_practica_id 22 (practica_id 14, sí requiere autorización).
             Es consecuencia del duplicado detectado en PR2, y además las filas
             se contradicen en requiere_autorizacion.
   Acción: el área de contrataciones (simulado) confirma que en la renovación del
           convenio la ecografía dejó de requerir autorización (fila 19 correcta).
           Se elimina la fila 22. No se reasigna a la práctica 7 porque esa
           combinación ya existe y generaría un duplicado como el de CP2.
   Lógica:
     1. Se agrupa por convenio y código de práctica (no por id), para detectar
        prácticas duplicadas con distinto id.
     2. COUNT(DISTINCT requiere_autorizacion) indica si las filas repetidas
        se contradicen (valor 2). */
SELECT cp.convenio_id,
       p.codigo_practica,
       COUNT(*) AS cantidad,
       COUNT(DISTINCT cp.requiere_autorizacion) AS criterios_distintos
FROM ConvenioPracticas cp
INNER JOIN Practicas p ON cp.practica_id = p.practica_id
GROUP BY cp.convenio_id, p.codigo_practica
HAVING COUNT(*) > 1;

/* CP5. Qué reviso: regla de negocio. Prácticas de complejidad Alta que no requieren autorización
   Hallazgo: no se encontraron. Todas las prácticas de complejidad Alta
             requieren autorización en todos los convenios.
   Acción: ninguna. */
SELECT cp.convenio_practica_id,
       cp.convenio_id,
       p.descripcion,
       p.complejidad,
       cp.requiere_autorizacion
FROM ConvenioPracticas cp
INNER JOIN Practicas p ON cp.practica_id = p.practica_id
WHERE p.complejidad = 'Alta'
  AND cp.requiere_autorizacion = 0;


/* =====================================================
   TABLA: Presupuestos
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'Presupuestos';
SELECT * FROM Presupuestos;

/* PS1. Qué reviso: valores nulos o vacíos en campos clave
   Hallazgo: presupuesto_id 23 tiene estado NULL.
             presupuesto_id 39 tiene canal_ingreso NULL.
   Acción: presupuesto 23: verificar el estado con el sector correspondiente
           (simulado) y actualizarlo.
           presupuesto 39: no se puede determinar el canal de ingreso; se
           completa como 'No informado' para no perder el registro. */
SELECT *
FROM Presupuestos
WHERE nro_presupuesto = ''
   OR prestador_id IS NULL
   OR afiliado_id IS NULL
   OR fecha_recepcion IS NULL
   OR canal_ingreso IS NULL OR canal_ingreso = ''
   OR estado IS NULL OR estado = '';

/* PS2. Qué reviso: números de presupuesto duplicados
   Hallazgo: PRE-2026-0111 está cargado dos veces (presupuesto_id 16 y 17),
             con los mismos datos. Cada uno tiene su propia línea de detalle
             (misma práctica y mismo valor), por lo que el presupuesto
             figura duplicado también en PresupuestoDetalle.
   Acción: se conserva el presupuesto_id 16 (registro original).
           Primero se elimina el detalle del presupuesto 17 y después el
           presupuesto 17 (la FK de PresupuestoDetalle impide hacerlo al revés). */
SELECT nro_presupuesto, COUNT(*) AS cantidad
FROM Presupuestos
GROUP BY nro_presupuesto
HAVING COUNT(*) > 1;

SELECT * FROM Presupuestos WHERE nro_presupuesto = 'PRE-2026-0111';
SELECT * FROM PresupuestoDetalle WHERE presupuesto_id IN (16, 17);

/* PS3. Qué reviso: formato del nro_presupuesto (esperado: PRE-0000-0000)
   Hallazgo: presupuesto_id 35 tiene un espacio al principio (' PRE-2026-0129').
             El GROUP BY de PS2 no lo detecta como problema porque no se duplica.
   Acción: quitar el espacio con TRIM. */
SELECT presupuesto_id, nro_presupuesto
FROM Presupuestos
WHERE nro_presupuesto NOT LIKE 'PRE-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9]';

/* PS4. Qué reviso: fechas de recepción posteriores a la fecha actual
   Hallazgo: presupuesto_id 34 (PRE-2026-0128) tiene fecha_recepcion 2026-12-01
             (fecha futura). Probable error de carga en el mes.
   Acción: verificar la fecha real de recepción con el sector correspondiente
           (simulado) y corregirla. */
SELECT presupuesto_id, nro_presupuesto, fecha_recepcion
FROM Presupuestos
WHERE fecha_recepcion > GETDATE();

/* PS5. Qué reviso: valores distintos en estado
        (COLLATE para distinguir mayúsculas; DATALENGTH para detectar
         espacios al final, que el GROUP BY no muestra)
   Hallazgo: presupuesto_id 8 tiene 'pendiente' en minúscula.
             presupuesto_id 27 tiene 'Pendiente ' con un espacio al final.
             presupuesto_id 20 tiene 'En analisis' sin tilde.
             (El NULL del presupuesto_id 23 ya está en PS1.)
   Acción: normalizar a los valores válidos: 'Pendiente' y 'En análisis'. */
SELECT estado COLLATE Latin1_General_CS_AS AS estado, COUNT(*) AS cantidad
FROM Presupuestos
GROUP BY estado COLLATE Latin1_General_CS_AS;

SELECT presupuesto_id, estado
FROM Presupuestos
WHERE DATALENGTH(estado) <> DATALENGTH(TRIM(estado));

/* PS6. Qué reviso: valores distintos en canal_ingreso
   Hallazgo: presupuesto_id 12 tiene 'mail' en minúscula.
             presupuesto_id 36 tiene 'E-mail', otra forma de escribir el mismo canal.
             (El NULL del presupuesto_id 39 ya está en PS1.)
   Acción: normalizar ambos a 'Mail'. */
SELECT canal_ingreso COLLATE Latin1_General_CS_AS AS canal_ingreso, COUNT(*) AS cantidad
FROM Presupuestos
GROUP BY canal_ingreso COLLATE Latin1_General_CS_AS;

/* PS7. Qué reviso: presupuestos de afiliados dados de baja
   Hallazgo: presupuesto_id 24 (afiliado_id 9) y presupuesto_id 27 (afiliado_id 15)
             pertenecen a afiliados inactivos.
             La tabla Afiliados no registra la fecha de baja, por lo que no se
             puede determinar si el presupuesto se recibió antes o después
             de la baja (ver OD3).
   Acción: no se modifican los datos. Según el circuito habitual, los presupuestos
           de afiliados inactivos se derivan a auditoría médica, que evalúa el caso
           (por ejemplo, una baja reciente por fallecimiento) y define si se
           rechaza o no. */
SELECT p.presupuesto_id,
       p.nro_presupuesto,
       p.fecha_recepcion,
       p.estado,
       a.afiliado_id,
       a.activo
FROM Presupuestos p
INNER JOIN Afiliados a ON p.afiliado_id = a.afiliado_id
WHERE a.activo = 0;

/* PS8. Qué reviso: presupuestos de prestadores dados de baja
   Hallazgo: presupuesto_id 20 (PRE-2026-0114) pertenece al prestador_id 8
             (Kinesio Integral Sur), que está inactivo, y figura 'En analisis'.
             Su convenio sigue en estado 'Activo' (ver CV5), lo que explicaría
             por qué el presupuesto ingresó al circuito de análisis.
   Acción: a diferencia de PS7, no corresponde una evaluación médica. Se consulta
           al área de contrataciones (simulado) para confirmar la baja del
           prestador; si se confirma, se rechaza el presupuesto informando
           el motivo y se regulariza el convenio (CV5). */
SELECT p.presupuesto_id,
       p.nro_presupuesto,
       p.fecha_recepcion,
       p.estado,
       pr.prestador_id,
       pr.activo
FROM Presupuestos p
INNER JOIN Prestadores pr ON p.prestador_id = pr.prestador_id
WHERE pr.activo = 0;

/* PS9. Qué reviso: presupuestos sin líneas de detalle
   Hallazgo: presupuesto_id 30 (PRE-2026-0124, prestador_id 6, afiliado_id 3)
             no tiene ninguna línea en PresupuestoDetalle. Figura como 'Pendiente',
             pero sin prácticas no se puede analizar ni comparar contra el convenio.
   Acción: no se elimina. Se solicita al prestador (simulado) el detalle de las
           prácticas presupuestadas. Hasta recibirlo, se excluye de la consulta
           de detección por falta de información.
   Lógica:
     1. El LEFT JOIN trae todos los presupuestos, tengan detalle o no.
     2. Cuando no hay detalle, las columnas de PresupuestoDetalle quedan en NULL;
        el WHERE se queda solo con esos casos. */
SELECT p.presupuesto_id,
       p.nro_presupuesto,
       p.prestador_id,
       p.afiliado_id,
       p.estado
FROM Presupuestos p
LEFT JOIN PresupuestoDetalle pd ON p.presupuesto_id = pd.presupuesto_id
WHERE pd.presupuesto_id IS NULL;

/* PS10. Qué reviso: presupuestos recibidos antes de la fecha de alta del afiliado
   Hallazgo: presupuesto_id 29 (recibido el 2026-10-13) pertenece al afiliado_id 14,
             cuya fecha_alta es 2026-11-20. Es consecuencia del error detectado
             en AF3 (fecha de alta futura).
             El presupuesto_id 23 no se puede evaluar porque su afiliado (id 20)
             tiene fecha_alta NULL (ver AF2).
   Acción: se resuelve al corregir la fecha de alta del afiliado 14 (AF3).
           Después de la limpieza, volver a ejecutar este control para confirmarlo. */
SELECT p.presupuesto_id,
       p.fecha_recepcion,
       a.afiliado_id,
       a.fecha_alta
FROM Presupuestos p
INNER JOIN Afiliados a ON p.afiliado_id = a.afiliado_id
WHERE p.fecha_recepcion < a.fecha_alta;

/* PS11. Qué reviso: presupuestos asociados a registros duplicados
   Hallazgo: presupuesto_id 18 está asociado al prestador_id 7, duplicado del
             prestador_id 2 (Clínica Puerto Austral, ver P5).
             presupuesto_id 33 está asociado al afiliado_id 17, duplicado del
             afiliado_id 1 (ver AF1).
             Si no se corrige, el presupuesto 18 figuraría como de un prestador
             sin convenio, aunque el prestador 2 sí tiene convenio vigente.
   Acción: reasignar el presupuesto 18 al prestador_id 2 y el presupuesto 33
           al afiliado_id 1, antes de eliminar los duplicados. */
SELECT presupuesto_id, nro_presupuesto, prestador_id, afiliado_id
FROM Presupuestos
WHERE prestador_id = 7
   OR afiliado_id = 17;

/* PS12. Qué reviso: coherencia entre observaciones y estado
   Hallazgo: las observaciones cargadas son coherentes con el estado
             de cada presupuesto.
   Acción: ninguna. */
SELECT presupuesto_id, nro_presupuesto, estado, observaciones
FROM Presupuestos
WHERE observaciones IS NOT NULL;


/* =====================================================
   TABLA: PresupuestoDetalle
   ===================================================== */

/* Estructura de la tabla y vista general de los datos */
EXEC sp_help 'PresupuestoDetalle';
SELECT * FROM PresupuestoDetalle;

/* PD1. Qué reviso: valores nulos en campos críticos (presupuesto, práctica y valor unitario)
        (cantidad es NOT NULL según la estructura, no se verifica)
   Hallazgo: detalle_id 55 (presupuesto_id 40, práctica 5 - Hormona tiroidea)
             tiene valor_unitario NULL.
   Acción: solicitar el valor al prestador (simulado). No se completa con el
           valor convenido, porque valor_unitario representa lo que presupuesta
           el prestador y es el dato que se compara contra el convenio. */
SELECT *
FROM PresupuestoDetalle
WHERE presupuesto_id IS NULL
   OR practica_id IS NULL
   OR valor_unitario IS NULL;

/* PD2. Qué reviso: cantidades y valores unitarios imposibles o sospechosos
   Hallazgo: detalle_id 41 (presupuesto_id 31, práctica 3 - Glucemia) tiene cantidad 0.
             detalle_id 42 (presupuesto_id 32, práctica 1 - Consulta médica) tiene
             valor_unitario negativo (-14500). Probable error de signo en la carga.
             No se encontraron valores unitarios en 0.
   Acción: consultar al prestador (simulado) la cantidad correcta del detalle 41
           y confirmar el valor del detalle 42 para corregir el signo.
           Criterio: un valor negativo es siempre un error; un valor en 0 se
           verifica caso por caso (puede corresponder a una práctica bonificada
           o incluida en un módulo). */
SELECT *
FROM PresupuestoDetalle
WHERE cantidad <= 0
   OR valor_unitario <= 0;

/* PD3. Qué reviso: misma práctica cargada más de una vez en el mismo presupuesto
   Hallazgo: detalle_id 53 y 54 (presupuesto_id 39, práctica 2 - Hemograma completo)
             son idénticos: misma cantidad (1) y mismo valor (7800).
   Acción: se confirma con el prestador (simulado) que se trata de una carga
           duplicada y no de dos prácticas. Se elimina el detalle_id 54.
           PresupuestoDetalle no es referenciada por otras tablas, por lo que
           la eliminación no afecta otros registros.
   Lógica:
     1. La CTE identifica los pares presupuesto-práctica que aparecen más de una vez.
     2. Se cruzan con la tabla original para ver las filas completas y compararlas. */
WITH Duplicado AS (
    SELECT presupuesto_id, practica_id
    FROM PresupuestoDetalle
    GROUP BY presupuesto_id, practica_id
    HAVING COUNT(*) > 1
)
SELECT pd.*
FROM PresupuestoDetalle pd
JOIN Duplicado d
  ON pd.presupuesto_id = d.presupuesto_id
 AND pd.practica_id = d.practica_id
ORDER BY pd.presupuesto_id, pd.practica_id;

/* PD4. Qué reviso: uso de la práctica duplicada (practica_id 14, ver PR2) en el detalle
   Hallazgo: detalle_id 34 (presupuesto_id 25, Nexoimagen) usa la práctica 14,
             duplicado de la práctica 7 (Ecografía abdominal).
             Si no se corrige, el presupuesto se cruza con la fila del convenio 4
             que indica que requiere autorización (eliminada en CP4), cuando la
             práctica correcta no la requiere.
   Acción: reasignar el detalle_id 34 a la práctica 7. A diferencia de CP4, se puede
           reasignar porque el presupuesto 25 no tiene otra línea con la práctica 7.
           Después se puede eliminar la práctica 14 (PR2). */
SELECT *
FROM PresupuestoDetalle
WHERE practica_id = 14;


/* =====================================================
   OBSERVACIONES DE DISEÑO
   Problemas de la estructura que hoy no generan errores
   en los datos, pero podrían generarlos a futuro.
   ===================================================== */

/* OD1. Qué reviso: columnas FK que aceptan NULL
   Observación: las FK no tienen NOT NULL, por lo que se pueden cargar
                registros sin su relación (ej.: un convenio sin prestador).
                Ya ocurrió en Afiliados (ver AF2: afiliado_id 12 sin plan).
   Acción: después de la limpieza, cambiar a NOT NULL las FK obligatorias
           con ALTER TABLE ... ALTER COLUMN. */
SELECT TABLE_NAME, COLUMN_NAME, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME LIKE '%_id'
  AND IS_NULLABLE = 'YES';

/* OD2. Qué reviso: control de modificaciones sobre datos de negocio
   Observación: las FK y el NOT NULL garantizan que los datos sean válidos,
                pero no impiden cambios incorrectos con valores válidos
                (ej.: reasignar un convenio a otro prestador existente).
   Acción: a futuro, definir roles y permisos (GRANT/DENY) y evaluar
           auditoría de cambios en tablas sensibles como Convenios. */

/* OD3. Qué reviso: historial de estado de afiliados y prestadores
   Observación: Afiliados y Prestadores solo registran si están activos (1/0),
                sin fecha de baja. No se puede saber si un presupuesto se recibió
                cuando el afiliado o el prestador todavía estaban activos.
   Acción: a futuro, agregar una columna fecha_baja en ambas tablas. */
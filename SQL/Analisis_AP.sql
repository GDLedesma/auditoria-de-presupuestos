/* =====================================================
   04 - ANÁLISIS: DETECCIÓN DE PRESUPUESTOS
   Proyecto: Auditoría de presupuestos vs convenios
   Objetivo: clasificar cada línea de presupuesto según
             el convenio vigente del prestador a la fecha
             de recepción, para detectar presupuestos de
             prácticas convenidas que no requerían
             autorización.
   Resultado: vista vw_AnalisisPresupuestos, usada como
              origen de datos en Power BI.
   Se ejecuta sobre la base ya limpia (ver Limpieza_AP.sql).
   ===================================================== */

USE AuditoriaPresupuestos;


/* =====================================================
   CONSTRUCCIÓN DE LA CONSULTA, PASO A PASO
   ===================================================== */

/* -----------------------------------------------------
   Paso 1: cada línea de presupuesto con los datos de su
   presupuesto (prestador y fecha) y de su práctica.
   Resultado esperado: 53 filas (una por línea de detalle).
   ----------------------------------------------------- */
SELECT
	pd.detalle_id,
	pd.presupuesto_id,
	p.nro_presupuesto,
	p.prestador_id,
	p.fecha_recepcion,
	pr.practica_id,
	pr.descripcion,
	pd.cantidad,
	pd.valor_unitario
FROM PresupuestoDetalle pd
INNER JOIN Presupuestos p ON pd.presupuesto_id = p.presupuesto_id
INNER JOIN Practicas pr ON pd.practica_id = pr.practica_id;

/* -----------------------------------------------------
   Paso 2: + convenio vigente del prestador a la fecha
   de recepción del presupuesto.
   Un prestador puede tener varios convenios en el tiempo
   (ej.: Nexoimagen tiene uno vencido y su renovación), por
   lo que el JOIN no es solo por prestador: también controla
   que la fecha caiga dentro de la vigencia y que el convenio
   no esté suspendido.
   Es LEFT JOIN para conservar los presupuestos sin convenio
   vigente (quedan con convenio_id NULL).
   Resultado esperado: 53 filas, 9 sin convenio vigente.
   ----------------------------------------------------- */
SELECT
	pd.detalle_id,
	pd.presupuesto_id,
	p.nro_presupuesto,
	p.prestador_id,
	p.fecha_recepcion,
	pr.practica_id,
	pr.descripcion,
	pd.cantidad,
	pd.valor_unitario,
	c.convenio_id,
	c.fecha_inicio,
	c.fecha_fin
FROM PresupuestoDetalle pd
INNER JOIN Presupuestos p ON pd.presupuesto_id = p.presupuesto_id
INNER JOIN Practicas pr ON pd.practica_id = pr.practica_id
LEFT JOIN Convenios c ON p.prestador_id = c.prestador_id
                     AND p.fecha_recepcion >= c.fecha_inicio
                     AND (c.fecha_fin IS NULL OR p.fecha_recepcion <= c.fecha_fin)
                     AND c.estado != 'Suspendido';

/* -----------------------------------------------------
   Paso 3: + práctica dentro de ese convenio (si está
   incluida, si requiere autorización y su valor convenido).
   LEFT JOIN: si la práctica no está en el convenio, las
   columnas de ConvenioPracticas quedan en NULL.
   Resultado esperado: 53 filas, 12 con datos de
   ConvenioPracticas en NULL (9 sin convenio + 3 prácticas
   no incluidas en el convenio).
   ----------------------------------------------------- */
SELECT
	pd.detalle_id,
	pd.presupuesto_id,
	p.nro_presupuesto,
	p.prestador_id,
	p.fecha_recepcion,
	pr.practica_id,
	pr.descripcion,
	pd.cantidad,
	pd.valor_unitario,
	c.convenio_id,
	c.fecha_inicio,
	c.fecha_fin,
	cp.requiere_autorizacion,
	cp.valor_convenido
FROM PresupuestoDetalle pd
INNER JOIN Presupuestos p ON pd.presupuesto_id = p.presupuesto_id
INNER JOIN Practicas pr ON pd.practica_id = pr.practica_id
LEFT JOIN Convenios c ON p.prestador_id = c.prestador_id
                     AND p.fecha_recepcion >= c.fecha_inicio
                     AND (c.fecha_fin IS NULL OR p.fecha_recepcion <= c.fecha_fin)
                     AND c.estado != 'Suspendido'
LEFT JOIN ConvenioPracticas cp ON c.convenio_id = cp.convenio_id
                              AND cp.practica_id = pr.practica_id;

/* -----------------------------------------------------
   Paso 4: clasificación con CASE (ver la vista).
   El orden de los WHEN importa: el CASE se queda con la
   primera condición que se cumple.
     1. Sin convenio vigente: no hay convenio.
     2. Práctica no convenida: hay convenio, pero la
        práctica no está incluida.
     3. No requería autorización: convenida y sin autorización.
     4. Requiere autorización: convenida y con autorización.
   ----------------------------------------------------- */


/* =====================================================
   VISTA: vw_AnalisisPresupuestos
   Una fila por línea de presupuesto, con:
   - el convenio vigente del prestador a la fecha de recepción
   - si la práctica está incluida en ese convenio, si requiere
     autorización y su valor convenido
   - categoria: Sin convenio vigente / Práctica no convenida /
                No requería autorización / Requiere autorización
   - diferencia_valor: lo presupuestado menos lo convenido
   - monto_total: cantidad por valor unitario
   Origen de datos del tablero de Power BI.
   Nota: el CREATE VIEW se ejecuta solo, seleccionando
   únicamente este bloque.
   ===================================================== */
CREATE OR ALTER VIEW vw_AnalisisPresupuestos AS
SELECT
	pd.detalle_id,
	pd.presupuesto_id,
	p.nro_presupuesto,
	p.prestador_id,
	prest.razon_social,
	p.fecha_recepcion,
	pr.practica_id,
	pr.descripcion,
	pd.cantidad,
	pd.valor_unitario,
	c.convenio_id,
	c.fecha_inicio,
	c.fecha_fin,
	cp.requiere_autorizacion,
	cp.valor_convenido,
	CASE
		WHEN c.convenio_id IS NULL THEN 'Sin convenio vigente'
		WHEN cp.requiere_autorizacion IS NULL THEN 'Práctica no convenida'
		WHEN cp.requiere_autorizacion = 0 THEN 'No requería autorización'
		WHEN cp.requiere_autorizacion = 1 THEN 'Requiere autorización'
		ELSE 'Revisar'
	END AS categoria,
	pd.valor_unitario - cp.valor_convenido AS diferencia_valor,
	pd.cantidad * pd.valor_unitario AS monto_total
FROM PresupuestoDetalle pd
INNER JOIN Presupuestos p ON pd.presupuesto_id = p.presupuesto_id
INNER JOIN Practicas pr ON pd.practica_id = pr.practica_id
INNER JOIN Prestadores prest ON p.prestador_id = prest.prestador_id
LEFT JOIN Convenios c ON p.prestador_id = c.prestador_id
                     AND p.fecha_recepcion >= c.fecha_inicio
                     AND (c.fecha_fin IS NULL OR p.fecha_recepcion <= c.fecha_fin)
                     AND c.estado != 'Suspendido'
LEFT JOIN ConvenioPracticas cp ON c.convenio_id = cp.convenio_id
                              AND cp.practica_id = pr.practica_id;


/* =====================================================
   VERIFICACIÓN DE LA VISTA
   ===================================================== */

/* Debe devolver 53 filas */
SELECT * FROM vw_AnalisisPresupuestos;


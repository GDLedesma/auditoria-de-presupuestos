/* =====================================================
   01 - CREACIÓN DE TABLAS Y CARGA DE DATOS
   Proyecto: Auditoría de presupuestos vs convenios
   Objetivo: crear la base de datos, sus 8 tablas y
             cargar los datos de ejemplo.
   Tablas: Planes, Prestadores, Practicas, Afiliados,
           Convenios, ConvenioPracticas, Presupuestos
           y PresupuestoDetalle.
   IMPORTANTE: todos los datos son FICTICIOS. Prestadores,
   CUIT, afiliados, códigos de práctica y valores fueron
   inventados con fines de práctica y no representan a
   ninguna institución real.
   Los datos incluyen errores intencionales (duplicados,
   nulos, formatos inconsistentes, fechas imposibles)
   para simular una base real. Se detectan en
   Exploracion_AP.sql y se corrigen en Limpieza_AP.sql.
   ===================================================== */

IF DB_ID('AuditoriaPresupuestos') IS NULL
    CREATE DATABASE AuditoriaPresupuestos;

USE AuditoriaPresupuestos;

CREATE TABLE Planes (
    plan_id      INT IDENTITY(1,1) PRIMARY KEY,
    nombre_plan  VARCHAR(50) NOT NULL,
    activo       BIT DEFAULT 1
);

CREATE TABLE Prestadores (
    prestador_id    INT IDENTITY(1,1) PRIMARY KEY,
    razon_social    VARCHAR(150) NOT NULL,
    cuit            VARCHAR(13) NOT NULL,
    tipo_prestador  VARCHAR(30) NOT NULL,
    localidad       VARCHAR(80),
    activo          BIT DEFAULT 1,
    fecha_alta      DATE
);

CREATE TABLE Practicas (
    practica_id      INT IDENTITY(1,1) PRIMARY KEY,
    codigo_practica  VARCHAR(10) NOT NULL,
    descripcion      VARCHAR(200) NOT NULL,
    especialidad     VARCHAR(60),
    complejidad      VARCHAR(10)
);

CREATE TABLE Afiliados (
    afiliado_id   INT IDENTITY(1,1) PRIMARY KEY,
    nro_afiliado  VARCHAR(15) NOT NULL,
    plan_id       INT FOREIGN KEY REFERENCES Planes(plan_id),
    fecha_alta    DATE,
    activo        BIT DEFAULT 1
);

CREATE TABLE Convenios (
    convenio_id   INT IDENTITY(1,1) PRIMARY KEY,
    prestador_id  INT FOREIGN KEY REFERENCES Prestadores(prestador_id),
    nro_convenio  VARCHAR(20) NOT NULL,
    fecha_inicio  DATE NOT NULL,
    fecha_fin     DATE,
    estado        VARCHAR(15)
);

CREATE TABLE ConvenioPracticas (
    convenio_practica_id   INT IDENTITY(1,1) PRIMARY KEY,
    convenio_id            INT FOREIGN KEY REFERENCES Convenios(convenio_id),
    practica_id            INT FOREIGN KEY REFERENCES Practicas(practica_id),
    requiere_autorizacion  BIT NOT NULL DEFAULT 0,
    valor_convenido        DECIMAL(12,2)
);

CREATE TABLE Presupuestos (
    presupuesto_id   INT IDENTITY(1,1) PRIMARY KEY,
    nro_presupuesto  VARCHAR(20) NOT NULL,
    prestador_id     INT FOREIGN KEY REFERENCES Prestadores(prestador_id),
    afiliado_id      INT FOREIGN KEY REFERENCES Afiliados(afiliado_id),
    fecha_recepcion  DATE NOT NULL,
    canal_ingreso    VARCHAR(20),
    estado           VARCHAR(30),
    observaciones    VARCHAR(500)
);

CREATE TABLE PresupuestoDetalle (
    detalle_id      INT IDENTITY(1,1) PRIMARY KEY,
    presupuesto_id  INT FOREIGN KEY REFERENCES Presupuestos(presupuesto_id),
    practica_id     INT FOREIGN KEY REFERENCES Practicas(practica_id),
    cantidad        INT NOT NULL,
    valor_unitario  DECIMAL(12,2)
);


--DATOS FICTICIOS

--PLANES
INSERT INTO Planes (nombre_plan, activo) VALUES
('Plan Base', 1),
('Plan Integral', 1),
('Plan Premium', 1),
('Plan Joven', 0),
('plan integral ', 1);

-- PRESTADORES
INSERT INTO Prestadores (razon_social, cuit, tipo_prestador, localidad, activo, fecha_alta) VALUES
('Sanatorio Las Glicinas S.A.', '30-00000001-0', 'Sanatorio', 'Avellaneda', 1, '2024-11-01'),
('Clínica Puerto Austral S.R.L.', '30000000020', 'Clinica', 'Lanus', 1, '2025-02-15'),
('Centro de Diagnóstico Nexoimagen S.A.', '30-00000003-0', 'Centro de diagnóstico', 'Banfield', 1, '2024-05-20'),
('Laboratorio Analítica Ribera S.R.L.', '30-00000004-0', 'Laboratorio', 'Barracas', 1, '2024-12-10'),
('Consultorios Médicos Altamira', '30-00000005-0', 'Consultorio', 'Quilmes', 1, '2026-07-01'),
('SANATORIO LOS ALERCES S.A.', '30-00000006-0', 'SANATORIO', 'Lomas de Zamora', 1, '2023-08-01'),
('Clínica Puerto Austral SRL', '30-00000002-0', 'Clínica', 'Lanús', 1, '2025-02-15'),
('Kinesio Integral Sur', '30-00000008-0', 'Consultorio ', 'Temperley', 0, '2022-04-01'),
('Diagnóstico Médico Riachuelo S.A.', '', 'Centro de Diagnostico', NULL, 1, '2025-09-01'),
('Laboratorio Bioquímico Malvinas', '30-00000010-0', 'Laboratorio', 'Avellaneda ', 1, NULL);

-- PRACTICAS
INSERT INTO Practicas (codigo_practica, descripcion, especialidad, complejidad) VALUES
('CON001', 'Consulta médica en consultorio', 'Clínica médica', 'Baja'),
('LAB001', 'Hemograma completo', 'Laboratorio', 'Baja'),
('LAB002', 'Glucemia', 'Laboratorio', 'Baja'),
('LAB003', 'Perfil lipídico', 'Laboratorio', 'Baja'),
('LAB004', 'Hormona tiroidea (TSH)', 'Laboratorio', 'Baja'),
('IMG001', 'Radiografía de tórax frente y perfil', 'Diagnóstico por imágenes', 'Baja'),
('IMG002', 'Ecografía abdominal', 'Diagnóstico por imágenes', 'Media'),
('IMG003', 'Tomografía computada de cerebro', 'Diagnóstico por imágenes', 'Alta'),
('IMG004', 'Resonancia magnética de rodilla', 'Diagnóstico por imágenes', 'Alta'),
('CAR001', 'Electrocardiograma', 'Cardiología', 'Baja'),
('CAR002', 'Ergometría', 'Cardiología', 'Media'),
('CIR001', 'Artroscopía de rodilla', 'Traumatología', 'Alta'),
('KIN001', 'Sesión de kinesiología', 'Kinesiología', 'Baja'),
('img002 ', 'Ecografia abdominal', 'Diag. por imagenes', 'media'),
('OFT001', 'Fondo de ojo', 'Oftalmología', NULL);

-- AFILIADOS
INSERT INTO Afiliados (nro_afiliado, plan_id, fecha_alta, activo) VALUES
('AF-000101', 1, '2022-03-01', 1),
('AF-000102', 2, '2023-07-15', 1),
('AF-000103', 3, '2021-01-10', 1),
('AF-000104', 1, '2024-09-01', 1),
('AF-000105', 2, '2020-05-20', 1),
('AF-000106', 3, '2023-02-28', 1),
('AF-000107', 1, '2025-06-01', 1),
('AF-000108', 2, '2026-01-15', 1),
('AF-000109', 4, '2019-11-03', 0),
('AF-000110', 2, '2024-02-10', 1),
('af000111', 5, '2025-03-22', 1),
('AF-000112', NULL, '2025-08-08', 1),
('AF-000113', 3, '2022-12-01', 1),
('AF-000114', 1, '2026-11-20', 1),
('AF-000115', 2, '2021-06-30', 0),
('AF-000116', 1, '2023-04-18', 1),
('AF-000101', 1, '2022-03-01', 1),
('AF-000118', 3, '2024-07-07', 1),
('AF-000119', 2, '2025-10-10', 1),
('AF-000120', 1, NULL, 1);

-- CONVENIOS
INSERT INTO Convenios (prestador_id, nro_convenio, fecha_inicio, fecha_fin, estado) VALUES
(1, 'CV-2025-001', '2025-01-01', NULL, 'Activo'),
(2, 'CV-2025-002', '2025-03-01', NULL, 'Activo'),
(3, 'CV-2024-003', '2024-06-01', '2025-12-31', 'Activo'),
(3, 'CV-2026-004', '2026-01-01', NULL, 'Activo'),
(4, 'CV-2025-005', '2025-01-01', NULL, 'Suspendido'),
(6, 'CV-2023-006', '2023-08-01', '2026-06-30', 'activo'),
(8, 'CV-2022-007', '2022-04-01', NULL, 'Activo'),
(9, 'CV-2025-008', '2025-09-01', '2025-08-31', 'Activo'),
(10, 'CV-2026-009', '2026-03-01', NULL, NULL);

-- CONVENIO PRACTICAS
INSERT INTO ConvenioPracticas (convenio_id, practica_id, requiere_autorizacion, valor_convenido) VALUES
(1, 1, 0, 15000), (1, 2, 0, 8000), (1, 3, 0, 4000), (1, 4, 0, 6500),
(1, 6, 0, 22000), (1, 7, 0, 35000), (1, 8, 1, 180000), (1, 10, 0, 12000), (1, 12, 1, 950000),
(2, 1, 0, 14500), (2, 10, 0, 11500), (2, 11, 1, 60000), (2, 13, 0, 9000), (2, 9, 1, 240000),
(3, 6, 0, 20000), (3, 7, 1, 32000), (3, 8, 1, 170000),
(4, 6, 0, 23000), (4, 7, 0, 36000), (4, 8, 1, 185000), (4, 9, 1, 250000), (4, 14, 1, 36000),
(5, 2, 0, 7500), (5, 3, 0, 3800), (5, 4, 0, 6000), (5, 5, 0, 9800),
(6, 1, 0, 13000), (6, 6, 0, 21000), (6, 8, 1, 175000), (6, 12, 1, 900000),
(7, 13, 0, 8500), (7, 13, 0, 9200),
(8, 6, 0, 19500), (8, 7, 0, NULL),
(9, 2, 0, 7800), (9, 3, 0, 3900), (9, 4, 0, NULL), (9, 5, 0, 10200);

-- PRESUPUESTOS
INSERT INTO Presupuestos (nro_presupuesto, prestador_id, afiliado_id, fecha_recepcion, canal_ingreso, estado, observaciones) VALUES
('PRE-2025-0950', 3, 6, '2025-11-15', 'Mail', 'Autorizado', NULL),
('PRE-2025-0987', 6, 13, '2025-12-02', 'Mail', 'Autorizado', NULL),
('PRE-2026-0012', 1, 1, '2026-01-14', 'Mail', 'No requería autorización', NULL),
('PRE-2026-0045', 2, 2, '2026-02-03', 'Portal web', 'Autorizado', NULL),
('PRE-2026-0078', 1, 3, '2026-03-11', 'Mail', 'Rechazado', 'Práctica sin cobertura'),
('PRE-2026-0101', 1, 1, '2026-08-03', 'Mail', 'Pendiente', NULL),
('PRE-2026-0102', 1, 2, '2026-08-05', 'Portal web', 'Autorizado', NULL),
('PRE-2026-0103', 1, 3, '2026-08-10', 'Mail', 'pendiente', NULL),
('PRE-2026-0104', 2, 4, '2026-08-12', 'Mail', 'Pendiente', 'Tratamiento de 10 sesiones'),
('PRE-2026-0105', 2, 5, '2026-08-20', 'Presencial', 'Autorizado', NULL),
('PRE-2026-0106', 3, 1, '2026-09-02', 'Mail', 'Pendiente', NULL),
('PRE-2026-0107', 4, 7, '2026-09-08', 'mail', 'Pendiente', NULL),
('PRE-2026-0108', 5, 8, '2026-09-10', 'Mail', 'Pendiente', NULL),
('PRE-2026-0109', 2, 2, '2026-09-15', 'Portal web', 'Pendiente', NULL),
('PRE-2026-0110', 1, 5, '2026-09-20', 'Mail', 'No requería autorización', 'Se informó al prestador'),
('PRE-2026-0111', 2, 3, '2026-10-01', 'Mail', 'Pendiente', NULL),
('PRE-2026-0111', 2, 3, '2026-10-01', 'Mail', 'Pendiente', NULL),
('PRE-2026-0112', 7, 10, '2026-09-22', 'Mail', 'Pendiente', NULL),
('PRE-2026-0113', 6, 16, '2026-09-25', 'Mail', 'Pendiente', NULL),
('PRE-2026-0114', 8, 18, '2026-09-28', 'Portal web', 'En analisis', NULL),
('PRE-2026-0115', 9, 19, '2026-10-02', 'Mail', 'Pendiente', NULL),
('PRE-2026-0116', 10, 4, '2026-10-03', 'Mail', 'Pendiente', NULL),
('PRE-2026-0117', 10, 20, '2026-10-05', 'Mail', NULL, NULL),
('PRE-2026-0118', 1, 9, '2026-10-06', 'Mail', 'Pendiente', NULL),
('PRE-2026-0119', 3, 11, '2026-10-07', 'Portal web', 'Pendiente', NULL),
('PRE-2026-0120', 1, 12, '2026-10-08', 'Mail', 'Pendiente', NULL),
('PRE-2026-0121', 2, 15, '2026-10-09', 'Mail', 'Pendiente ', NULL),
('PRE-2026-0122', 3, 13, '2026-10-12', 'Mail', 'Pendiente', NULL),
('PRE-2026-0123', 1, 14, '2026-10-13', 'Presencial', 'Pendiente', NULL),
('PRE-2026-0124', 6, 3, '2026-10-14', 'Mail', 'Pendiente', NULL),
('PRE-2026-0125', 4, 16, '2026-10-15', 'Mail', 'Pendiente', NULL),
('PRE-2026-0126', 2, 7, '2026-10-16', 'Mail', 'Pendiente', NULL),
('PRE-2026-0127', 1, 17, '2026-10-19', 'Mail', 'Pendiente', NULL),
('PRE-2026-0128', 3, 6, '2026-12-01', 'Mail', 'Pendiente', NULL),
(' PRE-2026-0129', 1, 10, '2026-10-20', 'Portal web', 'Pendiente', NULL),
('PRE-2026-0130', 5, 2, '2026-10-21', 'E-mail', 'Pendiente', NULL),
('PRE-2026-0131', 2, 5, '2026-10-22', 'Mail', 'Autorizado', NULL),
('PRE-2026-0132', 1, 8, '2026-10-22', 'Mail', 'Pendiente', NULL),
('PRE-2026-0133', 10, 19, '2026-10-23', NULL, 'Pendiente', NULL),
('PRE-2026-0134', 4, 1, '2026-10-23', 'Mail', 'Pendiente', NULL);

-- PRESUPUESTO DETALLE
INSERT INTO PresupuestoDetalle (presupuesto_id, practica_id, cantidad, valor_unitario) VALUES
(1, 7, 1, 32000),
(2, 8, 1, 175000),
(3, 2, 1, 8000), (3, 3, 1, 4000),
(4, 11, 1, 60000),
(5, 7, 1, 35000),
(6, 2, 1, 8000), (6, 3, 1, 4000),
(7, 8, 1, 180000),
(8, 7, 1, 35000), (8, 8, 1, 180000),
(9, 13, 10, 9500),
(10, 9, 1, 240000),
(11, 7, 1, 36000),
(12, 2, 1, 7500), (12, 4, 1, 6000),
(13, 1, 1, 18000),
(14, 1, 1, 14500), (14, 10, 1, 11500), (14, 11, 1, 60000),
(15, 6, 1, 22000),
(16, 8, 1, 190000),
(17, 8, 1, 190000),
(18, 13, 8, 9000),
(19, 1, 1, 13000), (19, 6, 1, 21000),
(20, 13, 5, 8500),
(21, 7, 1, 19500),
(22, 2, 1, 7800), (22, 3, 1, 3900), (22, 5, 1, 10200),
(23, 4, 1, 6100),
(24, 1, 1, 15000),
(25, 14, 1, 36000),
(26, 4, 1, 6500), (26, 5, 1, 9000),
(27, 10, 1, 11500),
(28, 6, 1, 23000), (28, 7, 1, 36000),
(29, 10, 1, 12000),
(31, 3, 0, 3800),
(32, 1, 1, -14500),
(33, 2, 1, 8200), (33, 3, 1, 4000),
(34, 9, 1, 250000),
(35, 15, 1, 25000),
(36, 1, 2, 18000),
(37, 13, 10, 9000), (37, 1, 1, 14500),
(38, 6, 1, 22000), (38, 10, 1, 12000), (38, 1, 1, 15000),
(39, 2, 1, 7800), (39, 2, 1, 7800),
(40, 5, 1, NULL);

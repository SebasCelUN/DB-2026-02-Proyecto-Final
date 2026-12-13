-- =====================================================================
-- 03 SQL BÁSICO · 01_datos.sql
--
-- Qué hace: llena la base con datos de prueba realistas (DML: INSERT,
-- UPDATE y CALL a procedimientos).
--
-- Se ejecuta DESPUÉS de 05_PL, a propósito: así todos estos datos pasan
-- por los constraints y triggers, lo que demuestra que cumplen las reglas.
--
-- Escenario: clínica de oncología en Bogotá, fecha de referencia
-- 13 de diciembre de 2026. Las personas son ficticias; los códigos CIE-10
-- y los nombres de las EPS son reales.
--
-- Contenido (aprox.):
--   7 médicos (uno también es paciente), 11 pacientes (uno NN),
--   8 habitaciones, 10 camas y 7 sillas, 16 diagnósticos CIE-10,
--   12 hospitalizaciones (4 con egreso, 8 activas), 5 cirugías,
--   10 masas, 15 estudios, 4 complicaciones, 19 pendientes,
--   17 ciclos de quimioterapia con su seguimiento.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- 1. Infraestructura: habitaciones, zonas de reposo, camas y sillas
-- ---------------------------------------------------------------------
INSERT INTO habitacion (id_habitacion, piso) VALUES
  ('701', 7),   -- sala de quimioterapia 1
  ('702', 7),   -- sala de quimioterapia 2
  ('801', 8), ('802', 8), ('803', 8),
  ('901', 9), ('902', 9), ('912', 9);

INSERT INTO zona_reposo (codigo_zona, estado, trendelenburg, id_habitacion) VALUES
  -- sillas de quimioterapia
  ('701-S1', 'disponible',    0, '701'),
  ('701-S2', 'disponible',    0, '701'),
  ('701-S3', 'disponible',    1, '701'),
  ('701-S4', 'disponible',    0, '701'),
  ('702-S1', 'disponible',    1, '702'),
  ('702-S2', 'disponible',    0, '702'),
  ('702-S3', 'mantenimiento', 0, '702'),
  -- camas de hospitalización
  ('801A', 'disponible',    1, '801'),
  ('801B', 'disponible',    1, '801'),
  ('802A', 'disponible',    1, '802'),
  ('802B', 'disponible',    1, '802'),
  ('803A', 'mantenimiento', 1, '803'),
  ('901A', 'disponible',    1, '901'),
  ('901B', 'disponible',    1, '901'),
  ('902A', 'disponible',    1, '902'),
  ('912A', 'disponible',    1, '912'),
  ('912B', 'disponible',    1, '912');

INSERT INTO silla (codigo_zona, calefaccion, reclinable, puertos_carga, apoya_brazos) VALUES
  ('701-S1', 1, 1, 1, 1),
  ('701-S2', 1, 1, 0, 1),
  ('701-S3', 0, 1, 1, 1),
  ('701-S4', 0, 1, 0, 1),
  ('702-S1', 1, 1, 1, 1),
  ('702-S2', 1, 1, 1, 1),
  ('702-S3', 0, 0, 0, 1);

INSERT INTO cama (codigo_zona, sistema_oxigeno_acoplado, ruedas, barandas) VALUES
  ('801A', 1, 1, 1), ('801B', 1, 1, 1),
  ('802A', 1, 1, 1), ('802B', 0, 1, 1),
  ('803A', 1, 1, 0),
  ('901A', 1, 1, 1), ('901B', 1, 1, 1),
  ('902A', 0, 1, 1),
  ('912A', 1, 1, 1), ('912B', 1, 1, 1);

-- ---------------------------------------------------------------------
-- 2. Personas, médicos y pacientes
-- ---------------------------------------------------------------------
INSERT INTO persona (cedula, nombres, apellidos, fecha_nacimiento, sexo) VALUES
  -- médicos
  ('80111222',   'Andrés Felipe',    'Gómez Ríos',        '1975-04-18', 'M'),
  ('52333444',   'Claudia Patricia', 'Moreno Silva',      '1971-08-02', 'F'),
  ('79555666',   'Jorge Iván',       'Castaño López',     '1962-01-23', 'M'),
  ('51777888',   'Mónica Alejandra', 'Duarte Pinzón',     '1969-11-30', 'F'),
  ('1020304050', 'Valentina',        'Ruiz Ospina',       '1994-06-14', 'F'),
  ('1019876543', 'Santiago',         'Herrera Díaz',      '1993-02-09', 'M'),
  ('1032456789', 'Camilo Andrés',    'Peña Vargas',       '1996-09-21', 'M'),
  -- pacientes
  ('52123456',   'Laura Marcela',    'Rincón Pardo',      '1974-03-12', 'F'),
  ('79456123',   'Carlos Alberto',   'Mejía Torres',      '1958-11-02', 'M'),
  ('41234567',   'Rosa Elena',       'Quintero Muñoz',    '1949-07-25', 'F'),
  ('1012345678', 'Daniel Esteban',   'Suárez Lozano',     '1995-01-30', 'M'),
  ('19876543',   'Héctor Julio',     'Ramírez Cifuentes', '1951-09-14', 'M'),
  ('63456789',   'Diana Carolina',   'Forero Acosta',     '1980-06-08', 'F'),
  ('80234567',   'Luis Fernando',    'Cárdenas Rojas',    '1966-12-19', 'M'),
  ('1023456789', 'Paula Andrea',     'Castillo Niño',     '1988-04-03', 'F'),
  ('20345678',   'Ana Beatriz',      'Salazar Gil',       '1945-02-27', 'F'),
  ('1098765432', 'Juan David',       'Ortiz Medina',      '2001-10-11', 'M');

-- Paciente sin identificar: se envía sin cédula ni nombre y el trigger
-- trg_persona_nn le asigna la cédula temporal NN-0001 y el nombre "NN NN".
INSERT INTO persona (cedula, sexo) VALUES (NULL, 'M');
SET @cedula_nn = (SELECT MAX(cedula) FROM persona WHERE cedula LIKE 'NN-%');

INSERT INTO persona_telefono (cedula, telefono) VALUES
  ('80111222', '3104567890'), ('52333444', '3157894561'), ('79555666', '3001237894'),
  ('51777888', '3112223344'), ('1020304050', '3209876543'), ('1019876543', '3134567812'),
  ('1032456789', '3186549873'),
  ('52123456', '3112345678'), ('52123456', '6017654321'),
  ('79456123', '3209871234'), ('41234567', '3145559090'), ('41234567', '3016668080'),
  ('1012345678', '3004443322'), ('19876543', '3123334455'), ('63456789', '3175556677'),
  ('80234567', '3168889900'), ('1023456789', '3051112233'), ('20345678', '3107778899'),
  ('1098765432', '3029990011');

INSERT INTO medico (cedula, registro_medico, especialidad, cargo) VALUES
  ('80111222',   'RM-11001', 'Oncología clínica',  'especialista'),
  ('52333444',   'RM-11002', 'Cirugía oncológica', 'especialista'),
  ('79555666',   'RM-11003', 'Hematooncología',    'especialista'),
  ('51777888',   'RM-11004', 'Cuidado paliativo',  'especialista'),
  ('1020304050', 'RM-22001', 'Oncología clínica',  'residente'),
  ('1019876543', 'RM-22002', 'Cirugía general',    'residente'),
  ('1032456789', 'RM-22003', 'Medicina interna',   'residente');

INSERT INTO paciente (cedula, eps, tipo_sangre) VALUES
  ('52123456',   'Sanitas',      'O+'),
  ('79456123',   'Nueva EPS',    'A+'),
  ('41234567',   'Compensar',    'B+'),
  ('1012345678', 'Sura',         'O-'),
  ('19876543',   'Salud Total',  'O+'),
  ('63456789',   'Famisanar',    'A-'),
  ('80234567',   'Nueva EPS',    'AB+'),
  ('1023456789', 'Sanitas',      'O+'),
  ('20345678',   'Compensar',    'B-'),
  ('1098765432', 'Sura',         'A+'),
  ('79555666',   'Sanitas',      'A+'),   -- el Dr. Castaño también es paciente
  (@cedula_nn,   NULL,           NULL);   -- NN: sin EPS ni tipo de sangre conocidos

-- ---------------------------------------------------------------------
-- 3. Catálogos: diagnósticos CIE-10 y procedimientos
-- ---------------------------------------------------------------------
INSERT INTO diagnostico (codigo_cie10, descripcion) VALUES
  ('C50.9', 'Tumor maligno de la mama, parte no especificada'),
  ('C18.9', 'Tumor maligno del colon, parte no especificada'),
  ('C20',   'Tumor maligno del recto'),
  ('C16.9', 'Tumor maligno del estómago, parte no especificada'),
  ('C25.9', 'Tumor maligno del páncreas, parte no especificada'),
  ('C34.9', 'Tumor maligno de los bronquios o del pulmón, parte no especificada'),
  ('C53.9', 'Tumor maligno del cuello del útero, sin otra especificación'),
  ('C61',   'Tumor maligno de la próstata'),
  ('C81.9', 'Linfoma de Hodgkin, no especificado'),
  ('C91.0', 'Leucemia linfoblástica aguda'),
  ('C78.7', 'Tumor maligno secundario del hígado'),
  ('C79.5', 'Tumor maligno secundario de los huesos y de la médula ósea'),
  ('D64.9', 'Anemia de tipo no especificado'),
  ('D70',   'Agranulocitosis (neutropenia)'),
  ('R52.9', 'Dolor, no especificado'),
  ('T81.4', 'Infección consecutiva a procedimiento, no clasificada en otra parte');

INSERT INTO procedimiento (codigo_procedimiento, nombre) VALUES
  ('PRC-01', 'Hemicolectomía derecha'),
  ('PRC-02', 'Mastectomía radical modificada'),
  ('PRC-03', 'Vaciamiento ganglionar axilar'),
  ('PRC-04', 'Lobectomía pulmonar'),
  ('PRC-05', 'Gastrectomía subtotal'),
  ('PRC-06', 'Linfadenectomía D2'),
  ('PRC-07', 'Resección anterior baja de recto'),
  ('PRC-08', 'Biopsia excisional de ganglio');

-- ---------------------------------------------------------------------
-- 4. Masas detectadas (todas nacen "sin_extraer" o "no_requiere";
--    RN4 no deja crearlas como extraídas)
-- ---------------------------------------------------------------------
INSERT INTO masa (id_masa, localizacion, naturaleza, tamano_cm3, fecha_deteccion, estado_extraccion, cedula_paciente) VALUES
  ('MAS-001', 'Mama izquierda, cuadrante superior externo', 'maligna',        12.50, '2026-09-10', 'sin_extraer', '52123456'),
  ('MAS-002', 'Colon ascendente',                           'maligna',        33.50, '2026-10-05', 'sin_extraer', '79456123'),
  ('MAS-003', 'Cabeza del fémur derecho',                   'maligna',         8.00, '2026-12-01', 'no_requiere', '63456789'),
  ('MAS-004', 'Lóbulo superior del pulmón derecho',         'maligna',        22.40, '2026-11-18', 'sin_extraer', '80234567'),
  ('MAS-005', 'Antro gástrico',                             'maligna',        18.00, '2026-11-25', 'sin_extraer', '1023456789'),
  ('MAS-006', 'Lóbulo hepático derecho',                    'maligna',        40.00, '2026-11-29', 'no_requiere', '20345678'),
  ('MAS-007', 'Recto medio',                                'maligna',        15.00, '2026-12-01', 'sin_extraer', '79555666'),
  ('MAS-008', 'Mama derecha (fibroadenoma)',                'benigna',         1.20, '2026-09-10', 'no_requiere', '52123456'),
  ('MAS-009', 'Próstata, lóbulo izquierdo',                 'maligna',         6.00, '2026-08-20', 'sin_extraer', '19876543'),
  ('MAS-010', 'Ganglio cervical izquierdo',                 'sin_determinar',  2.50, '2026-12-01', 'sin_extraer', '1012345678');

-- ---------------------------------------------------------------------
-- 5. Hospitalizaciones YA CERRADAS (con egreso)
--    Se crean activas, se registra todo lo que pasó y luego se les da
--    egreso con el procedimiento sp_dar_egreso (que valida RN5).
-- ---------------------------------------------------------------------
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, plan, estado, cedula_paciente, codigo_cama) VALUES
  ('HOS-0001', 'REG-2026-0001', '2026-10-20', 'cirugia',      'Hemicolectomía derecha',                 'activa', '79456123',   '801A'),
  ('HOS-0002', 'REG-2026-0002', '2026-11-02', 'cirugia',      'Mastectomía radical modificada',         'activa', '52123456',   '901A'),
  ('HOS-0003', 'REG-2026-0003', '2026-11-10', 'complicacion', 'Manejo de retención urinaria',           'activa', '19876543',   '802A'),
  ('HOS-0004', 'REG-2026-0004', '2026-11-15', 'complicacion', 'Manejo de neutropenia febril',           'activa', '1012345678', '912A');

INSERT INTO hospitalizacion_diagnostico (id_hospitalizacion, codigo_cie10) VALUES
  ('HOS-0001', 'C18.9'),
  ('HOS-0002', 'C50.9'),
  ('HOS-0003', 'C61'),
  ('HOS-0004', 'C81.9'), ('HOS-0004', 'D70');

INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion) VALUES
  ('52333444', 'HOS-0001'), ('1019876543', 'HOS-0001'),
  ('52333444', 'HOS-0002'), ('80111222',   'HOS-0002'),
  ('80111222', 'HOS-0003'), ('1020304050', 'HOS-0003'),
  ('79555666', 'HOS-0004'), ('1032456789', 'HOS-0004');

INSERT INTO cirugia (id_cirugia, fecha, descripcion, realizada, id_hospitalizacion) VALUES
  ('CIR-001', '2026-10-22', 'Hemicolectomía derecha laparoscópica',     1, 'HOS-0001'),
  ('CIR-002', '2026-11-03', 'Mastectomía radical modificada izquierda', 1, 'HOS-0002');

INSERT INTO cirugia_procedimiento (id_cirugia, codigo_procedimiento) VALUES
  ('CIR-001', 'PRC-01'),
  ('CIR-002', 'PRC-02'), ('CIR-002', 'PRC-03');

INSERT INTO medico_cirugia (cedula_medico, id_cirugia) VALUES
  ('52333444', 'CIR-001'), ('1019876543', 'CIR-001'),
  ('52333444', 'CIR-002');

INSERT INTO cirugia_masa (id_cirugia, id_masa) VALUES
  ('CIR-001', 'MAS-002'),
  ('CIR-002', 'MAS-001');

-- Ahora que existe una cirugía realizada que las extrae, RN4 sí permite
-- marcar estas masas como extraídas totalmente (DML: UPDATE).
UPDATE masa SET estado_extraccion = 'extraida_total'
 WHERE id_masa IN ('MAS-001', 'MAS-002');

INSERT INTO complicacion (id_complicacion, tipo, fecha, descripcion, resuelta, id_hospitalizacion) VALUES
  ('COM-001', 'Infecciosa',      '2026-11-15', 'Neutropenia febril tras tercer ciclo de ABVD', 1, 'HOS-0004'),
  ('COM-002', 'Gastrointestinal','2026-10-24', 'Íleo postoperatorio',                          1, 'HOS-0001');

INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, resultado, cedula_paciente, id_hospitalizacion) VALUES
  -- estudios ambulatorios (sin hospitalización)
  ('EST-001', 'patologia',  '2026-09-15', 'Biopsia por aguja gruesa de mama izquierda', 'con_resultado', 'Carcinoma ductal infiltrante, RE+, HER2-',            '52123456',   NULL),
  ('EST-002', 'imagen',     '2026-10-05', 'TAC de abdomen contrastado',                 'con_resultado', 'Masa en colon ascendente de 4 cm',                    '79456123',   NULL),
  ('EST-007', 'patologia',  '2026-11-20', 'Biopsia por broncoscopia',                   'con_resultado', 'Adenocarcinoma de pulmón',                            '80234567',   NULL),
  -- estudios de las hospitalizaciones cerradas
  ('EST-003', 'patologia',  '2026-10-23', 'Patología de pieza quirúrgica de colon',     'con_resultado', 'Adenocarcinoma moderadamente diferenciado, bordes libres', '79456123', 'HOS-0001'),
  ('EST-004', 'cultivo',    '2026-11-15', 'Hemocultivos x2',                            'con_resultado', 'Negativos a las 72 horas',                            '1012345678', 'HOS-0004');

INSERT INTO estudio_masa (id_estudio, id_masa) VALUES
  ('EST-001', 'MAS-001'), ('EST-002', 'MAS-002'), ('EST-003', 'MAS-002'), ('EST-007', 'MAS-004');

INSERT INTO complicacion_estudio (id_complicacion, id_estudio) VALUES
  ('COM-001', 'EST-004');

INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion) VALUES
  ('PEN-001', 'Retirar sonda nasogástrica',      '2026-10-23', 1, 'HOS-0001'),
  ('PEN-002', 'Iniciar vía oral',                '2026-10-25', 1, 'HOS-0001'),
  ('PEN-003', 'Curación de herida quirúrgica',   '2026-11-05', 1, 'HOS-0002'),
  ('PEN-004', 'Valoración por urología',         '2026-11-10', 1, 'HOS-0003'),
  ('PEN-005', 'Completar 7 días de antibiótico', '2026-11-15', 1, 'HOS-0004');

-- Egresos: el procedimiento revisa RN5, crea el egreso, marca la
-- hospitalización como egresada y deja la cama disponible.
CALL sp_dar_egreso('HOS-0001', '2026-10-28', 'casa',          'Estable, tolera vía oral', @egreso);
CALL sp_dar_egreso('HOS-0002', '2026-11-09', 'casa',          'Estable, herida en buen estado', @egreso);
CALL sp_dar_egreso('HOS-0003', '2026-11-14', 'ciudad_origen', 'Estable, con sonda vesical', @egreso);
CALL sp_dar_egreso('HOS-0004', '2026-11-22', 'casa',          'Afebril, recuperación de neutrófilos', @egreso);

-- ---------------------------------------------------------------------
-- 6. Hospitalizaciones ACTIVAS (censo actual)
-- ---------------------------------------------------------------------
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, plan, estado, cedula_paciente, codigo_cama) VALUES
  ('HOS-0005', 'REG-2026-0005', '2026-12-01', 'manejo_dolor',      'Control de dolor por metástasis óseas',  'activa', '63456789',   '801A'),
  ('HOS-0006', 'REG-2026-0006', '2026-12-05', 'cirugia',           'Lobectomía superior derecha',            'activa', '80234567',   '801B'),
  ('HOS-0007', 'REG-2026-0007', '2026-12-08', 'cirugia',           'Gastrectomía subtotal',                  'activa', '1023456789', '802B'),
  ('HOS-0008', 'REG-2026-0008', '2026-11-28', 'cuidado_paliativo', 'Control de síntomas, manejo paliativo',  'activa', '20345678',   '901B'),
  ('HOS-0009', 'REG-2026-0009', '2026-12-10', 'complicacion',      'Neutropenia febril post quimioterapia',  'activa', '1098765432', '912A'),
  ('HOS-0010', 'REG-2026-0010', '2026-12-11', 'complicacion',      'Sangrado vaginal con anemia',            'activa', '41234567',   '912B'),
  ('HOS-0011', 'REG-2026-0011', '2026-12-12', 'cirugia',           'Resección anterior baja de recto',       'activa', '79555666',   '802A'),
  ('HOS-0012', 'REG-2026-0012', '2026-12-13', 'complicacion',      'Anemia severa, paciente sin identificar','activa', @cedula_nn,   '902A');

INSERT INTO hospitalizacion_diagnostico (id_hospitalizacion, codigo_cie10) VALUES
  ('HOS-0005', 'C50.9'), ('HOS-0005', 'C79.5'), ('HOS-0005', 'R52.9'),
  ('HOS-0006', 'C34.9'),
  ('HOS-0007', 'C16.9'),
  ('HOS-0008', 'C25.9'), ('HOS-0008', 'C78.7'), ('HOS-0008', 'R52.9'),
  ('HOS-0009', 'C91.0'), ('HOS-0009', 'D70'),
  ('HOS-0010', 'C53.9'), ('HOS-0010', 'D64.9'),
  ('HOS-0011', 'C20'),
  ('HOS-0012', 'D64.9');

INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion) VALUES
  ('80111222', 'HOS-0005'), ('51777888', 'HOS-0005'), ('1020304050', 'HOS-0005'),
  ('52333444', 'HOS-0006'), ('1019876543', 'HOS-0006'),
  ('52333444', 'HOS-0007'), ('1019876543', 'HOS-0007'),
  ('51777888', 'HOS-0008'), ('1032456789', 'HOS-0008'),
  ('79555666', 'HOS-0009'), ('1032456789', 'HOS-0009'),
  ('80111222', 'HOS-0010'), ('1020304050', 'HOS-0010'),
  ('52333444', 'HOS-0011'),
  ('80111222', 'HOS-0012'), ('1032456789', 'HOS-0012');

INSERT INTO cirugia (id_cirugia, fecha, descripcion, realizada, id_hospitalizacion) VALUES
  ('CIR-003', '2026-12-15', 'Lobectomía superior derecha por toracoscopia',            0, 'HOS-0006'),
  ('CIR-004', '2026-12-09', 'Gastrectomía subtotal con reconstrucción en Y de Roux',   1, 'HOS-0007'),
  ('CIR-005', '2026-12-14', 'Resección anterior baja de recto',                        0, 'HOS-0011');

INSERT INTO cirugia_procedimiento (id_cirugia, codigo_procedimiento) VALUES
  ('CIR-003', 'PRC-04'),
  ('CIR-004', 'PRC-05'), ('CIR-004', 'PRC-06'),
  ('CIR-005', 'PRC-07');

INSERT INTO medico_cirugia (cedula_medico, id_cirugia) VALUES
  ('52333444', 'CIR-003'), ('1019876543', 'CIR-003'),
  ('52333444', 'CIR-004'), ('1019876543', 'CIR-004'),
  ('52333444', 'CIR-005');

INSERT INTO cirugia_masa (id_cirugia, id_masa) VALUES
  ('CIR-003', 'MAS-004'),   -- programada: la masa sigue sin extraer
  ('CIR-004', 'MAS-005'),
  ('CIR-005', 'MAS-007');   -- programada

UPDATE masa SET estado_extraccion = 'extraida_total' WHERE id_masa = 'MAS-005';

INSERT INTO complicacion (id_complicacion, tipo, fecha, descripcion, resuelta, id_hospitalizacion) VALUES
  ('COM-003', 'Infecciosa',   '2026-12-10', 'Neutropenia febril, recuento de neutrófilos 300/mm3', 0, 'HOS-0009'),
  ('COM-004', 'Hematológica', '2026-12-11', 'Sangrado vaginal con anemia sintomática',            0, 'HOS-0010');

INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, resultado, cedula_paciente, id_hospitalizacion) VALUES
  ('EST-005', 'imagen',      '2026-12-01', 'Rx de cadera derecha',                'pendiente',     NULL,                                                           '63456789',   'HOS-0005'),
  ('EST-006', 'laboratorio', '2026-12-02', 'Hemoglobina y calcio sérico',         'con_resultado', 'Hb 10.2 g/dL, calcio 10.9 mg/dL',                              '63456789',   'HOS-0005'),
  ('EST-008', 'imagen',      '2026-12-06', 'TAC de tórax prequirúrgico',          'con_resultado', 'Masa de 3.5 cm en lóbulo superior derecho, sin adenopatías',   '80234567',   'HOS-0006'),
  ('EST-009', 'patologia',   '2026-12-09', 'Patología de pieza de gastrectomía',  'con_resultado', 'Adenocarcinoma gástrico, bordes libres',                       '1023456789', 'HOS-0007'),
  ('EST-010', 'laboratorio', '2026-12-10', 'Hemograma control posoperatorio',     'con_resultado', 'Hb 11.8 g/dL, leucocitos normales',                            '1023456789', 'HOS-0007'),
  ('EST-011', 'imagen',      '2026-11-29', 'Ecografía abdominal',                 'con_resultado', 'Lesiones hepáticas múltiples compatibles con metástasis',      '20345678',   'HOS-0008'),
  ('EST-012', 'cultivo',     '2026-12-10', 'Hemocultivos x2',                     'pendiente',     NULL,                                                           '1098765432', 'HOS-0009'),
  ('EST-013', 'laboratorio', '2026-12-11', 'Hemoglobina',                         'con_resultado', 'Hb 6.8 g/dL',                                                  '41234567',   'HOS-0010'),
  ('EST-014', 'imagen',      '2026-12-12', 'Resonancia magnética de pelvis',      'pendiente',     NULL,                                                           '79555666',   'HOS-0011'),
  ('EST-015', 'laboratorio', '2026-12-13', 'Hemograma y hemoclasificación',       'pendiente',     NULL,                                                           @cedula_nn,   'HOS-0012');

INSERT INTO estudio_masa (id_estudio, id_masa) VALUES
  ('EST-005', 'MAS-003'), ('EST-008', 'MAS-004'), ('EST-009', 'MAS-005'),
  ('EST-011', 'MAS-006'), ('EST-014', 'MAS-007');

INSERT INTO complicacion_estudio (id_complicacion, id_estudio) VALUES
  ('COM-003', 'EST-012'),
  ('COM-004', 'EST-013');

INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion) VALUES
  ('PEN-006', 'Valoración por radioterapia',                              '2026-12-01', 0, 'HOS-0005'),
  ('PEN-007', 'Ajustar esquema de analgesia con opioides',                '2026-12-01', 1, 'HOS-0005'),
  ('PEN-008', 'Revisar resultado de Rx de cadera',                        '2026-12-02', 0, 'HOS-0005'),
  ('PEN-009', 'Valoración preanestésica',                                 '2026-12-05', 1, 'HOS-0006'),
  ('PEN-010', 'Reservar 2 unidades de glóbulos rojos',                    '2026-12-06', 0, 'HOS-0006'),
  ('PEN-011', 'Iniciar dieta líquida',                                    '2026-12-10', 1, 'HOS-0007'),
  ('PEN-012', 'Educación en cuidados de herida',                          '2026-12-11', 1, 'HOS-0007'),
  ('PEN-013', 'Reunión familiar con cuidado paliativo',                   '2026-11-29', 0, 'HOS-0008'),
  ('PEN-014', 'Aislamiento protector',                                    '2026-12-10', 1, 'HOS-0009'),
  ('PEN-015', 'Revisar resultado de hemocultivos',                        '2026-12-10', 0, 'HOS-0009'),
  ('PEN-016', 'Transfundir 2 unidades de glóbulos rojos',                 '2026-12-11', 0, 'HOS-0010'),
  ('PEN-017', 'Preparación intestinal',                                   '2026-12-12', 0, 'HOS-0011'),
  ('PEN-018', 'Contactar a trabajo social para identificar al paciente',  '2026-12-13', 0, 'HOS-0012'),
  ('PEN-019', 'Solicitar reserva de sangre',                              '2026-12-13', 1, 'HOS-0012');

-- Las camas con hospitalización activa quedan ocupadas
-- (DML: UPDATE con una subconsulta en el WHERE).
UPDATE zona_reposo
   SET estado = 'ocupada'
 WHERE codigo_zona IN (SELECT codigo_cama FROM hospitalizacion WHERE estado = 'activa');

-- ---------------------------------------------------------------------
-- 7. Ciclos de quimioterapia (tratamiento) y su seguimiento
--    Los triggers revisan RN1 (sin cruces de horario en la misma silla)
--    y RN3 (silla en mantenimiento).
-- ---------------------------------------------------------------------
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, tipo_ciclo, protocolo_quimioterapia, estado,
                         cedula_paciente, cedula_medico, codigo_silla, codigo_cie10) VALUES
  ('CIC-001', '2026-09-22', '08:00', '12:00', 'neoadyuvante', 'AC (doxorrubicina + ciclofosfamida)', 'aplicado',   '52123456',   '80111222', '701-S1', 'C50.9'),
  ('CIC-002', '2026-10-13', '08:00', '12:00', 'neoadyuvante', 'AC (doxorrubicina + ciclofosfamida)', 'aplicado',   '52123456',   '80111222', '701-S1', 'C50.9'),
  ('CIC-003', '2026-12-01', '08:00', '11:00', 'adyuvante',    'Paclitaxel semanal',                  'aplicado',   '52123456',   '80111222', '701-S1', 'C50.9'),
  ('CIC-004', '2026-11-17', '07:00', '11:30', 'adyuvante',    'FOLFOX',                              'aplicado',   '79456123',   '80111222', '701-S2', 'C18.9'),
  ('CIC-005', '2026-12-01', '07:00', '11:30', 'adyuvante',    'FOLFOX',                              'aplicado',   '79456123',   '80111222', '701-S2', 'C18.9'),
  ('CIC-006', '2026-12-15', '07:00', '11:30', 'adyuvante',    'FOLFOX',                              'programado', '79456123',   '80111222', '701-S2', 'C18.9'),
  ('CIC-007', '2026-10-06', '09:00', '13:00', 'primera_linea','ABVD',                                'aplicado',   '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-008', '2026-10-20', '09:00', '13:00', 'primera_linea','ABVD',                                'aplicado',   '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-009', '2026-11-03', '09:00', '13:00', 'primera_linea','ABVD',                                'aplicado',   '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-010', '2026-12-16', '09:00', '13:00', 'primera_linea','ABVD',                                'programado', '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-011', '2026-11-24', '08:00', '14:00', 'concurrente',  'Cisplatino semanal con radioterapia', 'aplicado',   '41234567',   '80111222', '702-S1', 'C53.9'),
  ('CIC-012', '2026-12-01', '08:00', '14:00', 'concurrente',  'Cisplatino semanal con radioterapia', 'aplicado',   '41234567',   '80111222', '702-S1', 'C53.9'),
  ('CIC-013', '2026-11-26', '10:00', '11:30', 'paliativo',    'Docetaxel',                           'aplicado',   '19876543',   '80111222', '701-S4', 'C61'),
  ('CIC-014', '2026-12-02', '07:00', '15:00', 'induccion',    'Hyper-CVAD',                          'aplicado',   '1098765432', '79555666', '702-S2', 'C91.0'),
  -- misma silla y día que CIC-003 (08:00-11:00), pero empieza cuando aquel termina: no se cruza
  ('CIC-015', '2026-12-01', '11:30', '15:30', 'neoadyuvante', 'Carboplatino + paclitaxel',           'aplicado',   '80234567',   '80111222', '701-S1', 'C34.9'),
  -- se cruza con CIC-003, pero está cancelado: RN1 no cuenta los ciclos cancelados
  ('CIC-016', '2026-12-01', '10:00', '12:00', 'paliativo',    'Docetaxel',                           'cancelado',  '19876543',   '80111222', '701-S1', 'C61'),
  ('CIC-017', '2026-12-17', '08:00', '12:00', 'paliativo',    'Paclitaxel semanal',                  'programado', '63456789',   '80111222', '701-S4', 'C50.9');

INSERT INTO seguimiento_post_cita (id_seguimiento, fecha_salida, destino_salida, id_ciclo) VALUES
  ('SEG-001', '2026-09-22', 'casa',    'CIC-001'),
  ('SEG-002', '2026-10-13', 'casa',    'CIC-002'),
  ('SEG-003', '2026-12-01', 'trabajo', 'CIC-003'),
  ('SEG-004', '2026-11-17', 'casa',    'CIC-004'),
  ('SEG-005', '2026-12-01', 'trabajo', 'CIC-005'),
  ('SEG-006', '2026-10-06', 'casa',    'CIC-007'),
  ('SEG-007', '2026-11-03', 'casa',    'CIC-009'),
  ('SEG-008', '2026-11-24', 'casa',    'CIC-011'),
  ('SEG-009', '2026-11-26', 'casa',    'CIC-013'),
  ('SEG-010', '2026-12-02', 'casa',    'CIC-014');

INSERT INTO seguimiento_sintoma (id_seguimiento, sintoma) VALUES
  ('SEG-001', 'náuseas'), ('SEG-001', 'fatiga'),
  ('SEG-002', 'náuseas'),
  ('SEG-003', 'neuropatía'),
  ('SEG-004', 'diarrea'), ('SEG-004', 'fatiga'),
  ('SEG-005', 'neuropatía'),
  ('SEG-006', 'náuseas'), ('SEG-006', 'fatiga'),
  ('SEG-007', 'fiebre'), ('SEG-007', 'fatiga'),
  ('SEG-008', 'náuseas'), ('SEG-008', 'vómito'),
  ('SEG-009', 'fatiga'),
  ('SEG-010', 'dolor'), ('SEG-010', 'náuseas');

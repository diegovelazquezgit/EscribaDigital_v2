-- SOLO BASE DE DEMOSTRACION. Personas y contactos sinteticos.
-- No modifica ni elimina registros existentes. Ejecutar con psql -v ON_ERROR_STOP=1.
-- Las cuentas nuevas tienen claves aleatorias no distribuidas: establecer clave desde Usuarios si se requiere acceso.
BEGIN;
SET LOCAL search_path TO public;
SET LOCAL lock_timeout = '10s';
SELECT set_config('app.usuario', id_usuario::text, true) FROM usuarios WHERE nombre_usuario='admin_demo' AND estatus;
INSERT INTO alergias(nombre,descripcion) VALUES
('Penicilina','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Amoxicilina','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Cefalosporinas','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Sulfonamidas','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Ibuprofeno','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Ácido acetilsalicílico','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Paracetamol','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Cacahuate','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Nueces','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Leche de vaca','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Huevo','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Trigo','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Soya','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Pescado','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Crustáceos','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Sésamo','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Ácaros del polvo','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Epitelio de gato','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Epitelio de perro','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Moho','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Veneno de abeja','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Veneno de avispa','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Níquel','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Clorhexidina','Alérgeno de catálogo para demostración; no implica diagnóstico individual.'),
('Medios de contraste yodados','Alérgeno de catálogo para demostración; no implica diagnóstico individual.')
ON CONFLICT (nombre) DO NOTHING;
INSERT INTO cie10(codigo,descripcion) VALUES
('I10','Hipertensión esencial (primaria)'),
('E11.9','Diabetes mellitus tipo 2 sin complicaciones'),
('E10.9','Diabetes mellitus tipo 1 sin complicaciones'),
('E03.9','Hipotiroidismo no especificado'),
('E78.5','Hiperlipidemia no especificada'),
('E66.9','Obesidad no especificada'),
('J06.9','Infección aguda de vías respiratorias superiores no especificada'),
('J02.9','Faringitis aguda no especificada'),
('J20.9','Bronquitis aguda no especificada'),
('J45.9','Asma no especificada'),
('J30.1','Rinitis alérgica debida al polen'),
('J18.9','Neumonía no especificada'),
('K21.9','Reflujo gastroesofágico sin esofagitis'),
('K29.7','Gastritis no especificada'),
('K59.0','Estreñimiento'),
('A09','Gastroenteritis y diarrea de origen infeccioso o no especificado'),
('N39.0','Infección de vías urinarias de sitio no especificado'),
('N20.0','Cálculo del riñón'),
('M54.5','Dolor lumbar'),
('M79.1','Mialgia'),
('M25.5','Dolor articular'),
('G43.9','Migraña no especificada'),
('L20.9','Dermatitis atópica no especificada'),
('L50.9','Urticaria no especificada'),
('D50.9','Anemia por deficiencia de hierro no especificada'),
('F41.9','Trastorno de ansiedad no especificado'),
('R10.4','Otros dolores abdominales y los no especificados'),
('R11','Náusea y vómito'),
('R42','Mareo y desvanecimiento'),
('C50.4','Tumor maligno del cuadrante superoexterno de la mama'),
('C34.9','Tumor maligno de bronquio o pulmón no especificado'),
('C61','Tumor maligno de próstata'),
('C18.9','Tumor maligno de colon no especificado'),
('C73','Tumor maligno de tiroides'),
('Z71.1','Persona con temor a enfermedad sin diagnóstico')
ON CONFLICT (codigo) DO NOTHING;
INSERT INTO especialidades(nombre) SELECT 'Oncología' WHERE NOT EXISTS (SELECT 1 FROM especialidades WHERE nombre='Oncología');
CREATE TEMP TABLE demo_personas(n integer,nombres text,apellido_paterno text,apellido_materno text,nacimiento text,genero text) ON COMMIT DROP;
INSERT INTO demo_personas VALUES
('1','Lucía','Mendoza','Salas','1991-04-12','F'),
('2','Mateo','Ríos','Cortés','2013-07-21','M'),
('3','Elena','Vargas','León','1964-02-08','F'),
('4','Javier','Navarro','Paz','1985-11-09','M'),
('5','Sofía','Castillo','Mora','2002-06-15','F'),
('6','Gabriel','Santos','Luna','1972-10-23','M'),
('7','Camila','Ortega','Reyes','2017-03-11','F'),
('8','Hugo','Silva','Vega','1958-01-30','M'),
('9','Isabel','Cruz','Ramos','1998-08-25','F'),
('10','Daniel','Ponce','Soto','1989-09-12','M'),
('11','Valeria','Núñez','Rosas','2005-05-14','F'),
('12','Emilio','Aguilar','Flores','1979-12-01','M'),
('13','Renata','Campos','Gil','1995-02-19','F'),
('14','Andrés','Miranda','Solís','1969-04-28','M'),
('15','Paula','Medina','Blanco','1983-07-03','F'),
('16','Diego','Peña','Fuentes','2010-11-17','M'),
('17','Clara','Herrera','Ávila','1954-03-22','F'),
('18','Tomás','Cabrera','Durán','1993-10-08','M'),
('19','Marina','Paredes','Ibarra','1977-06-26','F'),
('20','Nicolás','Lozano','Márquez','2000-01-16','M'),
('21','Alicia','Montes','Roldán','1960-09-05','F'),
('22','Bruno','Molina','Acosta','1987-02-24','M'),
('23','Julia','Salazar','Vidal','2015-05-09','F'),
('24','Felipe','Romero','Tapia','1974-08-18','M'),
('25','Eva','Bravo','Ochoa','1997-12-14','F');
WITH nuevos AS (
 INSERT INTO pacientes(nombres,apellido_paterno,apellido_materno,fecha_nacimiento,genero,telefono,correo,curp)
 SELECT nombres,apellido_paterno,apellido_materno,nacimiento::date,genero,'000001'||lpad(n::text,4,'0'),'demo_ampliado_paciente_'||n||'@example.invalid','DEMOAMPL'||lpad(n::text,10,'0') FROM demo_personas
 ON CONFLICT(curp) DO NOTHING RETURNING id_paciente
), domicilios_nuevos AS (
 INSERT INTO domicilios(id_paciente,calle,numero_ext,colonia,municipio,estado,codigo_postal)
 SELECT id_paciente,'Calle Simulada','0','Colonia Ficticia','Monterrey','Nuevo León','00000' FROM nuevos RETURNING id_paciente
)
INSERT INTO contactos_emergencia(id_paciente,nombre,parentesco,telefono)
SELECT id_paciente,'Contacto de demostración','Familiar','0000000000' FROM nuevos;
CREATE TEMP TABLE demo_personal(usuario text,nombres text,paterno text,materno text,rol text,especialidad text,cedula text,telefono text,hash text) ON COMMIT DROP;
INSERT INTO demo_personal VALUES
('demo_ampliado_alicia','Alicia','Beltrán','Lara','Medico','Oncología','DEMO-AMPL-001','0000000001','pbkdf2:sha256:600000$6981ce953f83a09b$d8eaa7cf251a7c593cc70f0bf170af45b7b2e3c5e544e67df55e5f1ae809086b'),
('demo_ampliado_marco','Marco','Delgado','Ríos','Medico','Medicina General','DEMO-AMPL-002','0000000002','pbkdf2:sha256:600000$d8236de6d9ca7281$b1218edc302804ccc469f62de155a3e15006f57d0e87019811c5b7b15770b7d3'),
('demo_ampliado_ines','Inés','Maldonado','Vega','Medico','Pediatría','DEMO-AMPL-003','0000000003','pbkdf2:sha256:600000$71e81e008ac113f5$0f995f7ab1cc925a47af4395b4e5b36d939165dbbe95e6b4f648be27983fc1a2'),
('demo_ampliado_rafael','Rafael','Castañeda','Soto','Medico','Cardiología','DEMO-AMPL-004','0000000004','pbkdf2:sha256:600000$5716ad623e2fa0e6$7fca7fe4265cdedb81bd4d98a6573f1879824587e4a377cefdb6cc7f893ea343'),
('demo_ampliado_nora','Nora','Pineda','Cruz','Medico','Dermatología','DEMO-AMPL-005','0000000005','pbkdf2:sha256:600000$4123a707d5113bdd$145857f8d6db8504c5dbe9ead8ea6460e495a0c19049223238aa5db463079df2'),
('demo_ampliado_julian','Julián','Aranda','Paz','Medico','Endocrinología','DEMO-AMPL-006','0000000006','pbkdf2:sha256:600000$45ab843eaac9f14d$ccd0eff6efd5925277c9c08d8ace662624842402874c60af07278e00c0f9a451'),
('demo_ampliado_laura','Laura','Rosales','Mora','Enfermeria','','DEMO-AMPL-007','0000000007','pbkdf2:sha256:600000$19128f537b7ddaaf$96a6aa010e58fad0de6ea869c844d268da0bffa5961e2340dfb7e4b028128b0f'),
('demo_ampliado_oscar','Óscar','Nava','Gil','Enfermeria','','DEMO-AMPL-008','0000000008','pbkdf2:sha256:600000$0e7a522bb093f6c9$43d6ab4e85dac733b333ca635791f53e5b3883f0f44b146d33ccb71aa7c74711'),
('demo_ampliado_marta','Marta','Sierra','León','Secretaria','','DEMO-AMPL-009','0000000009','pbkdf2:sha256:600000$ab8dd81de2610eb1$621e15b6dcc863f793544ff9b90f261e52847a487a43a436a05d99dc4c83febe'),
('demo_ampliado_cesar','César','Treviño','Luna','Secretaria','','DEMO-AMPL-010','0000000010','pbkdf2:sha256:600000$c162c00efd7e0aee$a61b2683f4c3e1d41df8344411a8a5fa951d2069e927396c9c73e574fcac9300');
DO $$
DECLARE d record; uid bigint; rid bigint; eid bigint; mid bigint;
BEGIN
 FOR d IN SELECT * FROM demo_personal LOOP
  SELECT id_rol INTO STRICT rid FROM roles WHERE nombre=d.rol AND activo;
  INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES(d.usuario,d.usuario||'@example.invalid',d.hash)
  ON CONFLICT(nombre_usuario) DO NOTHING RETURNING id_usuario INTO uid;
  IF uid IS NULL THEN CONTINUE; END IF;
  INSERT INTO usuario_roles(id_usuario,id_rol) VALUES(uid,rid);
  IF d.rol='Medico' THEN
   SELECT id_especialidad INTO STRICT eid FROM especialidades WHERE nombre=d.especialidad AND activo;
   INSERT INTO medicos(id_usuario,nombres,apellido_paterno,apellido_materno,cedula_profesional,telefono,id_especialidad)
   VALUES(uid,d.nombres,d.paterno,d.materno,d.cedula,d.telefono,eid) RETURNING id_medico INTO mid;
   INSERT INTO horario_medicos(id_medico,dia_semana,hora_inicio,hora_fin)
   SELECT mid,dia,'08:00','18:00' FROM unnest(ARRAY['lunes','martes','miércoles','jueves','viernes','sábado','domingo']) AS x(dia);
  ELSIF d.rol='Enfermeria' THEN
   INSERT INTO enfermeria(id_usuario,nombres,apellido_paterno,apellido_materno,telefono,cedula_profesional) VALUES(uid,d.nombres,d.paterno,d.materno,d.telefono,d.cedula);
  ELSE
   INSERT INTO secretarios(id_usuario,nombres,apellido_paterno,apellido_materno,telefono) VALUES(uid,d.nombres,d.paterno,d.materno,d.telefono);
  END IF;
 END LOOP;
END $$;
COMMIT;
SELECT 'Pacientes' AS tabla,count(*) FROM pacientes UNION ALL SELECT 'Médicos',count(*) FROM medicos UNION ALL SELECT 'Enfermería',count(*) FROM enfermeria UNION ALL SELECT 'Secretaría',count(*) FROM secretarios UNION ALL SELECT 'Alergias',count(*) FROM alergias UNION ALL SELECT 'CIE-10',count(*) FROM cie10;

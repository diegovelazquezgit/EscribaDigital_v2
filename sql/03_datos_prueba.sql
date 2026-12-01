-- Solo base nueva de demostración. No ejecutar contra una clínica real.
-- Se usa después de 01 y 02. Todas las personas son ficticias.
BEGIN;
SET search_path TO public;
INSERT INTO roles(nombre,descripcion) VALUES ('Administrador','Administración'),('Medico','Atención'),('Secretaria','Agenda'),('Enfermeria','Signos vitales');
INSERT INTO permisos(nombre,descripcion) VALUES ('GESTION','Gestión administrativa'),('ATENCION','Atención clínica'),('AGENDA','Programación'),('SIGNOS','Captura de signos');
INSERT INTO rol_permisos(id_rol,id_permiso) SELECT r.id_rol,p.id_permiso FROM roles r JOIN permisos p ON (r.nombre,p.nombre) IN (('Administrador','GESTION'),('Medico','ATENCION'),('Secretaria','AGENDA'),('Enfermeria','SIGNOS'));
INSERT INTO especialidades(nombre) VALUES ('Medicina General'),('Pediatría'),('Cardiología'),('Dermatología'),('Neurología'),('Oftalmología'),('Ginecología'),('Traumatología'),('Psiquiatría'),('Endocrinología');
-- Hashes de contraseña exclusivos para demo. Generados con PBKDF2-SHA256.
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('admin_demo','admin_demo@example.invalid','pbkdf2:sha256:600000$dfb5ec0f8bd689e1$e03534b63ab20bfa9d87f260ccf0a6afd118f168e592683d1cb5701231f1846c');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='admin_demo' AND r.nombre='Administrador';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('secretaria_demo','secretaria_demo@example.invalid','pbkdf2:sha256:600000$ef9561f1e4d3a7af$1c68b0e7b334f4e94bb7e60821b3b924bc2eb771f59883d7a7cf083b01bdc725');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='secretaria_demo' AND r.nombre='Secretaria';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('enfermeria_demo','enfermeria_demo@example.invalid','pbkdf2:sha256:600000$ef1d425b4b99a2a2$50909e591b9534cb636b7b1b63b034db4f6099aec092cb5eda749696fadf3e97');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='enfermeria_demo' AND r.nombre='Enfermeria';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico01','medico01@example.invalid','pbkdf2:sha256:600000$a8e8f51f9bd9b4ef$f68e092697b08b4bbab721339e41212f576c0c5faf6910a8fa8f1161fac604a5');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico01' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico02','medico02@example.invalid','pbkdf2:sha256:600000$3a0088bb39162517$2f7cbba22804ce029401eb737f7381b82b013345512e433764cda5b5aa6f7898');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico02' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico03','medico03@example.invalid','pbkdf2:sha256:600000$5c418c1e06451608$6798bf271ecee07dc397e85482e6c61f4f480730e255eaa5d68eb93405b8d4d1');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico03' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico04','medico04@example.invalid','pbkdf2:sha256:600000$ee4446e8b1b5253c$a0905525b59aef1f419798ed04964d6e84848cea38d403c3cec556f10f8da1b8');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico04' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico05','medico05@example.invalid','pbkdf2:sha256:600000$fc61b385281a43d7$f9dbe71b55f5ff6d10cb60325b2668a19813406a3642b9249b3bd82880a41757');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico05' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico06','medico06@example.invalid','pbkdf2:sha256:600000$e13f77234c8bc4b1$b385748b882a3db3e9c1738c9e15009a1b930714eddfb7886ab743a935f1c435');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico06' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico07','medico07@example.invalid','pbkdf2:sha256:600000$e970195557d6bc8d$641a44c35120aac35a116fb32449371024215da8aa48d3df837e1b3f77cf5d1e');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico07' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico08','medico08@example.invalid','pbkdf2:sha256:600000$22a1b2ab3c247d54$5d2b0b03fde544a6809d700c3025788b33991c3ad1aba62ceb76eb86a7e8b3cb');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico08' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico09','medico09@example.invalid','pbkdf2:sha256:600000$41746d609d5c7a53$390b172ec322eb015f5c4d5a6b5b824835736db46367ebeef02bcd15f20c9b97');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico09' AND r.nombre='Medico';
INSERT INTO usuarios(nombre_usuario,correo,contrasena_hash) VALUES ('medico10','medico10@example.invalid','pbkdf2:sha256:600000$770557a3196332e9$b38203541b27f92637c12d2cf73cd12cb99a209ef5d0daf18ce65d2aba2610d2');
INSERT INTO usuario_roles(id_usuario,id_rol) SELECT u.id_usuario,r.id_rol FROM usuarios u CROSS JOIN roles r WHERE u.nombre_usuario='medico10' AND r.nombre='Medico';
INSERT INTO medicos(id_usuario,nombres,apellido_paterno,cedula_profesional,telefono,id_especialidad)
SELECT id_usuario,'Médico demo '||right(nombre_usuario,2),'Ficticio','DEMO-M-'||right(nombre_usuario,2),'8000000000',1+((right(nombre_usuario,2)::int-1)%5) FROM usuarios WHERE nombre_usuario LIKE 'medico%';
INSERT INTO secretarios(id_usuario,nombres,apellido_paterno,telefono) SELECT id_usuario,'Secretaría','Demo','8000000000' FROM usuarios WHERE nombre_usuario='secretaria_demo';
INSERT INTO enfermeria(id_usuario,nombres,apellido_paterno,telefono,cedula_profesional) SELECT id_usuario,'Enfermería','Demo','8000000000','DEMO-E-1' FROM usuarios WHERE nombre_usuario='enfermeria_demo';
INSERT INTO pacientes(nombres,apellido_paterno,fecha_nacimiento,genero,telefono,correo,curp) SELECT 'Paciente '||g,'Ficticio',DATE '1980-01-01'+g*100,CASE WHEN g%2=0 THEN 'F' ELSE 'M' END,'8000000000','paciente'||g||'@example.invalid','DEMO'||lpad(g::text,14,'0') FROM generate_series(1,30) g;
INSERT INTO domicilios(id_paciente,calle,numero_ext,colonia,municipio,estado,codigo_postal) SELECT id_paciente,'Calle ficticia','0','Demo','Demo','Demo','00000' FROM pacientes;
INSERT INTO contactos_emergencia(id_paciente,nombre,parentesco,telefono) SELECT id_paciente,'Contacto ficticio','Familiar','8000000000' FROM pacientes;
INSERT INTO antecedentes_medicos(id_paciente,tipo,descripcion) SELECT id_paciente,'Demo','Antecedente ficticio para pruebas' FROM pacientes WHERE id_paciente%2=0;
INSERT INTO alergias(nombre,descripcion) VALUES ('Polen','Ejemplo'),('Látex','Ejemplo');
INSERT INTO pacientes_alergias(id_paciente,id_alergia,severidad) SELECT id_paciente,1,'LEVE' FROM pacientes WHERE id_paciente%3=0;
INSERT INTO cie10(codigo,descripcion) VALUES ('R51','Cefalea'),('R05','Tos'),('R50.9','Fiebre, no especificada'),('Z00.0','Examen médico general');
INSERT INTO medicamentos(nombre,presentacion,concentracion) VALUES ('Medicamento ficticio A','Tableta','No aplica (demo)'),('Medicamento ficticio B','Solución','No aplica (demo)');
INSERT INTO horario_medicos(id_medico,dia_semana,hora_inicio,hora_fin) SELECT m.id_medico,d,'08:00','18:00' FROM medicos m CROSS JOIN unnest(ARRAY['domingo','lunes','martes','miércoles','jueves','viernes','sábado']) d;
-- 50 consultas abiertas de prueba; fecha futura para respetar agenda.
INSERT INTO citas(id_paciente,id_medico,fecha_cita,hora_inicio,hora_fin,motivo,estatus) SELECT 1+(g-1)%25,1+(g-1)%10,CURRENT_DATE+1+(g-1)/10,'09:00','09:30','Consulta ficticia '||g,'PROGRAMADA' FROM generate_series(1,50) g;
INSERT INTO consultas(id_cita,fecha_consulta,hora_inicio,hora_fin,motivo_consulta,estatus) SELECT id_cita,fecha_cita,hora_inicio,hora_fin,motivo,'EN_PROCESO' FROM citas;
INSERT INTO asignaciones_enfermeria(id_consulta,id_enfermeria) SELECT id_consulta,1 FROM consultas;
INSERT INTO signos_vitales(id_consulta,id_enfermeria,presion_sistolica,presion_diastolica,frecuencia_cardiaca,frecuencia_respiratoria,temperatura,saturacion_oxigeno,peso,estatura) SELECT id_consulta,1,120,80,72,16,36.5,98,65,1.65 FROM consultas WHERE id_consulta%2=0;
INSERT INTO diagnosticos(id_consulta,id_cie10,descripcion_clinica) SELECT id_consulta,1+(id_consulta%4),'Ejemplo ficticio, no diagnóstico real' FROM consultas WHERE id_consulta%2=0;
INSERT INTO prescripciones(id_consulta,id_medicamento,dosis,frecuencia,duracion,indicaciones) SELECT id_consulta,1,'Simulada','Simulada','Simulada','Sin uso clínico' FROM consultas WHERE id_consulta%5=0;
INSERT INTO plan_tratamiento(id_consulta,descripcion,indicaciones,seguimiento) SELECT id_consulta,'Plan de ejemplo','No utilizar clínicamente','Revisión simulada' FROM consultas WHERE id_consulta%2=0;
INSERT INTO bitacora_operaciones(id_usuario,accion,tabla_afectada,detalle) SELECT id_usuario,'CARGA','datos_prueba','Carga sintética inicial' FROM usuarios WHERE nombre_usuario='admin_demo';
COMMIT;

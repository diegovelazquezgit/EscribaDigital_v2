-- Prueba transaccional sobre datos de demostración, revertida al finalizar.
\pset pager off
BEGIN;
SET search_path TO public;
CALL sp_obtener_pacientes(2,'Secretaria','p'); FETCH ALL FROM p;
CALL sp_obtener_medicos('m'); FETCH ALL FROM m;
CALL sp_obtener_consultas(4,'c'); FETCH ALL FROM c;
CALL sp_insertar_paciente('Prueba','SP',NULL,DATE '2000-01-01','F','8000000000','sp@example.invalid','DEMO99999999999999');
SELECT id_paciente AS p_id FROM pacientes WHERE curp='DEMO99999999999999' \gset
CALL sp_actualizar_paciente(:p_id,'Prueba editada','SP',NULL,DATE '2000-01-01','F','8000000000','sp@example.invalid','DEMO99999999999999');
SELECT nombres FROM pacientes WHERE id_paciente=:p_id;
CALL sp_insertar_medico('sp_medico','spmedico@example.invalid','NO_LOGIN_TEST','Prueba','SP',NULL,'DEMO-SP-999','8000000000',1);
SELECT id_medico AS m_id FROM medicos WHERE cedula_profesional='DEMO-SP-999' \gset
CALL sp_actualizar_medico(:m_id,'Prueba editada','SP',NULL,'DEMO-SP-999','8000000000',1);
INSERT INTO horario_medicos(id_medico,dia_semana,hora_inicio,hora_fin) SELECT :m_id,d,'08:00','18:00' FROM unnest(ARRAY['domingo','lunes','martes','miércoles','jueves','viernes','sábado']) d;
INSERT INTO citas(id_paciente,id_medico,fecha_cita,hora_inicio,hora_fin,estatus) VALUES(:p_id,:m_id,CURRENT_DATE+1,'10:00','10:30','PROGRAMADA') RETURNING id_cita AS cita_id \gset
CALL sp_insertar_consulta(:cita_id,CURRENT_DATE+1,'10:00','10:30','Prueba','EN_PROCESO');
SELECT id_consulta AS consulta_id FROM consultas WHERE id_cita=:cita_id \gset
CALL sp_cancelar_consulta(:consulta_id);
CALL sp_borrar_medico(:m_id);
CALL sp_borrar_paciente(:p_id);
SELECT estatus FROM pacientes WHERE id_paciente=:p_id; SELECT estatus FROM usuarios WHERE nombre_usuario='sp_medico'; SELECT estatus FROM consultas WHERE id_consulta=:consulta_id;
ROLLBACK;

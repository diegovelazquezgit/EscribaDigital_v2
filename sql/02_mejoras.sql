-- Ejecutar una sola vez después de 01_estructura.sql, con psql -v ON_ERROR_STOP=1.
BEGIN;
SET search_path TO public;
ALTER TABLE medicos ADD CONSTRAINT uq_medico_usuario UNIQUE(id_usuario);
ALTER TABLE secretarios ADD CONSTRAINT uq_secretario_usuario UNIQUE(id_usuario);
ALTER TABLE enfermeria ADD CONSTRAINT uq_enfermeria_usuario UNIQUE(id_usuario);
ALTER TABLE citas ADD CONSTRAINT chk_cita_estado CHECK(estatus IN ('PROGRAMADA','EN_PROCESO','ATENDIDA','CANCELADA'));
ALTER TABLE signos_vitales ADD CONSTRAINT chk_signos_positivos CHECK(presion_sistolica>0 AND presion_diastolica>0 AND frecuencia_cardiaca>0 AND frecuencia_respiratoria>0 AND temperatura>0);
-- Bajas lógicas de catálogos y registros dependientes. Las relaciones no se destruyen.
DO $$ DECLARE t text; BEGIN
FOREACH t IN ARRAY ARRAY['roles','permisos','usuario_roles','rol_permisos','especialidades','alergias','cie10','medicamentos','secretarios','enfermeria','domicilios','contactos_emergencia','antecedentes_medicos','pacientes_alergias','signos_vitales','diagnosticos','prescripciones','plan_tratamiento'] LOOP
 EXECUTE format('ALTER TABLE %I ADD COLUMN activo boolean NOT NULL DEFAULT true',t);
END LOOP; END; $$;
CREATE TABLE asignaciones_enfermeria (id_consulta bigint REFERENCES consultas, id_enfermeria bigint REFERENCES enfermeria, activo boolean NOT NULL DEFAULT true, PRIMARY KEY(id_consulta,id_enfermeria));
CREATE OR REPLACE PROCEDURE sp_obtener_pacientes(IN p_id_usuario bigint, IN p_rol varchar, INOUT p_pacientes refcursor) LANGUAGE plpgsql AS $$ BEGIN
 OPEN p_pacientes FOR SELECT p.id_paciente,p.nombres,p.apellido_paterno,p.apellido_materno,p.fecha_nacimiento,p.genero,p.telefono,p.correo,p.curp FROM pacientes p WHERE p.estatus AND (p_rol='Secretaria' OR (p_rol='Medico' AND EXISTS(SELECT 1 FROM citas ci JOIN medicos m USING(id_medico) WHERE ci.id_paciente=p.id_paciente AND m.id_usuario=p_id_usuario)) OR (p_rol='Enfermeria' AND EXISTS(SELECT 1 FROM citas ci JOIN consultas c USING(id_cita) JOIN asignaciones_enfermeria a USING(id_consulta) JOIN enfermeria e USING(id_enfermeria) WHERE ci.id_paciente=p.id_paciente AND e.id_usuario=p_id_usuario AND e.activo AND a.activo))) ORDER BY p.id_paciente;
END; $$;
CREATE INDEX idx_citas_medico_fecha ON citas(id_medico,fecha_cita);
CREATE INDEX idx_citas_paciente_fecha ON citas(id_paciente,fecha_cita);
CREATE INDEX idx_bitacora_fecha ON bitacora_operaciones(fecha_hora);
-- Agenda: serializa por médico y paciente, comprueba horarios y solapamientos.
CREATE FUNCTION validar_cita() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_OP='UPDATE' AND (NEW.id_medico,NEW.id_paciente,NEW.fecha_cita,NEW.hora_inicio,NEW.hora_fin) IS NOT DISTINCT FROM (OLD.id_medico,OLD.id_paciente,OLD.fecha_cita,OLD.hora_inicio,OLD.hora_fin) THEN RETURN NEW; END IF;
 IF TG_OP='UPDATE' AND OLD.estatus <> 'PROGRAMADA' THEN RAISE EXCEPTION 'Cita no editable'; END IF;
 IF NEW.estatus='CANCELADA' THEN RETURN NEW; END IF;
 PERFORM 1 FROM medicos WHERE id_medico=NEW.id_medico FOR UPDATE;
 PERFORM 1 FROM pacientes WHERE id_paciente=NEW.id_paciente FOR UPDATE;
 IF NEW.fecha_cita<CURRENT_DATE OR NOT EXISTS(SELECT 1 FROM pacientes WHERE id_paciente=NEW.id_paciente AND estatus) OR NOT EXISTS(SELECT 1 FROM medicos m JOIN usuarios u USING(id_usuario) WHERE m.id_medico=NEW.id_medico AND u.estatus) THEN RAISE EXCEPTION 'Fecha o participantes no válidos'; END IF;
 IF NOT EXISTS(SELECT 1 FROM horario_medicos h WHERE h.id_medico=NEW.id_medico AND h.activo AND lower(h.dia_semana)=(ARRAY['domingo','lunes','martes','miércoles','jueves','viernes','sábado'])[extract(dow from NEW.fecha_cita)::int+1] AND NEW.hora_inicio>=h.hora_inicio AND NEW.hora_fin<=h.hora_fin) THEN RAISE EXCEPTION 'Fuera del horario del médico'; END IF;
 IF EXISTS(SELECT 1 FROM citas c WHERE c.id_cita<>NEW.id_cita AND c.fecha_cita=NEW.fecha_cita AND c.estatus IN ('PROGRAMADA','EN_PROCESO') AND (c.id_medico=NEW.id_medico OR c.id_paciente=NEW.id_paciente) AND c.hora_inicio<NEW.hora_fin AND c.hora_fin>NEW.hora_inicio) THEN RAISE EXCEPTION 'Conflicto de horario'; END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER tr_validar_cita BEFORE INSERT OR UPDATE ON citas FOR EACH ROW EXECUTE FUNCTION validar_cita();
CREATE FUNCTION sincronizar_cita() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
 UPDATE citas SET estatus=CASE NEW.estatus WHEN 'COMPLETADA' THEN 'ATENDIDA' WHEN 'CANCELADA' THEN 'CANCELADA' ELSE 'EN_PROCESO' END WHERE id_cita=NEW.id_cita;
 RETURN NEW; END; $$;
CREATE TRIGGER tr_sincronizar_cita AFTER INSERT OR UPDATE OF estatus ON consultas FOR EACH ROW EXECUTE FUNCTION sincronizar_cita();
UPDATE citas ci SET estatus=CASE c.estatus WHEN 'COMPLETADA' THEN 'ATENDIDA' WHEN 'CANCELADA' THEN 'CANCELADA' ELSE 'EN_PROCESO' END FROM consultas c WHERE c.id_cita=ci.id_cita;
-- Auditoría de cambios, omite hashes. El actor se establece por conexión Flask.
CREATE FUNCTION auditar_cambio() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE actor bigint; antes jsonb; despues jsonb; ident bigint;
BEGIN
 actor:=NULLIF(current_setting('app.usuario',true),'')::bigint;
 IF actor IS NULL THEN IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF; END IF;
 IF TG_OP<>'INSERT' THEN antes:=to_jsonb(OLD)-'contrasena_hash'; END IF;
 IF TG_OP<>'DELETE' THEN despues:=to_jsonb(NEW)-'contrasena_hash'; END IF;
 ident:=NULLIF(COALESCE(despues,antes)->>TG_ARGV[0],'')::bigint;
 INSERT INTO bitacora_operaciones(id_usuario,accion,tabla_afectada,id_registro_afectado,datos_anteriores,datos_nuevos) VALUES(actor,TG_OP,TG_TABLE_NAME,ident,antes,despues);
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END; $$;
DO $$ DECLARE r record; BEGIN FOR r IN SELECT table_name FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE' AND table_name<>'bitacora_operaciones' LOOP
 EXECUTE format('CREATE TRIGGER tr_auditar AFTER INSERT OR UPDATE OR DELETE ON %I FOR EACH ROW EXECUTE FUNCTION auditar_cambio(%L)',r.table_name,(SELECT k.column_name FROM information_schema.table_constraints c JOIN information_schema.key_column_usage k USING(constraint_name,table_schema,table_name) WHERE c.table_schema='public' AND c.table_name=r.table_name AND c.constraint_type='PRIMARY KEY' ORDER BY k.ordinal_position LIMIT 1));
END LOOP; END; $$;
CREATE TABLE notas_firmadas (id_consulta bigint PRIMARY KEY REFERENCES consultas, version integer NOT NULL CHECK(version>0), huella text NOT NULL, id_usuario bigint NOT NULL REFERENCES usuarios, fecha_firma timestamptz NOT NULL DEFAULT now());
CREATE TRIGGER tr_auditar AFTER INSERT ON notas_firmadas FOR EACH ROW EXECUTE FUNCTION auditar_cambio('id_consulta');
CREATE FUNCTION proteger_consulta() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
 IF TG_OP='UPDATE' AND OLD.estatus IN ('COMPLETADA','CANCELADA') THEN RAISE EXCEPTION 'Consulta cerrada'; END IF;
 IF NEW.estatus='COMPLETADA' AND NOT EXISTS(SELECT 1 FROM notas_firmadas WHERE id_consulta=NEW.id_consulta) THEN RAISE EXCEPTION 'Firma requerida'; END IF;
 RETURN NEW; END; $$;
CREATE TRIGGER tr_proteger_consulta BEFORE INSERT OR UPDATE ON consultas FOR EACH ROW EXECUTE FUNCTION proteger_consulta();
COMMIT;

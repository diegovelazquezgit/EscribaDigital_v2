--
-- PostgreSQL database dump
--


-- Dumped from database version 16.15
-- Dumped by pg_dump version 16.15 (Debian 16.15-1.pgdg12+2)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: sp_actualizar_medico(bigint, character varying, character varying, character varying, character varying, character varying, bigint); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_actualizar_medico(IN p_id_medico bigint, IN p_nombres character varying, IN p_apellido_paterno character varying, IN p_apellido_materno character varying, IN p_cedula_profesional character varying, IN p_telefono character varying, IN p_id_especialidad bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN

    UPDATE medicos
    SET nombres = p_nombres,
        apellido_paterno = p_apellido_paterno,
        apellido_materno = p_apellido_materno,
        cedula_profesional = p_cedula_profesional,
        telefono = p_telefono,
        id_especialidad = p_id_especialidad
    WHERE id_medico = p_id_medico;

END;
$$;


--
-- Name: sp_actualizar_paciente(bigint, character varying, character varying, character varying, date, character varying, character varying, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_actualizar_paciente(IN p_id_paciente bigint, IN p_nombres character varying, IN p_apellido_paterno character varying, IN p_apellido_materno character varying, IN p_fecha_nacimiento date, IN p_genero character varying, IN p_telefono character varying, IN p_correo character varying, IN p_curp character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN

    UPDATE pacientes
    SET nombres = p_nombres,
        apellido_paterno = p_apellido_paterno,
        apellido_materno = p_apellido_materno,
        fecha_nacimiento = p_fecha_nacimiento,
        genero = p_genero,
        telefono = p_telefono,
        correo = p_correo,
        curp = p_curp
    WHERE id_paciente = p_id_paciente;

END;
$$;


--
-- Name: sp_borrar_medico(bigint); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_borrar_medico(IN p_id_medico bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE usuarios
    SET estatus = FALSE
    WHERE id_usuario = (
        SELECT id_usuario
        FROM medicos
        WHERE id_medico = p_id_medico
    );
END;
$$;


--
-- Name: sp_borrar_paciente(bigint); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_borrar_paciente(IN p_id_paciente bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE pacientes
    SET estatus = FALSE
    WHERE id_paciente = p_id_paciente;
END;
$$;


--
-- Name: sp_cancelar_consulta(bigint); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_cancelar_consulta(IN p_id_consulta bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE consultas
    SET estatus = 'CANCELADA'
    WHERE id_consulta = p_id_consulta
    AND estatus = 'EN_PROCESO';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No se puede cancelar la consulta';
    END IF;
END;
$$;


--
-- Name: sp_insertar_consulta(bigint, date, time without time zone, time without time zone, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_insertar_consulta(IN p_id_cita bigint, IN p_fecha_consulta date, IN p_hora_inicio time without time zone, IN p_hora_fin time without time zone, IN p_motivo_consulta character varying, IN p_estatus character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN

    INSERT INTO consultas (
        id_cita,
        fecha_consulta,
        hora_inicio,
        hora_fin,
        motivo_consulta,
        estatus
    )
    VALUES (
        p_id_cita,
        p_fecha_consulta,
        p_hora_inicio,
        p_hora_fin,
        p_motivo_consulta,
        p_estatus
    );

END;
$$;


--
-- Name: sp_insertar_medico(character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, bigint); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_insertar_medico(IN p_nombre_usuario character varying, IN p_correo character varying, IN p_contrasena_hash character varying, IN p_nombres character varying, IN p_apellido_paterno character varying, IN p_apellido_materno character varying, IN p_cedula_profesional character varying, IN p_telefono character varying, IN p_id_especialidad bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id_usuario BIGINT;
    v_id_rol BIGINT;
BEGIN

    INSERT INTO usuarios (
        nombre_usuario,
        correo,
        contrasena_hash
    )
    VALUES (
        p_nombre_usuario,
        p_correo,
        p_contrasena_hash
    )
    RETURNING id_usuario INTO v_id_usuario;

    SELECT id_rol
    INTO v_id_rol
    FROM roles
    WHERE nombre = 'Medico';

    INSERT INTO usuario_roles (
        id_usuario,
        id_rol
    )
    VALUES (
        v_id_usuario,
        v_id_rol
    );

    INSERT INTO medicos (
        id_usuario,
        nombres,
        apellido_paterno,
        apellido_materno,
        cedula_profesional,
        telefono,
        id_especialidad
    )
    VALUES (
        v_id_usuario,
        p_nombres,
        p_apellido_paterno,
        p_apellido_materno,
        p_cedula_profesional,
        p_telefono,
        p_id_especialidad
    );

END;
$$;


--
-- Name: sp_insertar_paciente(character varying, character varying, character varying, date, character varying, character varying, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_insertar_paciente(IN p_nombres character varying, IN p_apellido_paterno character varying, IN p_apellido_materno character varying, IN p_fecha_nacimiento date, IN p_genero character varying, IN p_telefono character varying, IN p_correo character varying, IN p_curp character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN

    INSERT INTO pacientes (
        nombres,
        apellido_paterno,
        apellido_materno,
        fecha_nacimiento,
        genero,
        telefono,
        correo,
        curp
    )
    VALUES (
        p_nombres,
        p_apellido_paterno,
        p_apellido_materno,
        p_fecha_nacimiento,
        p_genero,
        p_telefono,
        p_correo,
        p_curp
    );

END;
$$;


--
-- Name: sp_obtener_consultas(bigint, refcursor); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_obtener_consultas(IN p_id_usuario bigint, INOUT p_consultas refcursor)
    LANGUAGE plpgsql
    AS $$
BEGIN

    OPEN p_consultas FOR

    SELECT c.id_consulta,
           c.fecha_consulta,
           c.hora_inicio,
           c.hora_fin,
           c.motivo_consulta,
           c.estatus,
           p.nombres,
           p.apellido_paterno,
           m.nombres,
           m.apellido_paterno
    FROM consultas c
    INNER JOIN citas ci
        ON c.id_cita = ci.id_cita
    INNER JOIN pacientes p
        ON ci.id_paciente = p.id_paciente
    INNER JOIN medicos m
        ON ci.id_medico = m.id_medico
    WHERE m.id_usuario = p_id_usuario
    ORDER BY c.id_consulta;

END;
$$;


--
-- Name: sp_obtener_medicos(refcursor); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_obtener_medicos(INOUT p_medicos refcursor)
    LANGUAGE plpgsql
    AS $$
BEGIN
    OPEN p_medicos FOR
    SELECT m.id_medico,
           m.nombres,
           m.apellido_paterno,
           m.apellido_materno,
           m.cedula_profesional,
           m.telefono,
           e.nombre
    FROM medicos m
    LEFT JOIN especialidades e
        ON m.id_especialidad = e.id_especialidad
    INNER JOIN usuarios u
        ON m.id_usuario = u.id_usuario
    WHERE u.estatus = TRUE
    ORDER BY m.id_medico;
END;
$$;


--
-- Name: sp_obtener_pacientes(bigint, character varying, refcursor); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.sp_obtener_pacientes(IN p_id_usuario bigint, IN p_rol character varying, INOUT p_pacientes refcursor)
    LANGUAGE plpgsql
    AS $$
BEGIN

    OPEN p_pacientes FOR

    SELECT p.id_paciente,
           p.nombres,
           p.apellido_paterno,
           p.apellido_materno,
           p.fecha_nacimiento,
           p.genero,
           p.telefono,
           p.correo,
           p.curp
    FROM pacientes p
    WHERE p.estatus = TRUE
      AND (
          p_rol IN ('Secretaria', 'Enfermeria')
          OR (
              p_rol = 'Medico'
              AND EXISTS (
                  SELECT 1
                  FROM citas ci
                  INNER JOIN medicos m
                      ON ci.id_medico = m.id_medico
                  WHERE ci.id_paciente = p.id_paciente
                    AND m.id_usuario = p_id_usuario
              )
          )
      )
    ORDER BY p.id_paciente;

END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: alergias; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alergias (
    id_alergia bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion character varying(255)
);


--
-- Name: alergias_id_alergia_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.alergias_id_alergia_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: alergias_id_alergia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.alergias_id_alergia_seq OWNED BY public.alergias.id_alergia;


--
-- Name: antecedentes_medicos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.antecedentes_medicos (
    id_antecedentes bigint NOT NULL,
    id_paciente bigint NOT NULL,
    tipo character varying(60) NOT NULL,
    descripcion text NOT NULL
);


--
-- Name: antecedentes_medicos_id_antecedentes_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.antecedentes_medicos_id_antecedentes_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: antecedentes_medicos_id_antecedentes_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.antecedentes_medicos_id_antecedentes_seq OWNED BY public.antecedentes_medicos.id_antecedentes;


--
-- Name: bitacora_operaciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bitacora_operaciones (
    id_bitacora bigint NOT NULL,
    id_usuario bigint NOT NULL,
    accion character varying(40) NOT NULL,
    tabla_afectada character varying(80) NOT NULL,
    id_registro_afectado bigint,
    fecha_hora timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    detalle text,
    datos_anteriores jsonb,
    datos_nuevos jsonb
);


--
-- Name: bitacora_operaciones_id_bitacora_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bitacora_operaciones_id_bitacora_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bitacora_operaciones_id_bitacora_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bitacora_operaciones_id_bitacora_seq OWNED BY public.bitacora_operaciones.id_bitacora;


--
-- Name: cie10; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cie10 (
    id_cie10 bigint NOT NULL,
    codigo character varying(10) NOT NULL,
    descripcion character varying(255) NOT NULL
);


--
-- Name: cie10_id_cie10_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cie10_id_cie10_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cie10_id_cie10_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cie10_id_cie10_seq OWNED BY public.cie10.id_cie10;


--
-- Name: citas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.citas (
    id_cita bigint NOT NULL,
    id_paciente bigint NOT NULL,
    id_medico bigint NOT NULL,
    fecha_cita date NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_fin time without time zone NOT NULL,
    motivo character varying(255),
    estatus character varying(30) NOT NULL,
    CONSTRAINT chk_horas_cita CHECK ((hora_fin > hora_inicio))
);


--
-- Name: citas_id_cita_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.citas_id_cita_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: citas_id_cita_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.citas_id_cita_seq OWNED BY public.citas.id_cita;


--
-- Name: consultas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.consultas (
    id_consulta bigint NOT NULL,
    id_cita bigint NOT NULL,
    fecha_consulta date NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_fin time without time zone NOT NULL,
    motivo_consulta character varying(255) NOT NULL,
    estatus character varying(30) NOT NULL,
    CONSTRAINT chk_estatus_consulta CHECK (((estatus)::text = ANY ((ARRAY['EN_PROCESO'::character varying, 'COMPLETADA'::character varying, 'CANCELADA'::character varying])::text[]))),
    CONSTRAINT chk_horas_consulta CHECK ((hora_fin > hora_inicio))
);


--
-- Name: consultas_id_consulta_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.consultas_id_consulta_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: consultas_id_consulta_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.consultas_id_consulta_seq OWNED BY public.consultas.id_consulta;


--
-- Name: contactos_emergencia; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contactos_emergencia (
    id_contactos_emergencia bigint NOT NULL,
    id_paciente bigint NOT NULL,
    nombre character varying(120) NOT NULL,
    parentesco character varying(60) NOT NULL,
    telefono character varying(20) NOT NULL
);


--
-- Name: contactos_emergencia_id_contactos_emergencia_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.contactos_emergencia_id_contactos_emergencia_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: contactos_emergencia_id_contactos_emergencia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.contactos_emergencia_id_contactos_emergencia_seq OWNED BY public.contactos_emergencia.id_contactos_emergencia;


--
-- Name: diagnosticos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.diagnosticos (
    id_diagnostico bigint NOT NULL,
    id_consulta bigint NOT NULL,
    id_cie10 bigint NOT NULL,
    descripcion_clinica text
);


--
-- Name: diagnosticos_id_diagnostico_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.diagnosticos_id_diagnostico_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: diagnosticos_id_diagnostico_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.diagnosticos_id_diagnostico_seq OWNED BY public.diagnosticos.id_diagnostico;


--
-- Name: domicilios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.domicilios (
    id_domicilio bigint NOT NULL,
    id_paciente bigint NOT NULL,
    calle character varying(255) NOT NULL,
    numero_ext character varying(50) NOT NULL,
    numero_int character varying(50),
    colonia character varying(255) NOT NULL,
    municipio character varying(255) NOT NULL,
    estado character varying(255) NOT NULL,
    codigo_postal character varying(10) NOT NULL
);


--
-- Name: domicilios_id_domicilio_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.domicilios_id_domicilio_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: domicilios_id_domicilio_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.domicilios_id_domicilio_seq OWNED BY public.domicilios.id_domicilio;


--
-- Name: enfermeria; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.enfermeria (
    id_enfermeria bigint NOT NULL,
    id_usuario bigint NOT NULL,
    nombres character varying(100) NOT NULL,
    apellido_materno character varying(80),
    apellido_paterno character varying(80) NOT NULL,
    telefono character varying(20) NOT NULL,
    cedula_profesional character varying(30) NOT NULL
);


--
-- Name: enfermeria_id_enfermeria_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.enfermeria_id_enfermeria_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: enfermeria_id_enfermeria_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.enfermeria_id_enfermeria_seq OWNED BY public.enfermeria.id_enfermeria;


--
-- Name: especialidades; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.especialidades (
    id_especialidad bigint NOT NULL,
    nombre character varying(100) NOT NULL
);


--
-- Name: especialidades_id_especialidad_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.especialidades_id_especialidad_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: especialidades_id_especialidad_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.especialidades_id_especialidad_seq OWNED BY public.especialidades.id_especialidad;


--
-- Name: horario_medicos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.horario_medicos (
    id_horario bigint NOT NULL,
    id_medico bigint NOT NULL,
    dia_semana character varying(15) NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_fin time without time zone NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_horario CHECK ((hora_fin > hora_inicio))
);


--
-- Name: horario_medicos_id_horario_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.horario_medicos_id_horario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: horario_medicos_id_horario_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.horario_medicos_id_horario_seq OWNED BY public.horario_medicos.id_horario;


--
-- Name: medicamentos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.medicamentos (
    id_medicamento bigint NOT NULL,
    nombre character varying(120) NOT NULL,
    presentacion character varying(80) NOT NULL,
    concentracion character varying(60) NOT NULL
);


--
-- Name: medicamentos_id_medicamento_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.medicamentos_id_medicamento_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: medicamentos_id_medicamento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.medicamentos_id_medicamento_seq OWNED BY public.medicamentos.id_medicamento;


--
-- Name: medicos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.medicos (
    id_medico bigint NOT NULL,
    id_usuario bigint NOT NULL,
    nombres character varying(100) NOT NULL,
    apellido_materno character varying(80),
    apellido_paterno character varying(80) NOT NULL,
    cedula_profesional character varying(30) NOT NULL,
    telefono character varying(20) NOT NULL,
    id_especialidad bigint NOT NULL
);


--
-- Name: medicos_id_medico_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.medicos_id_medico_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: medicos_id_medico_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.medicos_id_medico_seq OWNED BY public.medicos.id_medico;


--
-- Name: pacientes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pacientes (
    id_paciente bigint NOT NULL,
    nombres character varying(100) NOT NULL,
    apellido_paterno character varying(80) NOT NULL,
    apellido_materno character varying(80),
    fecha_nacimiento date NOT NULL,
    genero character varying(30) NOT NULL,
    telefono character varying(20) NOT NULL,
    correo character varying(150),
    curp character varying(18) NOT NULL,
    fecha_registro timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    estatus boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_fecha_nacimiento CHECK ((fecha_nacimiento <= CURRENT_DATE))
);


--
-- Name: pacientes_alergias; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pacientes_alergias (
    id_paciente_alergia bigint NOT NULL,
    id_alergia bigint NOT NULL,
    id_paciente bigint NOT NULL,
    severidad character varying(30) NOT NULL
);


--
-- Name: pacientes_alergias_id_paciente_alergia_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pacientes_alergias_id_paciente_alergia_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pacientes_alergias_id_paciente_alergia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pacientes_alergias_id_paciente_alergia_seq OWNED BY public.pacientes_alergias.id_paciente_alergia;


--
-- Name: pacientes_id_paciente_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pacientes_id_paciente_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pacientes_id_paciente_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pacientes_id_paciente_seq OWNED BY public.pacientes.id_paciente;


--
-- Name: permisos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.permisos (
    id_permiso bigint NOT NULL,
    nombre character varying(80) NOT NULL,
    descripcion character varying(255)
);


--
-- Name: permisos_id_permiso_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.permisos_id_permiso_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: permisos_id_permiso_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.permisos_id_permiso_seq OWNED BY public.permisos.id_permiso;


--
-- Name: plan_tratamiento; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plan_tratamiento (
    id_plan_tratamiento bigint NOT NULL,
    id_consulta bigint NOT NULL,
    descripcion text NOT NULL,
    indicaciones text,
    seguimiento text
);


--
-- Name: plan_tratamiento_id_plan_tratamiento_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.plan_tratamiento_id_plan_tratamiento_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: plan_tratamiento_id_plan_tratamiento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.plan_tratamiento_id_plan_tratamiento_seq OWNED BY public.plan_tratamiento.id_plan_tratamiento;


--
-- Name: prescripciones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.prescripciones (
    id_prescripcion bigint NOT NULL,
    id_consulta bigint NOT NULL,
    id_medicamento bigint NOT NULL,
    dosis character varying(80) NOT NULL,
    frecuencia character varying(80) NOT NULL,
    duracion character varying(80) NOT NULL,
    indicaciones text
);


--
-- Name: prescripciones_id_prescripcion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.prescripciones_id_prescripcion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: prescripciones_id_prescripcion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.prescripciones_id_prescripcion_seq OWNED BY public.prescripciones.id_prescripcion;


--
-- Name: rol_permisos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rol_permisos (
    id_permiso bigint NOT NULL,
    id_rol bigint NOT NULL
);


--
-- Name: roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.roles (
    id_rol bigint NOT NULL,
    nombre character varying(60) NOT NULL,
    descripcion character varying(255)
);


--
-- Name: roles_id_rol_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.roles_id_rol_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: roles_id_rol_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.roles_id_rol_seq OWNED BY public.roles.id_rol;


--
-- Name: secretarios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.secretarios (
    id_secretario bigint NOT NULL,
    id_usuario bigint NOT NULL,
    nombres character varying(100) NOT NULL,
    apellido_materno character varying(80),
    apellido_paterno character varying(80) NOT NULL,
    telefono character varying(20) NOT NULL
);


--
-- Name: secretarios_id_secretario_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.secretarios_id_secretario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: secretarios_id_secretario_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.secretarios_id_secretario_seq OWNED BY public.secretarios.id_secretario;


--
-- Name: signos_vitales; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.signos_vitales (
    id_signos_vitales bigint NOT NULL,
    id_consulta bigint NOT NULL,
    id_enfermeria bigint NOT NULL,
    presion_sistolica smallint NOT NULL,
    presion_diastolica smallint NOT NULL,
    frecuencia_cardiaca smallint NOT NULL,
    frecuencia_respiratoria smallint NOT NULL,
    temperatura numeric(4,1) NOT NULL,
    saturacion_oxigeno numeric(5,2) NOT NULL,
    peso numeric(6,2) NOT NULL,
    estatura numeric(4,2) NOT NULL,
    fecha_registro timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_estatura CHECK ((estatura > (0)::numeric)),
    CONSTRAINT chk_peso CHECK ((peso > (0)::numeric)),
    CONSTRAINT chk_saturacion CHECK (((saturacion_oxigeno >= (0)::numeric) AND (saturacion_oxigeno <= (100)::numeric)))
);


--
-- Name: signos_vitales_id_signos_vitales_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.signos_vitales_id_signos_vitales_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: signos_vitales_id_signos_vitales_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.signos_vitales_id_signos_vitales_seq OWNED BY public.signos_vitales.id_signos_vitales;


--
-- Name: usuario_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usuario_roles (
    id_usuario bigint NOT NULL,
    id_rol bigint NOT NULL
);


--
-- Name: usuarios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usuarios (
    id_usuario bigint NOT NULL,
    nombre_usuario character varying(60) NOT NULL,
    correo character varying(150) NOT NULL,
    contrasena_hash character varying(255) NOT NULL,
    fecha_creacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    estatus boolean DEFAULT true NOT NULL
);


--
-- Name: usuarios_id_usuario_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.usuarios_id_usuario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: usuarios_id_usuario_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.usuarios_id_usuario_seq OWNED BY public.usuarios.id_usuario;


--
-- Name: vw_consultas_pendientes; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_consultas_pendientes AS
 SELECT c.id_consulta,
    c.fecha_consulta,
    c.hora_inicio,
    c.hora_fin,
    c.motivo_consulta,
    p.nombres,
    p.apellido_paterno,
    m.nombres AS nombre_medico,
    m.apellido_paterno AS apellido_medico
   FROM (((public.consultas c
     JOIN public.citas ci ON ((c.id_cita = ci.id_cita)))
     JOIN public.pacientes p ON ((ci.id_paciente = p.id_paciente)))
     JOIN public.medicos m ON ((ci.id_medico = m.id_medico)))
  WHERE ((c.estatus)::text = 'EN_PROCESO'::text);


--
-- Name: vw_consultas_por_especialidad; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_consultas_por_especialidad AS
 SELECT e.id_especialidad,
    e.nombre AS especialidad,
    count(c.id_consulta) AS total_consultas
   FROM (((public.especialidades e
     LEFT JOIN public.medicos m ON ((e.id_especialidad = m.id_especialidad)))
     LEFT JOIN public.citas ci ON ((m.id_medico = ci.id_medico)))
     LEFT JOIN public.consultas c ON (((ci.id_cita = c.id_cita) AND ((c.estatus)::text <> 'CANCELADA'::text))))
  GROUP BY e.id_especialidad, e.nombre;


--
-- Name: vw_historial_medicos; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_historial_medicos AS
 SELECT m.id_medico,
    m.nombres,
    m.apellido_paterno,
    m.apellido_materno,
    e.nombre AS especialidad,
    count(c.id_consulta) AS total_consultas,
    m.id_usuario
   FROM (((public.medicos m
     LEFT JOIN public.especialidades e ON ((m.id_especialidad = e.id_especialidad)))
     LEFT JOIN public.citas ci ON ((m.id_medico = ci.id_medico)))
     LEFT JOIN public.consultas c ON (((ci.id_cita = c.id_cita) AND ((c.estatus)::text <> 'CANCELADA'::text))))
  GROUP BY m.id_medico, m.nombres, m.apellido_paterno, m.apellido_materno, e.nombre, m.id_usuario;


--
-- Name: vw_indicadores_atencion; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_indicadores_atencion AS
 SELECT count(DISTINCT
        CASE
            WHEN ((c.estatus)::text = 'COMPLETADA'::text) THEN ci.id_paciente
            ELSE NULL::bigint
        END) AS total_pacientes_atendidos,
    count(c.id_consulta) AS total_consultas_realizadas,
    count(
        CASE
            WHEN ((c.estatus)::text = 'COMPLETADA'::text) THEN 1
            ELSE NULL::integer
        END) AS consultas_completadas,
    m.id_usuario
   FROM ((public.medicos m
     LEFT JOIN public.citas ci ON ((m.id_medico = ci.id_medico)))
     LEFT JOIN public.consultas c ON (((ci.id_cita = c.id_cita) AND ((c.estatus)::text <> 'CANCELADA'::text))))
  GROUP BY m.id_usuario;


--
-- Name: vw_pacientes_ultima_consulta; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.vw_pacientes_ultima_consulta AS
 SELECT p.id_paciente,
    p.nombres,
    p.apellido_paterno,
    p.apellido_materno,
    max(c.fecha_consulta) AS ultima_consulta,
    m.id_usuario
   FROM (((public.pacientes p
     JOIN public.citas ci ON ((p.id_paciente = ci.id_paciente)))
     JOIN public.consultas c ON ((ci.id_cita = c.id_cita)))
     JOIN public.medicos m ON ((ci.id_medico = m.id_medico)))
  WHERE ((c.estatus)::text = 'COMPLETADA'::text)
  GROUP BY p.id_paciente, p.nombres, p.apellido_paterno, p.apellido_materno, m.id_usuario;


--
-- Name: alergias id_alergia; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alergias ALTER COLUMN id_alergia SET DEFAULT nextval('public.alergias_id_alergia_seq'::regclass);


--
-- Name: antecedentes_medicos id_antecedentes; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.antecedentes_medicos ALTER COLUMN id_antecedentes SET DEFAULT nextval('public.antecedentes_medicos_id_antecedentes_seq'::regclass);


--
-- Name: bitacora_operaciones id_bitacora; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bitacora_operaciones ALTER COLUMN id_bitacora SET DEFAULT nextval('public.bitacora_operaciones_id_bitacora_seq'::regclass);


--
-- Name: cie10 id_cie10; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cie10 ALTER COLUMN id_cie10 SET DEFAULT nextval('public.cie10_id_cie10_seq'::regclass);


--
-- Name: citas id_cita; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.citas ALTER COLUMN id_cita SET DEFAULT nextval('public.citas_id_cita_seq'::regclass);


--
-- Name: consultas id_consulta; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consultas ALTER COLUMN id_consulta SET DEFAULT nextval('public.consultas_id_consulta_seq'::regclass);


--
-- Name: contactos_emergencia id_contactos_emergencia; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contactos_emergencia ALTER COLUMN id_contactos_emergencia SET DEFAULT nextval('public.contactos_emergencia_id_contactos_emergencia_seq'::regclass);


--
-- Name: diagnosticos id_diagnostico; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.diagnosticos ALTER COLUMN id_diagnostico SET DEFAULT nextval('public.diagnosticos_id_diagnostico_seq'::regclass);


--
-- Name: domicilios id_domicilio; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.domicilios ALTER COLUMN id_domicilio SET DEFAULT nextval('public.domicilios_id_domicilio_seq'::regclass);


--
-- Name: enfermeria id_enfermeria; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enfermeria ALTER COLUMN id_enfermeria SET DEFAULT nextval('public.enfermeria_id_enfermeria_seq'::regclass);


--
-- Name: especialidades id_especialidad; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.especialidades ALTER COLUMN id_especialidad SET DEFAULT nextval('public.especialidades_id_especialidad_seq'::regclass);


--
-- Name: horario_medicos id_horario; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horario_medicos ALTER COLUMN id_horario SET DEFAULT nextval('public.horario_medicos_id_horario_seq'::regclass);


--
-- Name: medicamentos id_medicamento; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicamentos ALTER COLUMN id_medicamento SET DEFAULT nextval('public.medicamentos_id_medicamento_seq'::regclass);


--
-- Name: medicos id_medico; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicos ALTER COLUMN id_medico SET DEFAULT nextval('public.medicos_id_medico_seq'::regclass);


--
-- Name: pacientes id_paciente; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes ALTER COLUMN id_paciente SET DEFAULT nextval('public.pacientes_id_paciente_seq'::regclass);


--
-- Name: pacientes_alergias id_paciente_alergia; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes_alergias ALTER COLUMN id_paciente_alergia SET DEFAULT nextval('public.pacientes_alergias_id_paciente_alergia_seq'::regclass);


--
-- Name: permisos id_permiso; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permisos ALTER COLUMN id_permiso SET DEFAULT nextval('public.permisos_id_permiso_seq'::regclass);


--
-- Name: plan_tratamiento id_plan_tratamiento; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_tratamiento ALTER COLUMN id_plan_tratamiento SET DEFAULT nextval('public.plan_tratamiento_id_plan_tratamiento_seq'::regclass);


--
-- Name: prescripciones id_prescripcion; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescripciones ALTER COLUMN id_prescripcion SET DEFAULT nextval('public.prescripciones_id_prescripcion_seq'::regclass);


--
-- Name: roles id_rol; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles ALTER COLUMN id_rol SET DEFAULT nextval('public.roles_id_rol_seq'::regclass);


--
-- Name: secretarios id_secretario; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.secretarios ALTER COLUMN id_secretario SET DEFAULT nextval('public.secretarios_id_secretario_seq'::regclass);


--
-- Name: signos_vitales id_signos_vitales; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signos_vitales ALTER COLUMN id_signos_vitales SET DEFAULT nextval('public.signos_vitales_id_signos_vitales_seq'::regclass);


--
-- Name: usuarios id_usuario; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios ALTER COLUMN id_usuario SET DEFAULT nextval('public.usuarios_id_usuario_seq'::regclass);


--
-- Name: alergias alergias_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alergias
    ADD CONSTRAINT alergias_nombre_key UNIQUE (nombre);


--
-- Name: alergias alergias_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alergias
    ADD CONSTRAINT alergias_pkey PRIMARY KEY (id_alergia);


--
-- Name: antecedentes_medicos antecedentes_medicos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.antecedentes_medicos
    ADD CONSTRAINT antecedentes_medicos_pkey PRIMARY KEY (id_antecedentes);


--
-- Name: bitacora_operaciones bitacora_operaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bitacora_operaciones
    ADD CONSTRAINT bitacora_operaciones_pkey PRIMARY KEY (id_bitacora);


--
-- Name: cie10 cie10_codigo_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cie10
    ADD CONSTRAINT cie10_codigo_key UNIQUE (codigo);


--
-- Name: cie10 cie10_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cie10
    ADD CONSTRAINT cie10_pkey PRIMARY KEY (id_cie10);


--
-- Name: citas citas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.citas
    ADD CONSTRAINT citas_pkey PRIMARY KEY (id_cita);


--
-- Name: consultas consultas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consultas
    ADD CONSTRAINT consultas_pkey PRIMARY KEY (id_consulta);


--
-- Name: contactos_emergencia contactos_emergencia_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contactos_emergencia
    ADD CONSTRAINT contactos_emergencia_pkey PRIMARY KEY (id_contactos_emergencia);


--
-- Name: diagnosticos diagnosticos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.diagnosticos
    ADD CONSTRAINT diagnosticos_pkey PRIMARY KEY (id_diagnostico);


--
-- Name: domicilios domicilios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.domicilios
    ADD CONSTRAINT domicilios_pkey PRIMARY KEY (id_domicilio);


--
-- Name: enfermeria enfermeria_cedula_profesional_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enfermeria
    ADD CONSTRAINT enfermeria_cedula_profesional_key UNIQUE (cedula_profesional);


--
-- Name: enfermeria enfermeria_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enfermeria
    ADD CONSTRAINT enfermeria_pkey PRIMARY KEY (id_enfermeria);


--
-- Name: especialidades especialidades_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.especialidades
    ADD CONSTRAINT especialidades_nombre_key UNIQUE (nombre);


--
-- Name: especialidades especialidades_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.especialidades
    ADD CONSTRAINT especialidades_pkey PRIMARY KEY (id_especialidad);


--
-- Name: horario_medicos horario_medicos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horario_medicos
    ADD CONSTRAINT horario_medicos_pkey PRIMARY KEY (id_horario);


--
-- Name: medicamentos medicamentos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicamentos
    ADD CONSTRAINT medicamentos_pkey PRIMARY KEY (id_medicamento);


--
-- Name: medicos medicos_cedula_profesional_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicos
    ADD CONSTRAINT medicos_cedula_profesional_key UNIQUE (cedula_profesional);


--
-- Name: medicos medicos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicos
    ADD CONSTRAINT medicos_pkey PRIMARY KEY (id_medico);


--
-- Name: pacientes_alergias pacientes_alergias_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes_alergias
    ADD CONSTRAINT pacientes_alergias_pkey PRIMARY KEY (id_paciente_alergia);


--
-- Name: pacientes pacientes_curp_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes
    ADD CONSTRAINT pacientes_curp_key UNIQUE (curp);


--
-- Name: pacientes pacientes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes
    ADD CONSTRAINT pacientes_pkey PRIMARY KEY (id_paciente);


--
-- Name: permisos permisos_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permisos
    ADD CONSTRAINT permisos_nombre_key UNIQUE (nombre);


--
-- Name: permisos permisos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permisos
    ADD CONSTRAINT permisos_pkey PRIMARY KEY (id_permiso);


--
-- Name: plan_tratamiento plan_tratamiento_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_tratamiento
    ADD CONSTRAINT plan_tratamiento_pkey PRIMARY KEY (id_plan_tratamiento);


--
-- Name: prescripciones prescripciones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescripciones
    ADD CONSTRAINT prescripciones_pkey PRIMARY KEY (id_prescripcion);


--
-- Name: rol_permisos rol_permisos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_permisos
    ADD CONSTRAINT rol_permisos_pkey PRIMARY KEY (id_permiso, id_rol);


--
-- Name: roles roles_nombre_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_nombre_key UNIQUE (nombre);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id_rol);


--
-- Name: secretarios secretarios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.secretarios
    ADD CONSTRAINT secretarios_pkey PRIMARY KEY (id_secretario);


--
-- Name: signos_vitales signos_vitales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signos_vitales
    ADD CONSTRAINT signos_vitales_pkey PRIMARY KEY (id_signos_vitales);


--
-- Name: consultas uq_consulta_cita; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consultas
    ADD CONSTRAINT uq_consulta_cita UNIQUE (id_cita);


--
-- Name: domicilios uq_domicilio_paciente; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.domicilios
    ADD CONSTRAINT uq_domicilio_paciente UNIQUE (id_paciente);


--
-- Name: pacientes_alergias uq_paciente_alergia; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes_alergias
    ADD CONSTRAINT uq_paciente_alergia UNIQUE (id_paciente, id_alergia);


--
-- Name: plan_tratamiento uq_plan_consulta; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_tratamiento
    ADD CONSTRAINT uq_plan_consulta UNIQUE (id_consulta);


--
-- Name: signos_vitales uq_signos_consulta; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signos_vitales
    ADD CONSTRAINT uq_signos_consulta UNIQUE (id_consulta);


--
-- Name: usuario_roles usuario_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario_roles
    ADD CONSTRAINT usuario_roles_pkey PRIMARY KEY (id_usuario, id_rol);


--
-- Name: usuarios usuarios_correo_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_correo_key UNIQUE (correo);


--
-- Name: usuarios usuarios_nombre_usuario_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_nombre_usuario_key UNIQUE (nombre_usuario);


--
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id_usuario);


--
-- Name: antecedentes_medicos fk_antecedente_paciente; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.antecedentes_medicos
    ADD CONSTRAINT fk_antecedente_paciente FOREIGN KEY (id_paciente) REFERENCES public.pacientes(id_paciente);


--
-- Name: bitacora_operaciones fk_bitacora_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bitacora_operaciones
    ADD CONSTRAINT fk_bitacora_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuarios(id_usuario);


--
-- Name: citas fk_cita_medico; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.citas
    ADD CONSTRAINT fk_cita_medico FOREIGN KEY (id_medico) REFERENCES public.medicos(id_medico);


--
-- Name: citas fk_cita_paciente; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.citas
    ADD CONSTRAINT fk_cita_paciente FOREIGN KEY (id_paciente) REFERENCES public.pacientes(id_paciente);


--
-- Name: consultas fk_consulta_cita; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consultas
    ADD CONSTRAINT fk_consulta_cita FOREIGN KEY (id_cita) REFERENCES public.citas(id_cita);


--
-- Name: contactos_emergencia fk_contacto_paciente; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contactos_emergencia
    ADD CONSTRAINT fk_contacto_paciente FOREIGN KEY (id_paciente) REFERENCES public.pacientes(id_paciente);


--
-- Name: diagnosticos fk_diagnostico_cie10; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.diagnosticos
    ADD CONSTRAINT fk_diagnostico_cie10 FOREIGN KEY (id_cie10) REFERENCES public.cie10(id_cie10);


--
-- Name: diagnosticos fk_diagnostico_consulta; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.diagnosticos
    ADD CONSTRAINT fk_diagnostico_consulta FOREIGN KEY (id_consulta) REFERENCES public.consultas(id_consulta);


--
-- Name: domicilios fk_domicilio_paciente; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.domicilios
    ADD CONSTRAINT fk_domicilio_paciente FOREIGN KEY (id_paciente) REFERENCES public.pacientes(id_paciente);


--
-- Name: enfermeria fk_enfermeria_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enfermeria
    ADD CONSTRAINT fk_enfermeria_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuarios(id_usuario);


--
-- Name: horario_medicos fk_horario_medico; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.horario_medicos
    ADD CONSTRAINT fk_horario_medico FOREIGN KEY (id_medico) REFERENCES public.medicos(id_medico);


--
-- Name: medicos fk_medico_especialidad; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicos
    ADD CONSTRAINT fk_medico_especialidad FOREIGN KEY (id_especialidad) REFERENCES public.especialidades(id_especialidad);


--
-- Name: medicos fk_medico_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.medicos
    ADD CONSTRAINT fk_medico_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuarios(id_usuario);


--
-- Name: pacientes_alergias fk_paciente_alergia_alergia; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes_alergias
    ADD CONSTRAINT fk_paciente_alergia_alergia FOREIGN KEY (id_alergia) REFERENCES public.alergias(id_alergia);


--
-- Name: pacientes_alergias fk_paciente_alergia_paciente; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pacientes_alergias
    ADD CONSTRAINT fk_paciente_alergia_paciente FOREIGN KEY (id_paciente) REFERENCES public.pacientes(id_paciente);


--
-- Name: plan_tratamiento fk_plan_consulta; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_tratamiento
    ADD CONSTRAINT fk_plan_consulta FOREIGN KEY (id_consulta) REFERENCES public.consultas(id_consulta);


--
-- Name: prescripciones fk_prescripcion_consulta; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescripciones
    ADD CONSTRAINT fk_prescripcion_consulta FOREIGN KEY (id_consulta) REFERENCES public.consultas(id_consulta);


--
-- Name: prescripciones fk_prescripcion_medicamento; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prescripciones
    ADD CONSTRAINT fk_prescripcion_medicamento FOREIGN KEY (id_medicamento) REFERENCES public.medicamentos(id_medicamento);


--
-- Name: rol_permisos fk_rol_permisos_permiso; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_permisos
    ADD CONSTRAINT fk_rol_permisos_permiso FOREIGN KEY (id_permiso) REFERENCES public.permisos(id_permiso);


--
-- Name: rol_permisos fk_rol_permisos_rol; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol_permisos
    ADD CONSTRAINT fk_rol_permisos_rol FOREIGN KEY (id_rol) REFERENCES public.roles(id_rol);


--
-- Name: secretarios fk_secretario_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.secretarios
    ADD CONSTRAINT fk_secretario_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuarios(id_usuario);


--
-- Name: signos_vitales fk_signos_consulta; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signos_vitales
    ADD CONSTRAINT fk_signos_consulta FOREIGN KEY (id_consulta) REFERENCES public.consultas(id_consulta);


--
-- Name: signos_vitales fk_signos_enfermeria; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signos_vitales
    ADD CONSTRAINT fk_signos_enfermeria FOREIGN KEY (id_enfermeria) REFERENCES public.enfermeria(id_enfermeria);


--
-- Name: usuario_roles fk_usuario_roles_rol; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario_roles
    ADD CONSTRAINT fk_usuario_roles_rol FOREIGN KEY (id_rol) REFERENCES public.roles(id_rol);


--
-- Name: usuario_roles fk_usuario_roles_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario_roles
    ADD CONSTRAINT fk_usuario_roles_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuarios(id_usuario);


--
-- PostgreSQL database dump complete
--



"""Mensajes de validación seguros para Escriba Digital."""
from flask import request, jsonify, render_template
from werkzeug.exceptions import HTTPException
import psycopg

RESTRICCIONES = {
    'usuarios_nombre_usuario_key': 'El nombre de usuario ya existe. Elige otro.',
    'usuarios_correo_key': 'El correo ya está registrado. Utiliza otro correo.',
    'medicos_cedula_profesional_key': 'La cédula profesional ya está registrada, incluso si el médico está inactivo.',
    'enfermeria_cedula_profesional_key': 'La cédula de enfermería ya está registrada.',
    'pacientes_curp_key': 'La CURP ya está registrada. Busca al paciente antes de crear otro.',
    'uq_medico_usuario': 'Esta cuenta ya tiene un perfil médico.',
    'uq_secretario_usuario': 'Esta cuenta ya tiene un perfil de Secretaría.',
    'uq_enfermeria_usuario': 'Esta cuenta ya tiene un perfil de enfermería.',
    'alergias_nombre_key': 'Esta alergia ya existe en el catálogo.',
    'cie10_codigo_key': 'Este código CIE-10 ya existe.',
    'especialidades_nombre_key': 'Esta especialidad ya existe.',
    'roles_nombre_key': 'Este nombre de rol ya existe.',
    'permisos_nombre_key': 'Este permiso ya existe.',
    'usuario_roles_pkey': 'Esta asignación de usuario y rol ya existe. Consulta o reactiva el registro anterior.',
    'rol_permisos_pkey': 'Este permiso ya está asociado al rol. Consulta o reactiva la asignación.',
    'asignaciones_enfermeria_pkey': 'Esta asignación ya existe. Consulta el registro anterior.',
    'uq_asignacion_activa_consulta': 'La consulta ya tiene personal de enfermería asignado.',
    'uq_consulta_cita': 'Esta cita ya tiene una consulta registrada.',
    'uq_domicilio_paciente': 'El paciente ya tiene un domicilio registrado. Edita el existente.',
    'uq_paciente_alergia': 'Esta alergia ya está registrada para el paciente. Edita o reactiva el registro.',
    'uq_plan_consulta': 'Esta consulta ya tiene un plan de tratamiento. Edita el existente.',
    'uq_signos_consulta': 'Esta consulta ya tiene signos vitales. Edita el registro existente.',
    'chk_horas_cita': 'La hora final de la cita debe ser posterior a la hora inicial.',
    'chk_horas_consulta': 'La hora final de la consulta debe ser posterior a la hora inicial.',
    'chk_horario': 'La hora de salida debe ser posterior a la hora de entrada.',
    'chk_fecha_nacimiento': 'La fecha de nacimiento no puede ser futura.',
    'chk_estatura': 'Estatura (m): debe ser mayor que cero. Ejemplo: 1.75.',
    'chk_peso': 'El peso debe ser mayor que cero.',
    'chk_saturacion': 'La saturación de oxígeno debe estar entre 0 y 100%.',
    'chk_signos_positivos': 'La presión, frecuencia cardíaca, frecuencia respiratoria y temperatura deben ser positivas.',
    'chk_estatus_consulta': 'El estado de la consulta no es válido.',
    'chk_cita_estado': 'El estado de la cita no es válido.',
    'horario_medico_sin_solapamiento': 'El médico ya tiene un horario laboral que se empalma con este.',
}
REGLAS = {
    'Cita no editable': 'Solo se pueden editar o cancelar citas programadas.',
    'Fecha o participantes no válidos': 'La fecha de la cita no puede ser anterior a hoy y el paciente y médico deben estar activos. Revisa estos datos.',
    'Fuera del horario del médico': 'El horario elegido está fuera de la jornada laboral del médico. Selecciona otro horario.',
    'Conflicto de horario': 'El médico o el paciente ya tiene una cita que se empalma con este horario.',
    'Consulta cerrada': 'La consulta está cerrada. No se pueden modificar sus registros.',
    'Firma requerida': 'Debes aprobar y firmar la nota SOAP antes de completar la consulta.',
    'No se puede cancelar la consulta': 'La consulta no puede cancelarse en su estado actual.',
    'Asignación requiere consulta en proceso': 'Solo puedes asignar enfermería a una consulta en proceso.',
    'Consulta firmada': 'La consulta ya está firmada. No puede modificarse.',
    'Personal de enfermería no disponible': 'El personal de enfermería seleccionado no está disponible o activo.',
    'No se puede trasladar un registro clínico a otra consulta': 'No puedes cambiar la consulta asociada a este registro clínico.',
    'Registro clínico cerrado o firmado': 'El registro clínico está cerrado o firmado y no puede modificarse.',
}
GENERICOS = {400:'Revisa los campos obligatorios y el formato de los datos.',401:'Tu sesión no está activa. Inicia sesión nuevamente.',403:'No tienes autorización para realizar esta operación.',404:'El registro solicitado no existe o ya no está disponible.',405:'Esta operación no está permitida.',409:'El estado del registro cambió o la operación entra en conflicto con los datos existentes.',413:'La información enviada supera el tamaño permitido.',422:'Los datos enviados no son válidos.',429:'Demasiadas solicitudes. Intenta más tarde.',500:'Ocurrió un error inesperado. Comprueba el registro antes de repetir la operación.',503:'El servicio no está disponible o el resultado es incierto. Comprueba el registro antes de repetir la operación.'}

def mensaje_bd(error):
    estado = error.sqlstate or ''
    diag = error.diag
    nombre = getattr(diag, 'constraint_name', None)
    if nombre in RESTRICCIONES:
        return RESTRICCIONES[nombre], 409 if estado in ('23505','23P01') else 400
    if estado == '23502' and getattr(diag, 'column_name', None):
        return etiqueta(diag.column_name) + ': completa este campo obligatorio.', 400
    if estado == '23503' and nombre in CONSTRAINT_FIELDS:
        return 'Revisa ' + ', '.join(etiqueta(k) for k in CONSTRAINT_FIELDS[nombre]) + ': el registro relacionado no existe o tiene dependencias.', 409
    if estado == 'P0001':
        return REGLAS.get(diag.message_primary, 'La operación no cumple una regla de negocio. Revisa el estado y los datos del registro.'), 409
    mensajes = {'23505': 'Ya existe un registro con estos datos únicos. Revisa los identificadores, nombres o códigos.', '23503': 'El registro relacionado no existe o todavía tiene datos asociados. Revisa la selección.', '23502': 'Falta completar un campo obligatorio.', '23514': 'Uno de los valores no cumple las restricciones del registro.', '23P01': 'El horario o intervalo entra en conflicto con otro registro.', '22001': 'Un texto supera el máximo permitido. Revisa la longitud de los campos.', '22003': 'Un número supera el límite de almacenamiento. Revisa las unidades y decimales de los campos numéricos.', '22P02': 'Un campo tiene un formato incorrecto. Revisa los números y las selecciones.', '22007': 'La fecha u hora tiene un formato incorrecto.', '22008': 'La fecha u hora está fuera del rango permitido.', '40001': 'Otro usuario modificó información simultáneamente. Verifica los datos antes de repetir.', '40P01': 'Hubo un conflicto entre operaciones simultáneas. Verifica el resultado antes de repetir.'}
    if estado in mensajes:
        return mensajes[estado], 409 if estado in ('23505','23P01','40001','40P01') else 400
    return GENERICOS[503], 503

def es_formulario():
    return request.headers.get('X-Escriba-Form') == '1' and request.method == 'POST'

from validacion_campos import registrar_validacion, campos_error, etiqueta, CONSTRAINT_FIELDS

def registrar_errores(app):
    registrar_validacion(app)
    @app.errorhandler(psycopg.Error)
    def error_postgres(error):
        mensaje, status = mensaje_bd(error)
        app.logger.warning('Error PostgreSQL: %s (%s)', error.sqlstate, type(error).__name__)
        if es_formulario():
            return jsonify(ok=False, mensaje=mensaje, campos=campos_error(error)), status
        return render_template('error.html', mensaje=mensaje), status

    @app.errorhandler(HTTPException)
    def error_http(error):
        status = error.code or 500
        # Las descripciones personalizadas de abort() son mensajes del código,
        # no detalles SQL. Nunca mostrar detalles de errores internos.
        mensaje = GENERICOS.get(status, 'No se pudo completar la operación.')
        if status in (400,401,403,404,409,422):
            if error.description != type(error).description:
                mensaje = str(error.description)
            mensaje = REGLAS.get(mensaje, mensaje)
            if mensaje == 'Token CSRF inválido':
                mensaje = 'La sesión o el formulario caducó. Abre una sesión válida y recarga antes de volver a guardar.'
        if es_formulario():
            return jsonify(ok=False, mensaje=mensaje), status
        # Mantener encabezados de Werkzeug en respuestas no AJAX.
        respuesta = error.get_response()
        respuesta.set_data(render_template('error.html', mensaje=mensaje))
        return respuesta

    @app.after_request
    def respuesta_formulario(response):
        if not es_formulario():
            return response
        status = response.status_code
        if response.is_json:
            return response
        if status in (301,302,303,307,308):
            destino = response.headers.get('Location','/')
            if destino.split('?')[0] == '/login' and request.endpoint != 'logout':
                return jsonify(ok=False, mensaje='Tu sesión terminó. Inicia sesión nuevamente y recarga el formulario.'), 401
            return jsonify(ok=True, destino=destino)
        if request.endpoint == 'iniciar_sesion' and status == 200:
            return jsonify(ok=False, mensaje='Usuario o contraseña incorrectos, o cuenta sin acceso activo.'), 401
        if status >= 400:
            mensaje = GENERICOS.get(status, 'No se pudo completar la operación.')
            # Los retornos de texto breve existentes en main.py son mensajes
            # explícitos; no reenviar páginas HTML, trazas ni errores 5xx.
            if 400 <= status < 500:
                texto = response.get_data(as_text=True).strip()
                permitidos = ('Acceso no autorizado','El paciente no existe o está desactivado','El médico no existe o está desactivado','La cita no está programada','La cita ya tiene una consulta registrada','Estatus no permitido','La consulta ya no puede modificarse','No se puede cambiar la cita de la consulta','No se pudo registrar la consulta','No se pudo cancelar la consulta')
                if texto in permitidos: mensaje = texto
            return jsonify(ok=False, mensaje=mensaje), status
        # No asumir que una respuesta imprevista significa que se guardó.
        return jsonify(ok=False, mensaje='El servidor devolvió un resultado no esperado. Comprueba si se guardó antes de repetir.'), 503

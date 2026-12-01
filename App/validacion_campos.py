# Validaciones de campos conforme al esquema del proyecto.
from decimal import Decimal, InvalidOperation
from datetime import date, time
import re
from flask import request, session, jsonify, abort

SCHEMA = {'alergias': {'descripcion': ('character varying(255)', False),
              'id_alergia': ('bigint', True),
              'nombre': ('character varying(100)', True)},
 'antecedentes_medicos': {'descripcion': ('text', True),
                          'id_antecedentes': ('bigint', True),
                          'id_paciente': ('bigint', True),
                          'tipo': ('character varying(60)', True)},
 'bitacora_operaciones': {'accion': ('character varying(40)', True),
                          'detalle': ('text', False),
                          'id_bitacora': ('bigint', True),
                          'id_registro_afectado': ('bigint', False),
                          'id_usuario': ('bigint', True),
                          'tabla_afectada': ('character varying(80)', True)},
 'cie10': {'codigo': ('character varying(10)', True),
           'descripcion': ('character varying(255)', True),
           'id_cie10': ('bigint', True)},
 'citas': {'estatus': ('character varying(30)', True),
           'fecha_cita': ('date', True),
           'hora_fin': ('time without time zone', True),
           'hora_inicio': ('time without time zone', True),
           'id_cita': ('bigint', True),
           'id_medico': ('bigint', True),
           'id_paciente': ('bigint', True),
           'motivo': ('character varying(255)', False)},
 'consultas': {'estatus': ('character varying(30)', True),
               'fecha_consulta': ('date', True),
               'hora_fin': ('time without time zone', True),
               'hora_inicio': ('time without time zone', True),
               'id_cita': ('bigint', True),
               'id_consulta': ('bigint', True),
               'motivo_consulta': ('character varying(255)', True)},
 'contactos_emergencia': {'id_contactos_emergencia': ('bigint', True),
                          'id_paciente': ('bigint', True),
                          'nombre': ('character varying(120)', True),
                          'parentesco': ('character varying(60)', True),
                          'telefono': ('character varying(20)', True)},
 'diagnosticos': {'descripcion_clinica': ('text', False),
                  'id_cie10': ('bigint', True),
                  'id_consulta': ('bigint', True),
                  'id_diagnostico': ('bigint', True)},
 'domicilios': {'calle': ('character varying(255)', True),
                'codigo_postal': ('character varying(10)', True),
                'colonia': ('character varying(255)', True),
                'estado': ('character varying(255)', True),
                'id_domicilio': ('bigint', True),
                'id_paciente': ('bigint', True),
                'municipio': ('character varying(255)', True),
                'numero_ext': ('character varying(50)', True),
                'numero_int': ('character varying(50)', False)},
 'enfermeria': {'apellido_materno': ('character varying(80)', False),
                'apellido_paterno': ('character varying(80)', True),
                'cedula_profesional': ('character varying(30)', True),
                'id_enfermeria': ('bigint', True),
                'id_usuario': ('bigint', True),
                'nombres': ('character varying(100)', True),
                'telefono': ('character varying(20)', True)},
 'especialidades': {'id_especialidad': ('bigint', True), 'nombre': ('character varying(100)', True)},
 'horario_medicos': {'dia_semana': ('character varying(15)', True),
                     'hora_fin': ('time without time zone', True),
                     'hora_inicio': ('time without time zone', True),
                     'id_horario': ('bigint', True),
                     'id_medico': ('bigint', True)},
 'medicamentos': {'concentracion': ('character varying(60)', True),
                  'id_medicamento': ('bigint', True),
                  'nombre': ('character varying(120)', True),
                  'presentacion': ('character varying(80)', True)},
 'medicos': {'apellido_materno': ('character varying(80)', False),
             'apellido_paterno': ('character varying(80)', True),
             'cedula_profesional': ('character varying(30)', True),
             'id_especialidad': ('bigint', True),
             'id_medico': ('bigint', True),
             'id_usuario': ('bigint', True),
             'nombres': ('character varying(100)', True),
             'telefono': ('character varying(20)', True)},
 'pacientes': {'apellido_materno': ('character varying(80)', False),
               'apellido_paterno': ('character varying(80)', True),
               'correo': ('character varying(150)', False),
               'curp': ('character varying(18)', True),
               'fecha_nacimiento': ('date', True),
               'genero': ('character varying(30)', True),
               'id_paciente': ('bigint', True),
               'nombres': ('character varying(100)', True),
               'telefono': ('character varying(20)', True)},
 'pacientes_alergias': {'id_alergia': ('bigint', True),
                        'id_paciente': ('bigint', True),
                        'id_paciente_alergia': ('bigint', True),
                        'severidad': ('character varying(30)', True)},
 'permisos': {'descripcion': ('character varying(255)', False),
              'id_permiso': ('bigint', True),
              'nombre': ('character varying(80)', True)},
 'plan_tratamiento': {'descripcion': ('text', True),
                      'id_consulta': ('bigint', True),
                      'id_plan_tratamiento': ('bigint', True),
                      'indicaciones': ('text', False),
                      'seguimiento': ('text', False)},
 'prescripciones': {'dosis': ('character varying(80)', True),
                    'duracion': ('character varying(80)', True),
                    'frecuencia': ('character varying(80)', True),
                    'id_consulta': ('bigint', True),
                    'id_medicamento': ('bigint', True),
                    'id_prescripcion': ('bigint', True),
                    'indicaciones': ('text', False)},
 'rol_permisos': {'id_permiso': ('bigint', True), 'id_rol': ('bigint', True)},
 'roles': {'descripcion': ('character varying(255)', False),
           'id_rol': ('bigint', True),
           'nombre': ('character varying(60)', True)},
 'secretarios': {'apellido_materno': ('character varying(80)', False),
                 'apellido_paterno': ('character varying(80)', True),
                 'id_secretario': ('bigint', True),
                 'id_usuario': ('bigint', True),
                 'nombres': ('character varying(100)', True),
                 'telefono': ('character varying(20)', True)},
 'signos_vitales': {'estatura': ('numeric(4,2)', True),
                    'frecuencia_cardiaca': ('smallint', True),
                    'frecuencia_respiratoria': ('smallint', True),
                    'id_consulta': ('bigint', True),
                    'id_enfermeria': ('bigint', True),
                    'id_signos_vitales': ('bigint', True),
                    'peso': ('numeric(6,2)', True),
                    'presion_diastolica': ('smallint', True),
                    'presion_sistolica': ('smallint', True),
                    'saturacion_oxigeno': ('numeric(5,2)', True),
                    'temperatura': ('numeric(4,1)', True)},
 'usuario_roles': {'id_rol': ('bigint', True), 'id_usuario': ('bigint', True)},
 'usuarios': {'contrasena_hash': ('character varying(255)', True),
              'correo': ('character varying(150)', True),
              'id_usuario': ('bigint', True),
              'nombre_usuario': ('character varying(60)', True)}}
CONSTRAINT_FIELDS = {'alergias_nombre_key': ('nombre',),
 'alergias_pkey': ('id_alergia',),
 'antecedentes_medicos_pkey': ('id_antecedentes',),
 'bitacora_operaciones_pkey': ('id_bitacora',),
 'cie10_codigo_key': ('codigo',),
 'cie10_pkey': ('id_cie10',),
 'citas_pkey': ('id_cita',),
 'consultas_pkey': ('id_consulta',),
 'contactos_emergencia_pkey': ('id_contactos_emergencia',),
 'diagnosticos_pkey': ('id_diagnostico',),
 'domicilios_pkey': ('id_domicilio',),
 'enfermeria_cedula_profesional_key': ('cedula_profesional',),
 'enfermeria_pkey': ('id_enfermeria',),
 'especialidades_nombre_key': ('nombre',),
 'especialidades_pkey': ('id_especialidad',),
 'fk_antecedente_paciente': ('id_paciente',),
 'fk_bitacora_usuario': ('id_usuario',),
 'fk_cita_medico': ('id_medico',),
 'fk_cita_paciente': ('id_paciente',),
 'fk_consulta_cita': ('id_cita',),
 'fk_contacto_paciente': ('id_paciente',),
 'fk_diagnostico_cie10': ('id_cie10',),
 'fk_diagnostico_consulta': ('id_consulta',),
 'fk_domicilio_paciente': ('id_paciente',),
 'fk_enfermeria_usuario': ('id_usuario',),
 'fk_horario_medico': ('id_medico',),
 'fk_medico_especialidad': ('id_especialidad',),
 'fk_medico_usuario': ('id_usuario',),
 'fk_paciente_alergia_alergia': ('id_alergia',),
 'fk_paciente_alergia_paciente': ('id_paciente',),
 'fk_plan_consulta': ('id_consulta',),
 'fk_prescripcion_consulta': ('id_consulta',),
 'fk_prescripcion_medicamento': ('id_medicamento',),
 'fk_rol_permisos_permiso': ('id_permiso',),
 'fk_rol_permisos_rol': ('id_rol',),
 'fk_secretario_usuario': ('id_usuario',),
 'fk_signos_consulta': ('id_consulta',),
 'fk_signos_enfermeria': ('id_enfermeria',),
 'fk_usuario_roles_rol': ('id_rol',),
 'fk_usuario_roles_usuario': ('id_usuario',),
 'horario_medicos_pkey': ('id_horario',),
 'medicamentos_pkey': ('id_medicamento',),
 'medicos_cedula_profesional_key': ('cedula_profesional',),
 'medicos_pkey': ('id_medico',),
 'pacientes_alergias_pkey': ('id_paciente_alergia',),
 'pacientes_curp_key': ('curp',),
 'pacientes_pkey': ('id_paciente',),
 'permisos_nombre_key': ('nombre',),
 'permisos_pkey': ('id_permiso',),
 'plan_tratamiento_pkey': ('id_plan_tratamiento',),
 'prescripciones_pkey': ('id_prescripcion',),
 'rol_permisos_pkey': ('id_permiso', 'id_rol'),
 'roles_nombre_key': ('nombre',),
 'roles_pkey': ('id_rol',),
 'secretarios_pkey': ('id_secretario',),
 'signos_vitales_pkey': ('id_signos_vitales',),
 'uq_consulta_cita': ('id_cita',),
 'uq_domicilio_paciente': ('id_paciente',),
 'uq_paciente_alergia': ('id_paciente', 'id_alergia'),
 'uq_plan_consulta': ('id_consulta',),
 'uq_signos_consulta': ('id_consulta',),
 'usuario_roles_pkey': ('id_usuario', 'id_rol'),
 'usuarios_correo_key': ('correo',),
 'usuarios_nombre_usuario_key': ('nombre_usuario',),
 'usuarios_pkey': ('id_usuario',)}
CONSTRAINT_FIELDS.update({
    'chk_estatura':('estatura',), 'chk_peso':('peso',), 'chk_saturacion':('saturacion_oxigeno',),
    'chk_horas_cita':('hora_fin',), 'chk_horas_consulta':('hora_fin',), 'chk_horario':('hora_fin',),
    'chk_fecha_nacimiento':('fecha_nacimiento',), 'horario_medico_sin_solapamiento':('hora_inicio','hora_fin'),
    'chk_signos_positivos':('presion_sistolica','presion_diastolica','frecuencia_cardiaca','frecuencia_respiratoria','temperatura'),
    'chk_estatus_consulta':('estatus',), 'chk_cita_estado':('estatus',),
    'uq_medico_usuario':('id_usuario',), 'uq_secretario_usuario':('id_usuario',), 'uq_enfermeria_usuario':('id_usuario',),
    'asignaciones_enfermeria_pkey':('id_consulta','id_enfermeria'), 'uq_asignacion_activa_consulta':('id_consulta',)
})
LABELS = {'estatura':'Estatura (m)', 'peso':'Peso (kg)', 'temperatura':'Temperatura (°C)', 'saturacion_oxigeno':'Saturación de oxígeno (%)', 'presion_sistolica':'Presión sistólica (mmHg)', 'presion_diastolica':'Presión diastólica (mmHg)', 'frecuencia_cardiaca':'Frecuencia cardíaca (lpm)', 'frecuencia_respiratoria':'Frecuencia respiratoria (rpm)', 'cedula_profesional':'Cédula profesional', 'contrasena':'Contraseña', 'codigo':'Código', 'descripcion':'Descripción', 'id_cie10':'Diagnóstico CIE-10', 'id_medico':'Médico', 'id_paciente':'Paciente', 'id_usuario':'Usuario', 'id_rol':'Rol', 'id_permiso':'Permiso', 'id_especialidad':'Especialidad', 'id_consulta':'Consulta', 'id_cita':'Cita', 'id_enfermeria':'Personal de enfermería', 'id_alergia':'Alergia', 'id_medicamento':'Medicamento', 'S':'Subjetivo', 'O':'Objetivo', 'A':'Análisis', 'P':'Plan'}
def etiqueta(campo):
    return LABELS.get(campo, campo.replace('_',' ').capitalize())

ROUTES = {'registra':('pacientes','Secretaria'), 'actualizar':('pacientes','Secretaria'), 'registra_medico':('medicos','Administrador'), 'actualizar_medico':('medicos','Administrador'), 'registra_cita':('citas','Secretaria'), 'registra_consulta':('consultas','Medico'), 'actualizar_consulta':('consultas','Medico')}
POSITIVE = {'presion_sistolica','presion_diastolica','frecuencia_cardiaca','frecuencia_respiratoria','temperatura','peso','estatura'}

def validar_campo(k, v, tipo, requerido):
    label=etiqueta(k)
    v=v.strip()
    if not v:
        return f'{label}: completa este campo obligatorio.' if requerido else None
    if tipo.startswith('character varying'):
        n=int(re.search(r'\d+',tipo).group())
        if len(v)>n: return f'{label}: máximo {n} caracteres.'
    elif tipo in ('smallint','bigint','integer') or tipo.startswith('numeric'):
        try:
            if not re.fullmatch(r'[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)',v): raise InvalidOperation
            num=Decimal(v)
            if tipo in ('smallint','bigint','integer'):
                if num!=num.to_integral_value(): return f'{label}: escribe un número entero, sin decimales.'
                bits={'smallint':16,'integer':32,'bigint':64}[tipo]
                if not -(2**(bits-1))<=num<2**(bits-1): return f'{label}: el número supera el límite de almacenamiento.'
            else:
                p,s=map(int,re.findall(r'\d+',tipo))
                # Evita desbordamiento incluso cuando PostgreSQL redondea.
                if k=='estatura' and num>=100: return 'Estatura: ingresa metros, no centímetros. Por ejemplo, 1.75 en lugar de 175.'
                if abs(num)>=Decimal(10)**(p-s): return f'{label}: el valor supera el máximo de almacenamiento ({Decimal(10)**(p-s)-Decimal(10)**(-s)}).'
                if num.as_tuple().exponent < -s and num!=num.quantize(Decimal(10)**(-s)): return f'{label}: utiliza como máximo {s} decimales.'
            if k in POSITIVE and num<=0: return f'{label}: debe ser mayor que cero.'
            if k=='saturacion_oxigeno' and not 0<=num<=100: return 'Saturación de oxígeno: introduce un porcentaje entre 0 y 100.'
        except (InvalidOperation, ValueError): return f'{label}: escribe un número válido con punto decimal.'
    elif tipo=='date':
        try: date.fromisoformat(v)
        except ValueError: return f'{label}: selecciona una fecha válida.'
    elif tipo=='time without time zone':
        try: time.fromisoformat(v)
        except ValueError: return f'{label}: selecciona una hora válida.'
    return None

def registrar_validacion(app):
    @app.before_request
    def validar_campos_escriba():
        if request.method!='POST' or not session.get('id_usuario'): return
        if request.form.get('accion','guardar')!='guardar': return
        endpoint=request.endpoint
        tablas={}
        if endpoint in ROUTES:
            tabla,rol=ROUTES[endpoint]
            if session.get('rol')!=rol: return
            tablas.update(SCHEMA.get(tabla,{}))
            if endpoint=='registra_medico': tablas.update({k:SCHEMA['usuarios'][k] for k in ('nombre_usuario','correo')})
        elif endpoint=='editar_generico':
            from modulos import M, OPCIONALES
            tabla=(request.view_args or {}).get('tabla')
            if tabla not in M or session.get('rol')!=M[tabla][2]: return
            tablas.update(SCHEMA.get(tabla,{}))
            # Respeta los campos opcionales del CRUD actual.
            tablas={k:(tipo,req and k not in OPCIONALES) for k,(tipo,req) in tablas.items()}
        else: return
        def fallo(k,m):
            if request.headers.get('X-Escriba-Form')=='1': return jsonify(ok=False,mensaje=m,campos=[k]),400
            abort(400,m)
        for k,(tipo,req) in tablas.items():
            if k not in request.form: continue
            mensaje=validar_campo(k,request.form[k],tipo,req)
            if mensaje: return fallo(k,mensaje)
        a,b=request.form.get('hora_inicio'),request.form.get('hora_fin')
        if a and b:
            try:
                if time.fromisoformat(b)<=time.fromisoformat(a): return fallo('hora_fin','Hora de fin: debe ser posterior a la hora de inicio.')
            except ValueError: pass
        if tabla=='pacientes' and request.form.get('curp') and len(request.form['curp'].strip())!=18: return fallo('curp','CURP: debe contener exactamente 18 caracteres.')
        if endpoint in ('registra','actualizar','registra_medico','actualizar_medico') and request.form.get('telefono') and len(re.sub(r'[^0-9]','',request.form['telefono']))!=10: return fallo('telefono','Teléfono: escribe 10 dígitos.')

def campos_error(error):
    diag=error.diag
    nombre=getattr(diag,'constraint_name',None)
    campos=CONSTRAINT_FIELDS.get(nombre,())
    if error.sqlstate=='23502' and getattr(diag,'column_name',None): campos=(diag.column_name,)
    return [k for k in campos if k in request.form]

from flask import Flask, render_template, request, redirect, session, abort, g
import os, secrets, hmac
from werkzeug.security import generate_password_hash, check_password_hash
import psycopg

app = Flask(__name__)

app.secret_key = os.environ['SECRET_KEY']
app.config.update(SESSION_COOKIE_HTTPONLY=True, SESSION_COOKIE_SAMESITE='Lax', SESSION_COOKIE_SECURE=os.getenv('COOKIE_SECURE','1') == '1', MAX_CONTENT_LENGTH=2000000)

@app.context_processor
def csrf_context():
    return {'csrf_token': lambda: session.setdefault('_csrf', secrets.token_urlsafe(32))}

@app.before_request
def csrf_check():
    if request.method in ('POST','PUT','PATCH','DELETE'):
        token = session.get('_csrf')
        if not token or not hmac.compare_digest(token, request.form.get('csrf_token','')):
            abort(400, 'Token CSRF inválido')

def conectar():
    conexion = psycopg.connect(os.environ['DATABASE_URL'], connect_timeout=5, options='-c search_path=public')
    g.setdefault('_db_connections', []).append(conexion)
    if session.get('id_usuario'):
        conexion.execute("SELECT set_config('app.usuario', %s, false)", (str(session['id_usuario']),))
    return conexion

@app.teardown_appcontext
def cerrar_conexiones(error):
    for db in g.pop('_db_connections', []):
        if not db.closed:
            db.close()

@app.before_request
def validar_sesion():

    if 'id_usuario' in session:

        conexion = conectar()
        cursor = conexion.cursor()

        cursor.execute("""
            SELECT u.estatus AND EXISTS (SELECT 1 FROM usuario_roles ur JOIN roles r USING(id_rol) WHERE ur.id_usuario=u.id_usuario AND r.nombre=%s AND ur.activo AND r.activo)
            FROM usuarios u WHERE u.id_usuario = %s;
        """, (session['rol'],session['id_usuario']))

        usuario = cursor.fetchone()

        cursor.close()
        conexion.close()

        if usuario is None or not usuario[0]:
            session.clear()
            return redirect('/login')


@app.route('/')
def principal():

    if 'id_usuario' not in session:
        return redirect('/login')
    return render_template('index.html')


@app.route('/pacientes')
def pacientes():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] not in ('Medico', 'Secretaria', 'Enfermeria'):
        return 'Acceso no autorizado', 403

    conexion = conectar()

    with conexion.transaction():
        with conexion.cursor() as cursor:
            cursor.execute("""
                CALL sp_obtener_pacientes(%s, %s, %s);
            """, (
                session['id_usuario'],
                session['rol'],
                'cursor_pacientes'
            ))

            cursor.execute("FETCH ALL FROM cursor_pacientes")
            pacientes = cursor.fetchall()

    conexion.close()

    return render_template('pacientes.html', pacientes=pacientes)



@app.route('/insertar')
def insertar():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Secretaria':
        return 'Acceso no autorizado', 403
    return render_template('insertar.html')


@app.route('/registra', methods=['POST'])
def registra():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Secretaria':
        return 'Acceso no autorizado', 403

    nombres = request.form['nombres']
    apellido_paterno = request.form['apellido_paterno']
    apellido_materno = request.form['apellido_materno']
    fecha_nacimiento = request.form['fecha_nacimiento']
    genero = request.form['genero']
    telefono = request.form['telefono']
    correo = request.form['correo']
    curp = request.form['curp']

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        CALL sp_insertar_paciente(
            %s, %s, %s, %s, %s, %s, %s, %s
        );
    """, (
        nombres,
        apellido_paterno,
        apellido_materno,
        fecha_nacimiento,
        genero,
        telefono,
        correo,
        curp
    ))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/pacientes')

@app.route('/editar/<int:id_paciente>')
def editar(id_paciente):

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Secretaria':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT id_paciente,
               nombres,
               apellido_paterno,
               apellido_materno,
               fecha_nacimiento,
               genero,
               telefono,
               correo,
               curp
        FROM pacientes
        WHERE id_paciente = %s
          AND estatus = TRUE;
    """, (id_paciente,))

    paciente = cursor.fetchone()

    cursor.close()
    conexion.close()

    if paciente is None:
        return 'El paciente no existe o está desactivado', 400

    return render_template('actualizar.html', paciente=paciente)



@app.route('/actualizar', methods=['POST'])
def actualizar():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Secretaria':
        return 'Acceso no autorizado', 403

    id_paciente = request.form['id_paciente']
    nombres = request.form['nombres']
    apellido_paterno = request.form['apellido_paterno']
    apellido_materno = request.form['apellido_materno']
    fecha_nacimiento = request.form['fecha_nacimiento']
    genero = request.form['genero']
    telefono = request.form['telefono']
    correo = request.form['correo']
    curp = request.form['curp']

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT id_paciente
        FROM pacientes
        WHERE id_paciente = %s
          AND estatus = TRUE
        FOR UPDATE;
    """, (id_paciente,))

    if cursor.fetchone() is None:
        cursor.close()
        conexion.close()
        return 'El paciente no existe o está desactivado', 400

    cursor.execute("""
        CALL sp_actualizar_paciente(
            %s, %s, %s, %s, %s, %s, %s, %s, %s
        );
    """, (
        id_paciente,
        nombres,
        apellido_paterno,
        apellido_materno,
        fecha_nacimiento,
        genero,
        telefono,
        correo,
        curp
    ))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/pacientes')



@app.route('/borrar/<int:id_paciente>', methods=['POST'])
def borrar(id_paciente):

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Secretaria':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        CALL sp_borrar_paciente(%s);
    """, (id_paciente,))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/pacientes')


@app.route('/medicos')
def medicos():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Administrador':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("CALL sp_obtener_medicos('cursor_medicos')")
    cursor.execute("FETCH ALL FROM cursor_medicos")

    medicos = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template('medicos.html', medicos=medicos)


@app.route('/insertar_medico')
def insertar_medico():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Administrador':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT id_especialidad, nombre
        FROM especialidades
        ORDER BY nombre;
    """)

    especialidades = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template(
        'insertar_medico.html',
        especialidades=especialidades
    )

@app.route('/registra_medico', methods=['POST'])
def registra_medico():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Administrador':
        return 'Acceso no autorizado', 403

    nombre_usuario = request.form['nombre_usuario']
    correo = request.form['correo']
    contrasena = request.form['contrasena']

    nombres = request.form['nombres']
    apellido_paterno = request.form['apellido_paterno']
    apellido_materno = request.form['apellido_materno']
    cedula_profesional = request.form['cedula_profesional']
    telefono = request.form['telefono']
    id_especialidad = request.form['id_especialidad']

    contrasena_hash = generate_password_hash(contrasena)

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        CALL sp_insertar_medico(
            %s, %s, %s, %s, %s, %s, %s, %s, %s
        );
    """, (
        nombre_usuario,
        correo,
        contrasena_hash,
        nombres,
        apellido_paterno,
        apellido_materno,
        cedula_profesional,
        telefono,
        id_especialidad
    ))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/medicos')




@app.route('/editar_medico/<int:id_medico>')
def editar_medico(id_medico):

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Administrador':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT m.id_medico,
               m.nombres,
               m.apellido_paterno,
               m.apellido_materno,
               m.cedula_profesional,
               m.telefono,
               m.id_especialidad
        FROM medicos m
        INNER JOIN usuarios u
            ON m.id_usuario = u.id_usuario
        WHERE m.id_medico = %s
          AND u.estatus = TRUE;
    """, (id_medico,))

    medico = cursor.fetchone()

    if medico is None:
        cursor.close()
        conexion.close()
        return 'El médico no existe o está desactivado', 400

    cursor.execute("""
        SELECT id_especialidad, nombre
        FROM especialidades
        ORDER BY nombre;
    """)

    especialidades = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template(
        'actualizar_medico.html',
        medico=medico,
        especialidades=especialidades
    )



@app.route('/actualizar_medico', methods=['POST'])
def actualizar_medico():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Administrador':
        return 'Acceso no autorizado', 403

    id_medico = request.form['id_medico']
    nombres = request.form['nombres']
    apellido_paterno = request.form['apellido_paterno']
    apellido_materno = request.form['apellido_materno']
    cedula_profesional = request.form['cedula_profesional']
    telefono = request.form['telefono']
    id_especialidad = request.form['id_especialidad']

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT m.id_medico
        FROM medicos m
        INNER JOIN usuarios u
            ON m.id_usuario = u.id_usuario
        WHERE m.id_medico = %s
          AND u.estatus = TRUE
        FOR UPDATE OF m, u;
    """, (id_medico,))

    if cursor.fetchone() is None:
        cursor.close()
        conexion.close()
        return 'El médico no existe o está desactivado', 400

    cursor.execute("""
        CALL sp_actualizar_medico(
            %s, %s, %s, %s, %s, %s, %s
        );
    """, (
        id_medico,
        nombres,
        apellido_paterno,
        apellido_materno,
        cedula_profesional,
        telefono,
        id_especialidad
    ))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/medicos')



@app.route('/borrar_medico/<int:id_medico>', methods=['POST'])
def borrar_medico(id_medico):

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Administrador':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        CALL sp_borrar_medico(%s);
    """, (id_medico,))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/medicos')



@app.route('/consultas')
def consultas():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Medico':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        CALL sp_obtener_consultas(%s, %s);
    """, (session['id_usuario'], 'cursor_consultas'))

    cursor.execute("FETCH ALL FROM cursor_consultas")

    consultas = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template('consultas.html', consultas=consultas)



@app.route('/citas')
def citas():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] not in ('Medico', 'Secretaria'):
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT ci.id_cita,
               ci.fecha_cita,
               ci.hora_inicio,
               ci.hora_fin,
               ci.motivo,
               ci.estatus,
               p.nombres,
               p.apellido_paterno,
               m.nombres,
               m.apellido_paterno
        FROM citas ci
        INNER JOIN pacientes p
            ON ci.id_paciente = p.id_paciente
        INNER JOIN medicos m
            ON ci.id_medico = m.id_medico
        WHERE (%s = 'Secretaria' OR m.id_usuario = %s)
        ORDER BY ci.id_cita;
    """, (session['rol'], session['id_usuario']))

    citas = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template('citas.html', citas=citas)



@app.route('/insertar_cita')
def insertar_cita():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Secretaria':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT id_paciente,
               nombres,
               apellido_paterno
        FROM pacientes
        WHERE estatus = TRUE
        ORDER BY nombres;
    """)

    pacientes = cursor.fetchall()

    cursor.execute("""
        SELECT m.id_medico,
               m.nombres,
               m.apellido_paterno
        FROM medicos m
        INNER JOIN usuarios u
            ON m.id_usuario = u.id_usuario
        WHERE u.estatus = TRUE
        ORDER BY m.nombres;
    """)

    medicos = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template(
        'insertar_cita.html',
        pacientes=pacientes,
        medicos=medicos
    )

@app.route('/registra_cita', methods=['POST'])
def registra_cita():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Secretaria':
        return 'Acceso no autorizado', 403

    id_paciente = request.form['id_paciente']
    id_medico = request.form['id_medico']
    fecha_cita = request.form['fecha_cita']
    hora_inicio = request.form['hora_inicio']
    hora_fin = request.form['hora_fin']
    motivo = request.form['motivo']

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT id_paciente
        FROM pacientes
        WHERE id_paciente = %s
          AND estatus = TRUE;
    """, (id_paciente,))

    if cursor.fetchone() is None:
        cursor.close()
        conexion.close()
        return 'El paciente no existe o está desactivado', 400

    cursor.execute("""
        SELECT m.id_medico
        FROM medicos m
        INNER JOIN usuarios u
            ON m.id_usuario = u.id_usuario
        WHERE m.id_medico = %s
          AND u.estatus = TRUE;
    """, (id_medico,))

    if cursor.fetchone() is None:
        cursor.close()
        conexion.close()
        return 'El médico no existe o está desactivado', 400

    cursor.execute("""
        INSERT INTO citas (
            id_paciente,
            id_medico,
            fecha_cita,
            hora_inicio,
            hora_fin,
            motivo,
            estatus
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s);
    """, (
        id_paciente,
        id_medico,
        fecha_cita,
        hora_inicio,
        hora_fin,
        motivo,
        'PROGRAMADA'
    ))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/citas')


@app.route('/insertar_consulta')
def insertar_consulta():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Medico':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT ci.id_cita,
               ci.fecha_cita,
               p.nombres,
               p.apellido_paterno,
               m.nombres,
               m.apellido_paterno
        FROM citas ci
        INNER JOIN pacientes p
            ON ci.id_paciente = p.id_paciente
        INNER JOIN medicos m
            ON ci.id_medico = m.id_medico
        WHERE m.id_usuario = %s
          AND ci.estatus = 'PROGRAMADA'
          AND NOT EXISTS (
              SELECT 1
              FROM consultas c
              WHERE c.id_cita = ci.id_cita
          )
        ORDER BY ci.id_cita;
    """, (session['id_usuario'],))

    citas = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template(
        'insertar_consulta.html',
        citas=citas
    )


@app.route('/registra_consulta', methods=['POST'])
def registra_consulta():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Medico':
        return 'Acceso no autorizado', 403

    id_cita = request.form['id_cita']
    fecha_consulta = request.form['fecha_consulta']
    hora_inicio = request.form['hora_inicio']
    hora_fin = request.form['hora_fin']
    motivo_consulta = request.form['motivo_consulta']
    estatus = request.form['estatus']

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT ci.id_cita, ci.estatus
        FROM citas ci
        INNER JOIN medicos m
            ON ci.id_medico = m.id_medico
        WHERE ci.id_cita = %s
          AND m.id_usuario = %s
        FOR UPDATE OF ci;
    """, (id_cita, session['id_usuario']))

    cita = cursor.fetchone()

    if cita is None:
        cursor.close()
        conexion.close()
        return 'Acceso no autorizado', 403

    if cita[1] != 'PROGRAMADA':
        cursor.close()
        conexion.close()
        return 'La cita no está programada', 400

    cursor.execute("""
        SELECT id_consulta
        FROM consultas
        WHERE id_cita = %s;
    """, (id_cita,))

    if cursor.fetchone() is not None:
        cursor.close()
        conexion.close()
        return 'La cita ya tiene una consulta registrada', 400

    if estatus not in ('EN_PROCESO',):
        cursor.close()
        conexion.close()
        return 'Estatus no permitido', 400

    try:
        cursor.execute("""
            CALL sp_insertar_consulta(
                %s, %s, %s, %s, %s, %s
            );
        """, (
            id_cita,
            fecha_consulta,
            hora_inicio,
            hora_fin,
            motivo_consulta,
            estatus
        ))

        conexion.commit()

    except psycopg.Error:
        conexion.rollback()
        cursor.close()
        conexion.close()
        raise

    cursor.close()
    conexion.close()

    return redirect('/consultas')


@app.route('/editar_consulta/<int:id_consulta>')
def editar_consulta(id_consulta):

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Medico':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT c.id_consulta,
               c.id_cita,
               c.fecha_consulta,
               c.hora_inicio,
               c.hora_fin,
               c.motivo_consulta,
               c.estatus
        FROM consultas c
        INNER JOIN citas ci
            ON c.id_cita = ci.id_cita
        INNER JOIN medicos m
            ON ci.id_medico = m.id_medico
        WHERE c.id_consulta = %s
          AND m.id_usuario = %s;
    """, (id_consulta, session['id_usuario']))

    consulta = cursor.fetchone()

    if consulta is None:
        cursor.close()
        conexion.close()
        return 'Acceso no autorizado', 403

    cursor.execute("""
        SELECT ci.id_cita,
               ci.fecha_cita,
               p.nombres,
               p.apellido_paterno,
               m.nombres,
               m.apellido_paterno
        FROM citas ci
        INNER JOIN pacientes p
            ON ci.id_paciente = p.id_paciente
        INNER JOIN medicos m
            ON ci.id_medico = m.id_medico
        WHERE m.id_usuario = %s
        ORDER BY ci.id_cita;
    """, (session['id_usuario'],))

    citas = cursor.fetchall()

    cursor.close()
    conexion.close()

    return render_template(
        'actualizar_consulta.html',
        consulta=consulta,
        citas=citas
    )

@app.route('/actualizar_consulta', methods=['POST'])
def actualizar_consulta():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Medico':
        return 'Acceso no autorizado', 403

    id_consulta = request.form['id_consulta']
    id_cita = request.form['id_cita']
    fecha_consulta = request.form['fecha_consulta']
    hora_inicio = request.form['hora_inicio']
    hora_fin = request.form['hora_fin']
    motivo_consulta = request.form['motivo_consulta']
    estatus = request.form['estatus']

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT c.estatus, c.id_cita
        FROM consultas c
        INNER JOIN citas ci
            ON c.id_cita = ci.id_cita
        INNER JOIN medicos m
            ON ci.id_medico = m.id_medico
        WHERE c.id_consulta = %s
          AND m.id_usuario = %s
        FOR UPDATE OF c;
    """, (id_consulta, session['id_usuario']))

    consulta = cursor.fetchone()

    if consulta is None:
        cursor.close()
        conexion.close()
        return 'Acceso no autorizado', 403

    from modulos import comprobar_nota_editable
    comprobar_nota_editable(int(id_consulta))
    if consulta[0] != 'EN_PROCESO':
        cursor.close()
        conexion.close()
        return 'La consulta ya no puede modificarse', 400

    if str(consulta[1]) != id_cita:
        cursor.close()
        conexion.close()
        return 'No se puede cambiar la cita de la consulta', 400

    if estatus not in ('EN_PROCESO',):
        cursor.close()
        conexion.close()
        return 'Estatus no permitido', 400

    cursor.execute("""
        UPDATE consultas
        SET fecha_consulta = %s,
            hora_inicio = %s,
            hora_fin = %s,
            motivo_consulta = %s,
            estatus = %s
        WHERE id_consulta = %s;
    """, (
        fecha_consulta,
        hora_inicio,
        hora_fin,
        motivo_consulta,
        estatus,
        id_consulta
    ))

    conexion.commit()

    cursor.close()
    conexion.close()

    return redirect('/consultas')


@app.route('/borrar_consulta/<int:id_consulta>', methods=['POST'])
def borrar_consulta(id_consulta):

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Medico':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT c.id_consulta
        FROM consultas c
        INNER JOIN citas ci
            ON c.id_cita = ci.id_cita
        INNER JOIN medicos m
            ON ci.id_medico = m.id_medico
        WHERE c.id_consulta = %s
          AND m.id_usuario = %s
        FOR UPDATE OF c;
    """, (id_consulta, session['id_usuario']))

    if cursor.fetchone() is None:
        cursor.close()
        conexion.close()
        return 'Acceso no autorizado', 403

    from modulos import comprobar_nota_editable
    comprobar_nota_editable(id_consulta)
    try:
        cursor.execute("""
            CALL sp_cancelar_consulta(%s);
        """, (id_consulta,))

        conexion.commit()

    except psycopg.Error:
        conexion.rollback()
        cursor.close()
        conexion.close()
        raise

    cursor.close()
    conexion.close()

    return redirect('/consultas')



@app.route('/reportes')
def reportes():

    if 'id_usuario' not in session:
        return redirect('/login')

    if session['rol'] != 'Medico':
        return 'Acceso no autorizado', 403

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT *
        FROM vw_pacientes_ultima_consulta
        WHERE id_usuario = %s;
    """, (session['id_usuario'],))

    pacientes_ultima = cursor.fetchall()

    cursor.execute("""
        SELECT *
        FROM vw_historial_medicos
        WHERE id_usuario = %s;
    """, (session['id_usuario'],))

    historial_medicos = cursor.fetchall()

    cursor.execute("""
        SELECT *
        FROM vw_consultas_por_especialidad;
    """)

    consultas_especialidad = cursor.fetchall()

    cursor.execute("""
        SELECT *
        FROM vw_indicadores_atencion
        WHERE id_usuario = %s;
    """, (session['id_usuario'],))

    indicadores = cursor.fetchone()

    cursor.close()
    conexion.close()

    return render_template(
        'reportes.html',
        pacientes_ultima=pacientes_ultima,
        historial_medicos=historial_medicos,
        consultas_especialidad=consultas_especialidad,
        indicadores=indicadores or (0,0,0)
    )



@app.route('/login')
def login():
    return render_template('login.html')

@app.route('/iniciar_sesion', methods=['POST'])
def iniciar_sesion():

    nombre_usuario = request.form['nombre_usuario']
    contrasena = request.form['contrasena']

    conexion = conectar()
    cursor = conexion.cursor()

    cursor.execute("""
        SELECT u.id_usuario,
               u.nombre_usuario,
               u.contrasena_hash,
               r.nombre
        FROM usuarios u
        INNER JOIN usuario_roles ur
            ON u.id_usuario = ur.id_usuario
        INNER JOIN roles r
            ON ur.id_rol = r.id_rol
        WHERE u.nombre_usuario = %s
          AND u.estatus = true AND ur.activo AND r.activo ORDER BY r.id_rol;
    """, (nombre_usuario,))

    usuario = cursor.fetchone()

    cursor.close()
    conexion.close()

    if usuario is not None:

        if check_password_hash(usuario[2], contrasena):
            session.clear()

            session['id_usuario'] = usuario[0]
            session['nombre_usuario'] = usuario[1]
            session['rol'] = usuario[3]
            with conectar() as db, db.cursor() as cur:
                cur.execute("INSERT INTO bitacora_operaciones(id_usuario,accion,tabla_afectada) VALUES(%s,'LOGIN','usuarios')", (usuario[0],))

            return redirect('/')

    return render_template(
        'login.html',
        error='Usuario o contraseña incorrectos'
    )

@app.route('/logout', methods=['POST'])
def logout():
    if session.get('id_usuario'):
        with conectar() as db, db.cursor() as cur:
            cur.execute("INSERT INTO bitacora_operaciones(id_usuario,accion,tabla_afectada) VALUES(%s,'LOGOUT','usuarios')", (session['id_usuario'],))
    session.clear()
    return redirect('/login')


@app.errorhandler(psycopg.Error)
def database_error(error):
    app.logger.warning('Error PostgreSQL: %s (%s)', error.sqlstate, type(error).__name__)
    return render_template('error.html', mensaje='No se pudo realizar la operación. Verifica los datos y las reglas de negocio.'), 400 if error.sqlstate and error.sqlstate[:2] in ('22','23','P0') else 503

from modulos import registrar_modulos
registrar_modulos(app, conectar)

from reportes_final import registrar_reportes
registrar_reportes(app, conectar)

# Mensajes de error del formulario: registrar después de los módulos.
from errores_web import registrar_errores
registrar_errores(app)

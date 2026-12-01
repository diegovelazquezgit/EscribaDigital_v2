"""Módulos nuevos, separados del backend previo. SQL dinámico solo de lista fija."""
import os, json
from flask import request, session, render_template, redirect, abort, current_app
from psycopg import sql
from werkzeug.security import generate_password_hash, check_password_hash
from pymongo import MongoClient
from pymongo.errors import PyMongoError, DuplicateKeyError
from soap import generar, cambios, porcentaje, huella, firma_simulada, ahora, SECCIONES

# (clave primaria, campos editables, permisos, vínculo clínico, baja lógica)
M={
 'roles':('id_rol','nombre descripcion','Administrador',None,'activo'),
 'permisos':('id_permiso','nombre descripcion','Administrador',None,'activo'),
 'usuario_roles':('id_usuario id_rol','','Administrador',None,'activo'),
 'rol_permisos':('id_permiso id_rol','','Administrador',None,'activo'),
 'usuarios':('id_usuario','nombre_usuario correo contrasena','Administrador',None,'estatus'),
 'especialidades':('id_especialidad','nombre','Administrador',None,'activo'),
 'secretarios':('id_secretario','id_usuario nombres apellido_paterno apellido_materno telefono','Administrador',None,'activo'),
 'enfermeria':('id_enfermeria','id_usuario nombres apellido_paterno apellido_materno telefono cedula_profesional','Administrador',None,'activo'),
 'horario_medicos':('id_horario','id_medico dia_semana hora_inicio hora_fin','Administrador',None,'activo'),
 'cie10':('id_cie10','codigo descripcion','Administrador',None,'activo'),
 'alergias':('id_alergia','nombre descripcion','Administrador',None,'activo'),
 'medicamentos':('id_medicamento','nombre presentacion concentracion','Administrador',None,'activo'),
 'domicilios':('id_domicilio','id_paciente calle numero_ext numero_int colonia municipio estado codigo_postal','Secretaria','paciente','activo'),
 'contactos_emergencia':('id_contactos_emergencia','id_paciente nombre parentesco telefono','Secretaria','paciente','activo'),
 'antecedentes_medicos':('id_antecedentes','id_paciente tipo descripcion','Medico','paciente','activo'),
 'pacientes_alergias':('id_paciente_alergia','id_paciente id_alergia severidad','Medico','paciente','activo'),
 'signos_vitales':('id_signos_vitales','id_consulta presion_sistolica presion_diastolica frecuencia_cardiaca frecuencia_respiratoria temperatura saturacion_oxigeno peso estatura','Enfermeria','consulta','activo'),
 'diagnosticos':('id_diagnostico','id_consulta id_cie10 descripcion_clinica','Medico','consulta','activo'),
 'prescripciones':('id_prescripcion','id_consulta id_medicamento dosis frecuencia duracion indicaciones','Medico','consulta','activo'),
 'plan_tratamiento':('id_plan_tratamiento','id_consulta descripcion indicaciones seguimiento','Medico','consulta','activo'),
 'citas':('id_cita','id_paciente id_medico fecha_cita hora_inicio hora_fin motivo','Secretaria',None,'estatus'),
 'asignaciones_enfermeria':('id_consulta id_enfermeria','','Administrador',None,'activo'),
}
_mongo=None
def obtener_coleccion():
    global _mongo
    if _mongo is None: _mongo=MongoClient(os.environ['MONGO_URI'],serverSelectionTimeoutMS=5000)
    return _mongo[os.getenv('MONGO_DB','escriba')]['notas']

def comprobar_nota_editable(cid):
    if obtener_coleccion().find_one({'_id':cid,'estado':{'$in':['APROBADO','FIRMADO']}},{'_id':1}): abort(409,'Nota aprobada o firmada: consulta bloqueada')

OPCIONALES=set('descripcion indicaciones seguimiento descripcion_clinica apellido_materno numero_int motivo'.split())

def registrar_modulos(app, conectar):
    coleccion=obtener_coleccion
    def rol(*permitidos):
        if not session.get('id_usuario'): abort(401)
        if session.get('rol') not in permitidos: abort(403)
        return session['id_usuario']
    def acceso_consulta(cur, cid, escritura=False):
        actor=rol('Medico','Enfermeria')
        cur.execute('''SELECT c.id_consulta,ci.id_paciente,c.estatus,c.motivo_consulta FROM consultas c JOIN citas ci USING(id_cita) JOIN medicos m USING(id_medico)
        WHERE c.id_consulta=%s AND ((%s='Medico' AND m.id_usuario=%s) OR (%s='Enfermeria' AND EXISTS(SELECT 1 FROM asignaciones_enfermeria a JOIN enfermeria e USING(id_enfermeria) WHERE a.id_consulta=c.id_consulta AND a.activo AND e.activo AND e.id_usuario=%s)))'''+(' FOR UPDATE OF c' if escritura else ''),(cid,session['rol'],actor,session['rol'],actor))
        row=cur.fetchone()
        if not row: abort(403)
        if escritura and row[2]!='EN_PROCESO': abort(409,'Consulta cerrada')
        if escritura: comprobar_nota_editable(cid)
        return row
    def acceso_paciente(cur,pid):
        if session['rol']=='Secretaria': return
        actor=rol('Medico')
        cur.execute('SELECT 1 FROM citas ci JOIN medicos m USING(id_medico) WHERE ci.id_paciente=%s AND m.id_usuario=%s LIMIT 1',(pid,actor))
        if not cur.fetchone(): abort(403)
    def audit(cur,accion,tabla,ident=None):
        cur.execute('INSERT INTO bitacora_operaciones(id_usuario,accion,tabla_afectada,id_registro_afectado) VALUES(%s,%s,%s,%s)',(session['id_usuario'],accion,tabla,ident))
    def meta(tabla):
        if tabla not in M: abort(404)
        pk,fields,r,scope,active=M[tabla]; rol(r)
        return pk.split(),fields.split(),scope,active
    def claves(pk,ident):
        try: vals=[int(x) for x in ident.split('-')]
        except ValueError: abort(404)
        if len(vals)!=len(pk): abort(404)
        return vals
    def filtro(pk): return sql.SQL(' AND ').join(sql.SQL('{}=%s').format(sql.Identifier(k)) for k in pk)
    def scope_check(cur,scope,data,write=False):
        if scope=='paciente': acceso_paciente(cur,int(data['id_paciente']))
        if scope=='consulta': acceso_consulta(cur,int(data['id_consulta']),write)
    def catalogos(cur,fields,tabla=None):
        result={}
        sources={'id_paciente':('pacientes','id_paciente','nombres || \' \' || apellido_paterno','estatus'), 'id_medico':('medicos','id_medico','nombres || \' \' || apellido_paterno','TRUE'), 'id_usuario':('usuarios','id_usuario','nombre_usuario','estatus'), 'id_rol':('roles','id_rol','nombre','activo'),'id_permiso':('permisos','id_permiso','nombre','activo'),'id_especialidad':('especialidades','id_especialidad','nombre','activo'),'id_cie10':('cie10','id_cie10','codigo || \' - \' || descripcion','activo'),'id_medicamento':('medicamentos','id_medicamento','nombre || \' - \' || concentracion','activo'),'id_alergia':('alergias','id_alergia','nombre','activo'),'id_consulta':('consultas','id_consulta','motivo_consulta',"estatus='EN_PROCESO'"),'id_enfermeria':('enfermeria','id_enfermeria','nombres','activo')}
        for f in fields:
            if f in sources and not (f=='id_consulta' and session['rol']!='Administrador'):
                t,k,label,w=sources[f]
                # médicos no reciben listados globales de pacientes
                if f=='id_paciente' and session['rol']=='Medico':
                    cur.execute('SELECT DISTINCT p.id_paciente,p.nombres FROM pacientes p JOIN citas ci USING(id_paciente) JOIN medicos m USING(id_medico) WHERE p.estatus AND m.id_usuario=%s',(session['id_usuario'],))
                elif f=='id_medico':
                    cur.execute('SELECT m.id_medico, m.nombres || chr(32) || m.apellido_paterno FROM medicos m JOIN usuarios u USING(id_usuario) WHERE u.estatus ORDER BY 2')
                elif f=='id_usuario' and tabla=='usuario_roles':
                    cur.execute('SELECT id_usuario,nombre_usuario FROM usuarios WHERE estatus=TRUE ORDER BY nombre_usuario')
                elif f=='id_usuario' and tabla in ('secretarios','enfermeria'):
                    esperado={'secretarios':'Secretaria','enfermeria':'Enfermeria'}[tabla]
                    cur.execute('SELECT DISTINCT u.id_usuario,u.nombre_usuario FROM usuarios u JOIN usuario_roles ur USING(id_usuario) JOIN roles r USING(id_rol) WHERE u.estatus AND ur.activo AND r.activo AND r.nombre=%s ORDER BY 2',(esperado,))
                else: cur.execute(f'SELECT {k},{label} FROM {t} WHERE {w} ORDER BY 2')
                result[f]=cur.fetchall()
        return result
    @app.get('/modulos')
    def modulos():
        rol('Administrador','Medico','Secretaria','Enfermeria')
        if session['rol']=='Enfermeria':
            return redirect('/enfermeria/consultas')
        if session['rol']=='Secretaria':
            return redirect('/')
        return render_template('modulos.html',tablas=[t for t,v in M.items() if v[2]==session['rol']],r=session['rol'])
    @app.get('/gestion/<tabla>')
    def lista(tabla):
        pk,fields,scope,active=meta(tabla)
        if tabla=='citas' and session['rol']=='Secretaria':
            return redirect('/citas')
        if scope: return redirect('/modulos') # abrir desde expediente
        with conectar() as db, db.cursor() as cur:
            cols=pk+[f for f in fields if f!='contrasena']+[active]
            cur.execute(sql.SQL('SELECT {} FROM {} ORDER BY {} LIMIT 500').format(sql.SQL(',').join(map(sql.Identifier,cols)),sql.Identifier(tabla),sql.Identifier(pk[0])))
            rows=cur.fetchall()
            etiquetas={}
            relaciones={}

            if session['rol']=='Administrador':

                if tabla=='usuario_roles':
                    cur.execute(
                        'SELECT id_usuario,nombre_usuario FROM usuarios'
                    )
                    etiquetas['id_usuario']=dict(cur.fetchall())

                    cur.execute(
                        'SELECT id_rol,nombre FROM roles'
                    )
                    etiquetas['id_rol']=dict(cur.fetchall())

                elif tabla=='rol_permisos':
                    cur.execute(
                        'SELECT id_permiso,nombre FROM permisos'
                    )
                    etiquetas['id_permiso']=dict(cur.fetchall())

                    cur.execute(
                        'SELECT id_rol,nombre FROM roles'
                    )
                    etiquetas['id_rol']=dict(cur.fetchall())

                elif tabla=='usuarios':
                    cur.execute('''
                        SELECT ur.id_usuario,r.nombre
                        FROM usuario_roles ur
                        JOIN roles r USING(id_rol)
                        WHERE ur.activo AND r.activo
                        ORDER BY r.nombre
                    ''')

                    for ident,nombre in cur.fetchall():
                        relaciones.setdefault(ident,[]).append(nombre)

                elif tabla=='roles':
                    cur.execute('''
                        SELECT rp.id_rol,p.nombre
                        FROM rol_permisos rp
                        JOIN permisos p USING(id_permiso)
                        WHERE rp.activo AND p.activo
                        ORDER BY p.nombre
                    ''')

                    for ident,nombre in cur.fetchall():
                        relaciones.setdefault(ident,[]).append(nombre)

            audit(cur,'LECTURA',tabla)

        return render_template(
            'gestion.html',
            tabla=tabla,
            cols=cols,
            rows=rows,
            nkeys=len(pk),
            etiquetas=etiquetas,
            relaciones=relaciones
        )
    @app.route('/gestion/<tabla>/<ident>',methods=['GET','POST'])
    def editar_generico(tabla,ident):
        pk,fields,scope,active=meta(tabla)
        nuevo=ident=='nuevo'; compuesto=len(pk)>1
        formfields=(pk if compuesto and nuevo else [])+fields
        with conectar() as db, db.cursor() as cur:
            old={}; vals=[]
            if not nuevo:
                vals=claves(pk,ident)
                cur.execute(sql.SQL('SELECT * FROM {} WHERE {}'+(' FOR UPDATE' if request.method=='POST' else '')).format(sql.Identifier(tabla),filtro(pk)),vals)
                row=cur.fetchone()
                if not row: abort(404)
                old=dict(zip([c.name for c in cur.description],row)); scope_check(cur,scope,old,request.method=='POST')
            if nuevo and scope:
                k='id_'+scope
                old[k]=request.args.get(k) or request.form.get(k)
                if not old[k]: abort(400,'Selecciona expediente primero')
                scope_check(cur,scope,old,request.method=='POST')
            if request.method=='POST':
                accion=request.form.get('accion','guardar')
                if tabla=='usuarios' and not nuevo and vals[0]==session['id_usuario'] and accion!='guardar': abort(409,'No se puede desactivar la propia cuenta')
                if tabla=='roles' and not nuevo and (accion!='guardar' or request.form.get('nombre')!=old['nombre']): abort(409,'Los nombres de roles base son inmutables')
                if tabla=='citas' and not nuevo and old['estatus']!='PROGRAMADA': abort(409,'Cita no editable')
                if accion in ('baja','reactivar'):
                    if nuevo: abort(400)
                    if tabla=='citas' and accion=='reactivar': abort(409)
                    if tabla=='citas': cur.execute('UPDATE citas SET estatus=\'CANCELADA\' WHERE id_cita=%s AND estatus=\'PROGRAMADA\'',vals)
                    else: cur.execute(sql.SQL('UPDATE {} SET {}=%s WHERE {}').format(sql.Identifier(tabla),sql.Identifier(active),filtro(pk)),[accion=='reactivar']+vals)
                    if tabla in ('secretarios', 'enfermeria') and accion=='baja':
                        if old['id_usuario'] == session['id_usuario']:
                            abort(409, 'No se puede desactivar la propia cuenta')
                        cur.execute(
                            'UPDATE usuarios SET estatus=FALSE WHERE id_usuario=%s',
                            (old['id_usuario'],)
                        )
                elif accion=='guardar':
                    data={f:request.form.get(f,'').strip() for f in formfields}
                    if scope: data['id_'+scope]=old['id_'+scope]
                    if tabla in ('secretarios','enfermeria'):
                        esperado={'secretarios':'Secretaria','enfermeria':'Enfermeria'}[tabla]
                        if nuevo or str(old['id_usuario'])!=data['id_usuario']:
                            cur.execute('SELECT 1 FROM usuarios u JOIN usuario_roles ur USING(id_usuario) JOIN roles r USING(id_rol) WHERE u.id_usuario=%s AND u.estatus AND ur.activo AND r.activo AND r.nombre=%s',(data['id_usuario'],esperado))
                            if not cur.fetchone(): abort(400,'Usuario sin el rol requerido')
                    if tabla=='usuario_roles' and nuevo:
                        cur.execute('SELECT 1 FROM usuarios WHERE id_usuario=%s AND estatus=TRUE',(data['id_usuario'],))
                        if not cur.fetchone():
                            abort(400,'Usuario inexistente o inactivo')

                        cur.execute('SELECT 1 FROM roles WHERE id_rol=%s AND activo=TRUE',(data['id_rol'],))
                        if not cur.fetchone():
                            abort(400,'Rol inexistente o inactivo')

                        cur.execute('SELECT activo FROM usuario_roles WHERE id_usuario=%s AND id_rol=%s',(data['id_usuario'],data['id_rol']))
                        existente=cur.fetchone()

                        if existente:
                            abort(409,'La asignacion ya existe. Puedes consultar o reactivar el registro existente.')

                    if tabla=='signos_vitales':
                        cur.execute('SELECT id_enfermeria FROM enfermeria WHERE id_usuario=%s AND activo',(session['id_usuario'],)); e=cur.fetchone()
                        if not e: abort(403)
                        data['id_enfermeria']=e[0]
                    if tabla=='usuarios':
                        pwd=data.pop('contrasena')
                        if pwd:
                            if len(pwd)<10: abort(400,'Contraseña mínima de 10 caracteres')
                            data['contrasena_hash']=generate_password_hash(pwd)
                        elif nuevo: abort(400,'Contraseña requerida')
                    if tabla=='citas' and nuevo: data['estatus']='PROGRAMADA'
                    for k,v in list(data.items()):
                        if v=='':
                            if k not in OPCIONALES: abort(400,'Campo requerido: '+k)
                            data[k]=None
                    if nuevo:
                        cur.execute(sql.SQL('INSERT INTO {} ({}) VALUES ({})').format(sql.Identifier(tabla),sql.SQL(',').join(map(sql.Identifier,data)),sql.SQL(',').join(sql.Placeholder() for _ in data)),list(data.values()))
                    elif data:
                        cur.execute(sql.SQL('UPDATE {} SET {} WHERE {}').format(sql.Identifier(tabla),sql.SQL(',').join(sql.SQL('{}=%s').format(sql.Identifier(k)) for k in data),filtro(pk)),list(data.values())+vals)
                else: abort(400)
                if scope=='consulta': return redirect('/consulta/'+str(old['id_consulta'])+'/clinica')
                if scope=='paciente': return redirect('/expediente/'+str(old['id_paciente']))
                return redirect('/gestion/'+tabla)
            options=catalogos(cur,formfields,tabla)
            audit(cur,'LECTURA',tabla,vals[0] if vals else None)
        return render_template('editar_generico.html',tabla=tabla,fields=formfields,old=old,nuevo=nuevo,options=options,scope=scope,active=active,opcionales=OPCIONALES)
    def filas(cur,t,k,i):
        pk,fs,*_=M[t]; cols=pk.split()+fs.split()+['activo']
        cur.execute(sql.SQL('SELECT {} FROM {} WHERE {}=%s ORDER BY {}').format(sql.SQL(',').join(map(sql.Identifier,cols)),sql.Identifier(t),sql.Identifier(k),sql.Identifier(pk.split()[0])),(i,))
        return {'tabla':t,'cols':cols,'rows':cur.fetchall(),'scope':k,'id':i,'editable':session['rol']==M[t][2]}
    @app.get('/expediente/<int:pid>')
    def expediente(pid):
        rol('Medico','Secretaria')
        with conectar() as db, db.cursor() as cur:
            acceso_paciente(cur,pid)

            regreso = None

            if session['rol']=='Medico':
                origen = request.args.get('consulta', type=int)

                referencias = session.get('expediente_origen', {})

                if origen is None:
                    origen = referencias.get(str(pid))

                if origen:
                    fila = acceso_consulta(cur, int(origen))

                    if fila[1] == pid:
                        regreso = int(origen)

                        referencias[str(pid)] = regreso
                        session['expediente_origen'] = referencias

            ts=['domicilios','contactos_emergencia'] if session['rol']=='Secretaria' else ['antecedentes_medicos','pacientes_alergias']
            items=[filas(cur,t,'id_paciente',pid) for t in ts]; audit(cur,'LECTURA','pacientes',pid)
        return render_template('expediente.html',titulo=f'Expediente {pid}',items=items,cid=None,estado=None,regreso=regreso)
    @app.get('/consulta/<int:cid>/clinica')
    def clinica(cid):
        with conectar() as db, db.cursor() as cur:
            row=acceso_consulta(cur,cid)
            ts=['signos_vitales','diagnosticos','prescripciones','plan_tratamiento'] if session['rol']=='Medico' else ['signos_vitales']
            items=[filas(cur,t,'id_consulta',cid) for t in ts]
            if row[2]!='EN_PROCESO':
                for item in items: item['editable']=False
            enfermeros = []
            asignados = []
            puede_asignar = False

            if session['rol']=='Medico':
                cur.execute('''
                    SELECT e.id_enfermeria, e.nombres
                    FROM asignaciones_enfermeria a
                    JOIN enfermeria e USING(id_enfermeria)
                    WHERE a.id_consulta=%s AND a.activo
                    ORDER BY e.nombres
                ''', (cid,))
                asignados = cur.fetchall()

                if row[2]=='EN_PROCESO' and not asignados:
                    puede_asignar = not coleccion().find_one(
                        {'_id':cid,'estado':{'$in':['APROBADO','FIRMADO']}},
                        {'_id':1}
                    )

                if puede_asignar:
                    cur.execute('''
                        SELECT DISTINCT e.id_enfermeria, e.nombres
                        FROM enfermeria e
                        JOIN usuarios u USING(id_usuario)
                        JOIN usuario_roles ur USING(id_usuario)
                        JOIN roles r USING(id_rol)
                        WHERE e.activo AND u.estatus
                        AND ur.activo AND r.activo
                        AND r.nombre='Enfermeria'
                        ORDER BY e.nombres
                    ''')
                    enfermeros = cur.fetchall()

            audit(cur,'LECTURA','consultas',cid)
        return render_template('expediente.html',titulo=f'Consulta {cid}',items=items,cid=cid,pid=row[1],estado=row[2],enfermeros=enfermeros,asignados=asignados,puede_asignar=puede_asignar)
    @app.post('/consulta/<int:cid>/asignar-enfermeria')
    def asignar_enfermeria(cid):
        rol('Medico')

        eid = request.form.get('id_enfermeria', type=int)
        if not eid:
            abort(400, 'Selecciona personal de enfermeria')

        with conectar() as db, db.cursor() as cur:
            acceso_consulta(cur, cid, escritura=True)

            cur.execute(
                'SELECT 1 FROM asignaciones_enfermeria '
                'WHERE id_consulta=%s AND activo',
                (cid,)
            )

            if cur.fetchone():
                abort(409, 'Esta consulta ya tiene personal de enfermeria asignado')

            cur.execute("""
                SELECT 1
                FROM enfermeria e
                JOIN usuarios u USING(id_usuario)
                JOIN usuario_roles ur USING(id_usuario)
                JOIN roles r USING(id_rol)
                WHERE e.id_enfermeria=%s
                AND e.activo AND u.estatus
                AND ur.activo AND r.activo
                AND r.nombre='Enfermeria'
            """, (eid,))

            if not cur.fetchone():
                abort(400, 'Personal de enfermeria no disponible')

            cur.execute("""
                INSERT INTO asignaciones_enfermeria
                    (id_consulta, id_enfermeria, activo)
                VALUES (%s, %s, TRUE)
                ON CONFLICT (id_consulta, id_enfermeria)
                DO UPDATE SET activo=TRUE
            """, (cid, eid))

            audit(cur, 'ASIGNAR', 'asignaciones_enfermeria', cid)

        return redirect('/consulta/'+str(cid)+'/clinica')

    @app.get('/enfermeria/consultas')
    def enfermeria_consultas():
        actor=rol('Enfermeria')
        with conectar() as db, db.cursor() as cur:
            cur.execute('''
                SELECT DISTINCT
                    c.id_consulta,
                    CONCAT_WS(' ',p.nombres,p.apellido_paterno,p.apellido_materno),
                    CONCAT_WS(' ',m.nombres,m.apellido_paterno),
                    ci.fecha_cita,
                    ci.hora_inicio,
                    ci.hora_fin,
                    c.motivo_consulta,
                    c.estatus
                FROM asignaciones_enfermeria a
                JOIN enfermeria e ON e.id_enfermeria=a.id_enfermeria
                JOIN consultas c ON c.id_consulta=a.id_consulta
                JOIN citas ci ON ci.id_cita=c.id_cita
                JOIN pacientes p ON p.id_paciente=ci.id_paciente
                JOIN medicos m ON m.id_medico=ci.id_medico
                WHERE a.activo AND e.activo AND e.id_usuario=%s
                ORDER BY c.id_consulta DESC
            ''',(actor,))
            filas_asignadas=cur.fetchall()
            audit(cur,'LECTURA','asignaciones_enfermeria')

        consultas=sorted(
            filas_asignadas,
            key=lambda r: (r[7]!='EN_PROCESO',-r[0])
        )

        return render_template(
            'asignadas.html',
            consultas=consultas,
            total=len(consultas),
            pendientes=sum(r[7]=='EN_PROCESO' for r in consultas),
            completadas=sum(r[7]=='COMPLETADA' for r in consultas)
        )
    @app.get('/auditoria')
    def auditoria():
        rol('Administrador')
        with conectar() as db, db.cursor() as cur:
            cur.execute('SELECT fecha_hora,id_usuario,accion,tabla_afectada,id_registro_afectado FROM bitacora_operaciones ORDER BY id_bitacora DESC LIMIT 200'); rows=cur.fetchall()
        return render_template('auditoria.html',rows=rows)
    def datos_clinicos(cur,cid,pid,motivo):
        def text(q,i):
            cur.execute(q,(i,)); return '\n'.join(' | '.join(str(v) for v in row if v is not None) for row in cur.fetchall())
        return {'S':motivo+'\nAntecedentes: '+text('SELECT tipo,descripcion FROM antecedentes_medicos WHERE id_paciente=%s AND activo',pid)+'\nAlergias: '+text('SELECT a.nombre,pa.severidad FROM pacientes_alergias pa JOIN alergias a USING(id_alergia) WHERE pa.id_paciente=%s AND pa.activo',pid), 'O':text("SELECT 'PA '||presion_sistolica||'/'||presion_diastolica||' mmHg; FC '||frecuencia_cardiaca||'; FR '||frecuencia_respiratoria||'; T '||temperatura||' °C; SpO2 '||saturacion_oxigeno||'%%; peso '||peso||' kg; estatura '||estatura||' m' FROM signos_vitales WHERE id_consulta=%s AND activo",cid), 'A':text('SELECT codigo,descripcion,descripcion_clinica FROM diagnosticos JOIN cie10 USING(id_cie10) WHERE id_consulta=%s AND diagnosticos.activo',cid), 'P':text('SELECT nombre,dosis,frecuencia,duracion,indicaciones FROM prescripciones JOIN medicamentos USING(id_medicamento) WHERE id_consulta=%s AND prescripciones.activo',cid)+'\n'+text('SELECT descripcion,indicaciones,seguimiento FROM plan_tratamiento WHERE id_consulta=%s AND activo',cid)}
    @app.route('/consulta/<int:cid>/soap',methods=['GET','POST'])
    def nota_soap(cid):
        actor=rol('Medico')
        with conectar() as db, db.cursor() as cur:
            row=acceso_consulta(cur,cid) # lock even for reconciliation of signed note
            if request.method=='POST':
                cur.execute('SELECT estatus FROM consultas WHERE id_consulta=%s FOR UPDATE',(cid,)); estado=cur.fetchone()[0]
            else: estado=row[2]
            coll=coleccion(); doc=coll.find_one({'_id':cid})
            if request.method=='GET':

                cur.execute('''
                    SELECT CONCAT_WS(' ',nombres,apellido_paterno,apellido_materno)
                    FROM pacientes
                    WHERE id_paciente=%s
                ''',(row[1],))

                paciente=cur.fetchone()

                cur.execute('''
                    SELECT presion_sistolica,
                           presion_diastolica,
                           frecuencia_cardiaca,
                           frecuencia_respiratoria,
                           temperatura,
                           saturacion_oxigeno,
                           peso,
                           estatura
                    FROM signos_vitales
                    WHERE id_consulta=%s AND activo
                    ORDER BY id_signos_vitales DESC
                ''',(cid,))

                vitales=cur.fetchall()

                referencia=datos_clinicos(
                    cur,cid,row[1],row[3] or ''
                )

                audit(cur,'LECTURA','notas_soap',cid)

                return render_template(
                    'soap.html',
                    cid=cid,
                    doc=doc,
                    estado=estado,
                    secciones=SECCIONES,
                    paciente=paciente[0] if paciente else 'Sin nombre',
                    motivo=row[3],
                    vitales=vitales,
                    referencia=referencia
                )
            accion=request.form.get('accion')
            if accion=='sincronizar':
                if not doc or doc['estado']!='FIRMADO': abort(409)
                if estado=='CANCELADA': abort(409)
            elif estado!='EN_PROCESO': abort(409,'Consulta cerrada')
            if accion=='generar':
                if doc: abort(409,'Ya existe una nota')
                trans=request.form.get('transcripcion','').strip()
                if not trans or len(trans)>20000: abort(400,'Transcripción requerida (máximo 20000 caracteres)')
                contenido=generar(trans,datos_clinicos(cur,cid,row[1],row[3])); ts=ahora()
                if any(len(v)>20000 for v in contenido.values()): abort(400,'Borrador demasiado extenso para la demostración')
                try: coll.insert_one({'_id':cid,'id_paciente':row[1],'transcripcion':trans,'creado_por':actor,'creado_en':ts,'estado':'BORRADOR','revision':1,'versiones':[{'numero':1,'soap':contenido,'origen':'AUTOMATICO','origen_secciones':{k:'AUTOMATICO' for k in SECCIONES},'autor':actor,'fecha':ts,'cambios':{}}],'eventos':[{'accion':'GENERAR','actor':actor,'fecha':ts}], 'version_oficial':None})
                except DuplicateKeyError: abort(409)
                audit(cur,'GENERAR','notas_soap',cid)
            elif accion!='sincronizar':
                if not doc or doc['estado']=='FIRMADO': abort(409)
                if request.form.get('revision')!=str(doc['revision']): abort(409,'Nota cambió; recarga')
                estado_doc=doc['estado']; actual=doc['versiones'][-1]; ts=ahora(); setfields={}; push={'eventos':{'accion':accion.upper(),'actor':actor,'fecha':ts,'version':actual['numero']}}
                if len(doc['eventos'])>=200: abort(409,'Límite de revisiones de demostración')
                if accion=='editar' and estado_doc in ('BORRADOR','EN_REVISION'):
                    nuevo={k:request.form.get(k,'').strip() for k in SECCIONES}
                    if any(not v or len(v)>5000 for v in nuevo.values()): abort(400,'Secciones requeridas; máximo 5000 caracteres cada una')
                    diff=cambios(actual['soap'],nuevo)
                    if not diff: return redirect(f'/consulta/{cid}/soap')
                    if len(doc['versiones'])>=15: abort(409,'Límite de versiones de demostración')
                    push['versiones']={'numero':actual['numero']+1,'soap':nuevo,'origen':'MEDICO','origen_secciones':{k:('MEDICO' if k in diff else actual['origen_secciones'][k]) for k in SECCIONES},'autor':actor,'fecha':ts,'cambios':diff}
                    setfields['estado']='EN_REVISION'
                elif accion=='revisar' and estado_doc=='BORRADOR': setfields['estado']='EN_REVISION'
                elif accion=='aprobar' and estado_doc=='EN_REVISION': setfields.update(estado='APROBADO',version_oficial=actual['numero'],aprobado_por=actor,aprobado_en=ts)
                elif accion=='firmar' and estado_doc=='APROBADO':
                    cur.execute('SELECT contrasena_hash FROM usuarios WHERE id_usuario=%s AND estatus',(actor,)); u=cur.fetchone()
                    if not u or not check_password_hash(u[0],request.form.get('contrasena','')): abort(403,'Contraseña incorrecta')
                    digest=huella(cid,actual['numero'],actual['soap']); setfields.update(estado='FIRMADO',firma={'huella':digest,'sello':firma_simulada(digest,actor,os.environ['SIGNING_KEY']),'actor':actor,'fecha':ts,'tipo':'SIMULADA_HMAC'},firmado_en=ts)
                else: abort(409,'Transición no permitida')
                res=coll.update_one({'_id':cid,'revision':doc['revision'],'estado':estado_doc},{'$set':setfields,'$push':push,'$inc':{'revision':1}})
                if res.modified_count!=1: abort(409,'Conflicto de versiones')
                audit(cur,accion.upper(),'notas_soap',cid)
                doc=coll.find_one({'_id':cid})
            if accion in ('firmar','sincronizar'):
                f=doc['firma']; v=doc['version_oficial']; actual=doc['versiones'][v-1]
                import hmac
                if huella(cid,v,actual['soap'])!=f['huella'] or not hmac.compare_digest(firma_simulada(f['huella'],f['actor'],os.environ['SIGNING_KEY']),f['sello']): abort(409,'Firma no verificable')
                cur.execute('INSERT INTO notas_firmadas(id_consulta,version,huella,id_usuario) VALUES(%s,%s,%s,%s) ON CONFLICT DO NOTHING',(cid,v,f['huella'],f['actor']))
                cur.execute('SELECT version,huella FROM notas_firmadas WHERE id_consulta=%s',(cid,))
                if cur.fetchone()!=(v,f['huella']): abort(409,'Registro de firma inconsistente')
                if estado=='EN_PROCESO': cur.execute("UPDATE consultas SET estatus='COMPLETADA' WHERE id_consulta=%s",(cid,))
            return redirect(f'/consulta/{cid}/soap')
    @app.get('/consulta/<int:cid>/soap/pdf')
    def descargar_soap(cid):
        actor=rol('Medico')
        import io, hmac
        from flask import Response
        from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer
        from reportlab.lib.styles import getSampleStyleSheet
        from xml.sax.saxutils import escape
        with conectar() as db, db.cursor() as cur:
            acceso_consulta(cur,cid)
            doc=coleccion().find_one({'_id':cid,'estado':'FIRMADO'})
            if not doc: abort(409,'Solo se exportan notas firmadas')
            v=doc['version_oficial']; nota=doc['versiones'][v-1]['soap']; f=doc['firma']
            cur.execute('SELECT version,huella FROM notas_firmadas WHERE id_consulta=%s',(cid,))
            if cur.fetchone()!=(v,f['huella']) or huella(cid,v,nota)!=f['huella'] or not hmac.compare_digest(firma_simulada(f['huella'],f['actor'],os.environ['SIGNING_KEY']),f['sello']): abort(409,'Firma no verificable')
            audit(cur,'DESCARGA','notas_soap',cid)
        buf=io.BytesIO(); st=getSampleStyleSheet(); story=[Paragraph('Escriba Digital | Nota oficial',st['Title']),Paragraph(f'Consulta {cid} · Versión {v} · Firma académica simulada',st['BodyText'])]
        for k,label in zip(SECCIONES,('Subjetivo','Objetivo','Evaluación','Plan')):
            story.extend([Paragraph(label,st['Heading2']),Paragraph(escape(nota[k]).replace('\n','<br/>'),st['BodyText']),Spacer(1,8)])
        story.extend([Paragraph(f'Firmado por usuario {f["actor"]} · UTC {f["fecha"]}',st['BodyText']),Paragraph('SHA-256: '+escape(f['huella']),st['BodyText'])])
        SimpleDocTemplate(buf).build(story)
        return Response(buf.getvalue(),mimetype='application/pdf',headers={'Content-Disposition':f'attachment; filename="soap_{cid}_v{v}.pdf"','Cache-Control':'no-store'})
    @app.get('/indicadores_escriba')
    def indicadores_escriba():
        actor=rol('Medico')
        with conectar() as db, db.cursor() as cur:
            cur.execute("SELECT c.id_consulta,extract(epoch from (c.hora_fin-c.hora_inicio))/60 FROM consultas c JOIN citas ci USING(id_cita) JOIN medicos m USING(id_medico) WHERE m.id_usuario=%s AND c.estatus<>'CANCELADA'",(actor,)); dur=dict(cur.fetchall())
            cur.execute('SELECT codigo,descripcion,count(*) FROM diagnosticos d JOIN cie10 USING(id_cie10) JOIN consultas c USING(id_consulta) JOIN citas ci USING(id_cita) JOIN medicos m USING(id_medico) WHERE m.id_usuario=%s AND d.activo GROUP BY codigo,descripcion ORDER BY count(*) DESC',(actor,)); dx=cur.fetchall()
        rows=[]
        for d in coleccion().find({'_id':{'$in':list(dur)}}):
            vs=d['versiones']; fin=d.get('firmado_en'); mins=(fin-d['creado_en']).total_seconds()/60 if fin else None
            rows.append((d['_id'],d['estado'],round(float(dur[d['_id']]),2),round(mins,2) if mins is not None else 'Pendiente',porcentaje(vs[0]['soap'],vs[-1]['soap'])))
        return render_template('indicadores.html',rows=rows,dx=dx)
    @app.errorhandler(PyMongoError)
    def mongo_error(error):
        current_app.logger.warning('MongoDB: %s',type(error).__name__)
        return render_template('error.html',mensaje='MongoDB no disponible o resultado incierto. Recarga antes de repetir. Si la nota quedó firmada, usa sincronizar.'),503

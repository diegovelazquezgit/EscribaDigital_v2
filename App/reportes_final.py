"""Indicadores agregados y exportaciones autorizadas; sin datos clínicos identificables."""
import csv, io
from collections import Counter
from datetime import date
from flask import abort, request, session, render_template, Response
from soap import porcentaje
from modulos import obtener_coleccion


from metricas import resumen


def registrar_reportes(app, conectar):
    def datos():
        if session.get('rol') not in ('Administrador','Medico') or not session.get('id_usuario'): abort(403)
        try:
            desde=date.fromisoformat(request.args.get('desde') or '2000-01-01')
            hasta=date.fromisoformat(request.args.get('hasta') or '9999-12-31')
        except ValueError: abort(400,'Fechas inválidas')
        if desde>hasta: abort(400,'Intervalo inválido')
        actor=session['id_usuario']
        admin=session['rol']=='Administrador'
        filtro='c.fecha_consulta BETWEEN %s AND %s AND c.estatus<>\'CANCELADA\' AND (%s OR m.id_usuario=%s)'
        args=(desde,hasta,admin,actor)
        with conectar() as db, db.cursor() as cur:
            cur.execute('SELECT c.id_consulta,ci.id_paciente,c.fecha_consulta,c.estatus,extract(epoch FROM (c.hora_fin-c.hora_inicio))/60 FROM consultas c JOIN citas ci USING(id_cita) JOIN medicos m USING(id_medico) WHERE '+filtro+' ORDER BY c.fecha_consulta,c.id_consulta',args)
            consultas=cur.fetchall()
            cur.execute('SELECT k.codigo||\' - \'||k.descripcion,count(*) FROM diagnosticos d JOIN cie10 k USING(id_cie10) JOIN consultas c USING(id_consulta) JOIN citas ci USING(id_cita) JOIN medicos m USING(id_medico) WHERE d.activo AND '+filtro+' GROUP BY k.codigo,k.descripcion ORDER BY count(*) DESC,k.codigo LIMIT 10',args)
            dx=cur.fetchall()
            cur.execute('INSERT INTO bitacora_operaciones(id_usuario,accion,tabla_afectada) VALUES(%s,%s,%s)',(actor,'LECTURA','tablero_ejecutivo'))
        docs=list(obtener_coleccion().find({'_id':{'$in':[r[0] for r in consultas]}},{'estado':1,'creado_en':1,'firmado_en':1,'versiones.soap':1}))
        return resumen(consultas,dx,docs),desde,hasta
    @app.get('/tablero')
    def tablero():
        d,a,b=datos(); return render_template('tablero.html',d=d,desde=a,hasta=b)
    @app.get('/tablero/descargar/<formato>')
    def descargar_tablero(formato):
        if formato not in ('csv','pdf'): abort(404)
        d,a,b=datos()
        rows=[['Periodo',str(a)+' a '+str(b)],['Indicador','Valor']]+[[label,d[key] if d[key] is not None else 'Sin datos'] for label,key in [('Consultas','consultas'),('Pacientes atendidos','pacientes'),('Duración media (min)','duracion'),('Notas firmadas','firmadas'),('Documentación media (min)','documentacion'),('Modificación media (%)','modificaciones')]]
        for label,key in [('Mes','meses'),('Estado consulta','estados'),('Estado nota','notas'),('Diagnóstico','diagnosticos')]: rows += [[label,'Cantidad']]+[list(r) for r in d[key]]
        if formato=='csv':
            f=io.StringIO(); w=csv.writer(f); w.writerows([["'"+x if isinstance(x,str) and x.startswith(('=','+','-','@','\t','\r')) else x for x in row] for row in rows]); content=f.getvalue().encode('utf-8-sig'); mime='text/csv'
        else:
            from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
            from reportlab.lib.styles import getSampleStyleSheet
            from reportlab.lib import colors
            from xml.sax.saxutils import escape
            f=io.BytesIO(); styles=getSampleStyleSheet(); table=Table([[Paragraph(escape(str(x)),styles['BodyText']) for x in row] for row in rows],colWidths=[330,150]); table.setStyle(TableStyle([('GRID',(0,0),(-1,-1),.3,colors.lightgrey),('VALIGN',(0,0),(-1,-1),'TOP'),('ROWBACKGROUNDS',(0,0),(-1,-1),[colors.white,colors.HexColor('#eef5f4')])]))
            SimpleDocTemplate(f).build([Paragraph('Escriba Digital | Reporte ejecutivo',styles['Title']),Spacer(1,12),table]); content=f.getvalue(); mime='application/pdf'
        return Response(content,mimetype=mime,headers={'Content-Disposition':f'attachment; filename="reporte_ejecutivo.{formato}"','Cache-Control':'no-store'})

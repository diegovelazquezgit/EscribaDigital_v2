"""Pruebas opt-in sobre una base DEMO desechable, NO sobre datos reales."""
import os, sys, unittest, re
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'App'))
@unittest.skipUnless(os.getenv('RUN_INTEGRATION')=='1','Requiere PostgreSQL y MongoDB de demostración')
class Integracion(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from main import app
        app.config.update(TESTING=True,SESSION_COOKIE_SECURE=False)
        cls.app=app
    def login(self,name):
        c=self.app.test_client(); r=c.get('/login'); token=re.search(rb'name="csrf_token" value="([^"]+)"',r.data)[1].decode(); r=c.post('/iniciar_sesion',data={'csrf_token':token,'nombre_usuario':name,'contrasena':'DemoClinica!2026'}); self.assertEqual(r.status_code,302); return c
    def post(self,c,url,data):
        with c.session_transaction() as s: data['csrf_token']=s['_csrf'] if '_csrf' in s else ''
        return c.post(url,data=data)
    def test_acceso_y_csrf(self):
        c=self.login('medico01'); c.get('/consultas'); self.assertEqual(c.get('/medicos').status_code,403); self.assertEqual(c.post('/borrar_consulta/1').status_code,400)
        self.assertEqual(c.get('/consulta/2/soap').status_code,403)
        self.assertEqual(c.get('/consulta/1/clinica').status_code,200)
    def test_soap(self):
        c=self.login('medico01'); url='/consulta/1/soap'; self.assertEqual(c.get(url).status_code,200)
        self.assertEqual(self.post(c,url,{'accion':'generar','transcripcion':'S: relato ficticio\nA: valoración registrada\nP: seguimiento'}).status_code,302)
        self.assertEqual(self.post(c,url,{'accion':'editar','revision':'1','S':'Revisado','O':'Medición registrada','A':'Valoración revisada','P':'Seguimiento'}).status_code,302)
        self.assertEqual(self.post(c,url,{'accion':'aprobar','revision':'2'}).status_code,302)
        self.assertEqual(self.post(c,url,{'accion':'firmar','revision':'3','contrasena':'DemoClinica!2026'}).status_code,302)
        self.assertIn(b'FIRMADO',c.get(url).data)
        self.assertEqual(self.post(c,url,{'accion':'editar','revision':'4'}).status_code,409)

    def test_tablero(self):
        for name in ('admin_demo','medico01'):
            c=self.login(name); self.assertEqual(c.get('/tablero').status_code,200)
            self.assertIn('text/csv',c.get('/tablero/descargar/csv').content_type)
            self.assertTrue(c.get('/tablero/descargar/pdf').data.startswith(b'%PDF'))
        for name in ('secretaria_demo','enfermeria_demo'):
            c=self.login(name); self.assertEqual(c.get('/tablero').status_code,403)
            self.assertEqual(c.get('/tablero/descargar/csv').status_code,403)

import sys, unittest
from pathlib import Path
from datetime import datetime, timedelta, date
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'App'))
from metricas import resumen
class Metricas(unittest.TestCase):
    def test_vacio(self):
        d=resumen([],[],[]); self.assertEqual(d['consultas'],0); self.assertIsNone(d['documentacion']); self.assertIsNone(d['duracion'])
    def test_datos(self):
        t=datetime(2026,11,28); s=dict(S='a',O='b',A='c',P='d')
        d=resumen([(1,1,date(2026,11,28),'COMPLETADA',30),(2,1,date(2026,11,29),'EN_PROCESO',60)],[('R51',2)],[{'estado':'FIRMADO','creado_en':t,'firmado_en':t+timedelta(minutes=5),'versiones':[{'soap':s},{'soap':s}]}]); self.assertEqual(d['consultas'],2); self.assertEqual(d['pacientes'],1); self.assertEqual(d['duracion'],45); self.assertEqual(d['documentacion'],5); self.assertEqual(d['modificaciones'],0); self.assertEqual(d['firmadas'],1)

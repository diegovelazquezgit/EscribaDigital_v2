import unittest, sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'App'))
from soap import generar, cambios, porcentaje, huella, firma_simulada
class TestSOAP(unittest.TestCase):
    def test_secciones(self):
        n=generar('Subjetivo: relato\nObjetivo: observado\nEvaluación: valoración registrada\nPlan: seguimiento',{'O':'Dato medido'})
        self.assertEqual(n['S'],'relato'); self.assertEqual(n['A'],'valoración registrada'); self.assertIn('Dato medido',n['O'])
    def test_no_inventar(self):
        n=generar('Paciente: me siento cansado',{})
        self.assertIn('Sin información',n['A']); self.assertIn('Sin información',n['P'])
    def test_version(self):
        a=generar('S: a',{}); b=dict(a,S='otro')
        self.assertEqual(set(cambios(a,b)),{'S'}); self.assertEqual(porcentaje(a,a),0); self.assertGreater(porcentaje(a,b),0)
        self.assertNotEqual(huella(1,1,a),huella(1,2,b)); self.assertNotEqual(firma_simulada(huella(1,1,a),1,'clave'),firma_simulada(huella(1,1,a),2,'clave'))
if __name__=='__main__': unittest.main()

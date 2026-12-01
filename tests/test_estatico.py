import ast, re, unittest
from pathlib import Path
from jinja2 import Environment, FileSystemLoader
ROOT=Path(__file__).resolve().parents[1]
class Estatica(unittest.TestCase):
    def test_python(self):
        for p in (ROOT/'App').glob('*.py'): ast.parse(p.read_text())
    def test_templates(self):
        e=Environment(loader=FileSystemLoader(ROOT/'App/templates'))
        for p in (ROOT/'App/templates').glob('*.html'):
            e.parse(p.read_text())
            for form in re.findall(r'<form\b[^>]*>.*?</form>',p.read_text(),re.I|re.S):
                if re.search(r'method=[\"\']post[\"\']',form,re.I): self.assertIn('csrf_token',form,p.name)
    def test_sql_base(self):
        s=(ROOT/'sql/01_estructura.sql').read_text()
        self.assertEqual(len(re.findall(r'^CREATE TABLE ',s,re.M)),25)
        self.assertEqual(len(re.findall(r'^CREATE PROCEDURE ',s,re.M)),11)
        self.assertEqual(len(re.findall(r'^CREATE VIEW ',s,re.M)),5)
    def test_config(self):
        s=(ROOT/'App/main.py').read_text()
        self.assertIn("os.environ['SECRET_KEY']",s); self.assertIn("os.environ['DATABASE_URL']",s); self.assertNotIn('clave_sesion_clinica',s)

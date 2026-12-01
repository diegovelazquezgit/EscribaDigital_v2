"""Generador determinista; no infiere diagnósticos ni prescribe."""
import re, json, hashlib, hmac
from datetime import datetime, timezone
SECCIONES=('S','O','A','P')

def ahora(): return datetime.now(timezone.utc)

def generar(transcripcion, clinica):
    partes={k:[] for k in SECCIONES}
    actual='S'
    patron=r'^\s*(S|O|A|P|Subjetivo|Objetivo|Evaluaci[oó]n|Plan)\s*:\s*(.*)$'
    for linea in transcripcion.splitlines():
        m=re.match(patron,linea,re.I)
        if m:
            actual=m[1][0].upper() if not m[1].lower().startswith('evaluaci') else 'A'
            linea=m[2]
        if linea.strip(): partes[actual].append(linea.strip())
    return {k:'\n'.join(partes[k]+([clinica[k]] if clinica.get(k) else [])) or 'Sin información documentada; requiere revisión médica.' for k in SECCIONES}

def huella(consulta, version, contenido):
    return hashlib.sha256(json.dumps({'consulta':consulta,'version':version,'soap':contenido},sort_keys=True,ensure_ascii=False).encode()).hexdigest()

def firma_simulada(digest, actor, key):
    return hmac.new(key.encode(),f'{digest}:{actor}'.encode(),hashlib.sha256).hexdigest()

def normalizar(texto):
    return texto.replace('\r\n','\n').replace('\r','\n').strip()

def cambios(anterior,nuevo):
    return {k:{'antes':anterior[k],'despues':nuevo[k]} for k in SECCIONES if normalizar(anterior[k])!=normalizar(nuevo[k])}

def porcentaje(anterior,nuevo):
    from difflib import SequenceMatcher
    a='\n'.join(anterior[k] for k in SECCIONES); b='\n'.join(nuevo[k] for k in SECCIONES)
    return round(100*(1-SequenceMatcher(None,a,b,autojunk=False).ratio()),2)

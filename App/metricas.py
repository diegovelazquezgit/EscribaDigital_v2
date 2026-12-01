from collections import Counter
from soap import porcentaje

def resumen(consultas, diagnosticos, documentos):
    meses=Counter(str(r[2])[:7] for r in consultas)
    estados=Counter(r[3] for r in consultas)
    notas=Counter(d['estado'] for d in documentos)
    tiempos=[(d['firmado_en']-d['creado_en']).total_seconds()/60 for d in documentos if d.get('firmado_en')]
    cambios=[porcentaje(d['versiones'][0]['soap'],d['versiones'][-1]['soap']) for d in documentos if d.get('versiones')]
    promedio=lambda xs: round(sum(xs)/len(xs),2) if xs else None
    return {'consultas':len(consultas),'pacientes':len({r[1] for r in consultas}), 'duracion':promedio([float(r[4]) for r in consultas]), 'firmadas':notas['FIRMADO'],'documentacion':promedio(tiempos),'modificaciones':promedio(cambios),'meses':sorted(meses.items()),'estados':sorted(estados.items()),'notas':[(s,notas[s]) for s in ('BORRADOR','EN_REVISION','APROBADO','FIRMADO')],'diagnosticos':[[r[0],int(r[1])] for r in diagnosticos]}


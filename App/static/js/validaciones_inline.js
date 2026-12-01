(function () {
    'use strict';
    const enCurso = new WeakSet();
    function mostrar(form, mensaje, campo) {
        if (!form) return;
        let aviso = form.querySelector(':scope > .escriba-aviso-error');
        if (!aviso) {
            aviso = document.createElement('div');
            aviso.className = 'escriba-aviso-error';
            aviso.setAttribute('role', 'alert');
            aviso.tabIndex = -1;
            form.prepend(aviso);
        }
        aviso.textContent = mensaje;
        aviso.hidden = false;
        if (campo) campo.setAttribute('aria-invalid','true');
        aviso.scrollIntoView({block:'nearest', behavior:'smooth'});
    }
    window.escribaErrorFormulario = mostrar;
    const unidadesEscriba = {estatura:'Estatura (m) — ejemplo: 1.75', peso:'Peso (kg)', temperatura:'Temperatura (°C)', saturacion_oxigeno:'Saturación de oxígeno (%)', presion_sistolica:'Presión sistólica (mmHg)', presion_diastolica:'Presión diastólica (mmHg)', frecuencia_cardiaca:'Frecuencia cardíaca (lpm)', frecuencia_respiratoria:'Frecuencia respiratoria (rpm)'};
    document.addEventListener('DOMContentLoaded',()=>{
        for (const campo of document.querySelectorAll('input')) {
            if (!unidadesEscriba[campo.name]) continue;
            if(campo.labels && campo.labels.length) campo.labels[0].textContent=unidadesEscriba[campo.name];
            campo.inputMode='decimal';
        }
    });

    document.addEventListener('invalid', function(e) {
        const campo = e.target;
        if (!campo.form) return;
        const etiqueta = campo.labels && campo.labels.length ? campo.labels[0].textContent.trim() : (campo.name || 'Campo').replaceAll('_',' ');
        mostrar(campo.form, etiqueta + ': ' + campo.validationMessage, campo);
    }, true);
    document.addEventListener('input', function(e) {
        if (e.target && e.target.removeAttribute) e.target.removeAttribute('aria-invalid');
    });
    document.addEventListener('submit', async function(e) {
        const form = e.target;
        if (e.defaultPrevented || !(form instanceof HTMLFormElement)) return;
        const boton = e.submitter;
        const metodo = (boton && boton.getAttribute('formmethod') || form.method || 'get').toUpperCase();
        if (metodo !== 'POST') return;
        const destino = new URL(boton && boton.getAttribute('formaction') || form.action || location.href, location.href);
        if (destino.origin !== location.origin || form.target && form.target !== '_self') return;
        e.preventDefault();
        if (enCurso.has(form)) return;
        const data = new FormData(form);
        if (boton && boton.name) data.append(boton.name, boton.value);
        enCurso.add(form);
        const botones = [...form.querySelectorAll('button, input[type="submit"]')].filter(b=>!b.disabled && (b.type==='submit' || b.type==='image'));
        botones.forEach(b=>b.disabled=true);
        form.setAttribute('aria-busy','true');
        try {
            const respuesta = await fetch(destino.href, {method:'POST', body:data, credentials:'same-origin', redirect:'error', headers:{'X-Escriba-Form':'1','Accept':'application/json'}});
            const resultado = await respuesta.json();
            if (respuesta.ok && resultado.ok === true && resultado.destino) {
                const siguiente = new URL(resultado.destino, location.href);
                if (siguiente.origin !== location.origin) throw new Error('Destino no válido');
                location.assign(siguiente.href);
                return;
            }
            const campos = Array.isArray(resultado.campos) ? resultado.campos : [];
            form.querySelectorAll('[aria-invalid=true]').forEach(x=>x.removeAttribute('aria-invalid'));
            const errores = Array.from(form.elements).filter(x=>campos.includes(x.name) && x.type!=='hidden');
            errores.forEach(x=>x.setAttribute('aria-invalid','true'));
            mostrar(form, resultado.mensaje || 'No se pudo guardar. Revisa los datos.', errores[0]);
            if (errores.length===1) errores[0].focus({preventScroll:true});
        } catch (error) {
            mostrar(form, 'No se pudo confirmar el resultado de la operación. Revisa la conexión y comprueba si el registro se guardó antes de repetir.');
        } finally {
            enCurso.delete(form);
            botones.forEach(b=>b.disabled=false);
            form.removeAttribute('aria-busy');
        }
    });
})();

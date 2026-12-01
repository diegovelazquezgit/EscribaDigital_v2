document.addEventListener('DOMContentLoaded', function() {

    const formPaciente = document.querySelector(
        'form[action="/registra"], form[action="/actualizar"]'
    );

    if (formPaciente) {
        formPaciente.addEventListener('submit', validarFormularioPaciente);
    }

    const formMedico = document.querySelector(
        'form[action="/registra_medico"], form[action="/actualizar_medico"]'
    );

    if (formMedico) {
        formMedico.addEventListener('submit', validarFormularioMedico);
    }
});


function validarFormularioPaciente(event) {

    const curpInput = document.querySelector('[name="curp"]');
    const telefonoInput = document.querySelector('[name="telefono"]');
    const fechaNacInput = document.querySelector('[name="fecha_nacimiento"]');

    if (curpInput) {

        const curp = curpInput.value.trim().toUpperCase();

        if (curp.length !== 18) {
            (window.escribaErrorFormulario || function(f,m){alert(m);})(event.target, 'La CURP debe tener 18 caracteres.');
            curpInput.focus();
            event.preventDefault();
            return false;
        }
    }

    if (telefonoInput) {

        const telefono = telefonoInput.value.replace(/\D/g, '');

        if (telefono.length !== 10) {
            (window.escribaErrorFormulario || function(f,m){alert(m);})(event.target, 'El teléfono debe tener 10 dígitos.');
            telefonoInput.focus();
            event.preventDefault();
            return false;
        }
    }

    if (fechaNacInput && fechaNacInput.value) {

        const fechaNacimiento = new Date(fechaNacInput.value);
        const hoy = new Date();

        if (fechaNacimiento > hoy) {
            (window.escribaErrorFormulario || function(f,m){alert(m);})(event.target, 'La fecha de nacimiento no puede ser futura.');
            fechaNacInput.focus();
            event.preventDefault();
            return false;
        }
    }

    return true;
}


function validarFormularioMedico(event) {

    const cedulaInput = document.querySelector('[name="cedula_profesional"]');
    const telefonoInput = document.querySelector('[name="telefono"]');

    if (cedulaInput && cedulaInput.value.trim().length < 5) {
        (window.escribaErrorFormulario || function(f,m){alert(m);})(event.target, 'La cédula profesional debe tener al menos 5 caracteres.');
        cedulaInput.focus();
        event.preventDefault();
        return false;
    }

    if (telefonoInput) {

        const telefono = telefonoInput.value.replace(/\D/g, '');

        if (telefono.length !== 10) {
            (window.escribaErrorFormulario || function(f,m){alert(m);})(event.target, 'El teléfono debe tener 10 dígitos.');
            telefonoInput.focus();
            event.preventDefault();
            return false;
        }
    }

    return true;
}


function filtrarTabla(inputId, tablaId) {

    const input = document.getElementById(inputId);
    const tabla = document.getElementById(tablaId);

    if (!input || !tabla) {
        return;
    }

    const filtro = input.value.toUpperCase();
    const filas = tabla.getElementsByTagName('tr');

    for (let i = 1; i < filas.length; i++) {

        const columnas = filas[i].getElementsByTagName('td');
        let visible = false;

        for (let j = 0; j < columnas.length; j++) {

            const texto = columnas[j].textContent || columnas[j].innerText;

            if (texto.toUpperCase().indexOf(filtro) > -1) {
                visible = true;
                break;
            }
        }

        filas[i].style.display = visible ? '' : 'none';
    }
}

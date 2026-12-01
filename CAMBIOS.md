# Registro de cambios frente al avance del compañero

| Área | Cambio incluido | Verificación pendiente |
|---|---|---|
| Seguridad | CSRF en formularios POST, logout POST, variables de entorno, cookies, validación de rol activo, cierre de conexiones, control de acceso individual | Pruebas de penetración, TLS y rotación real |
| PostgreSQL | Dump previo conservado, migración con unicidad, bajas lógicas, reglas de agenda, estados, auditoría y recibo de firma | Restaurar y ejecutar en base de ensayo |
| Procedimientos/vistas | 11 SP y 5 vistas previas, procedimiento de pacientes acotado para enfermería, pruebas de llamadas y vistas | Resultados reales; 4 vistas consumidas por Flask |
| CRUD | Se conservan pacientes/médicos/consultas; pantallas genéricas de usuarios, catálogos, relaciones, agenda y expediente; bajas lógicas | Comprobar todos los casos desde Flask |
| Clínica | Antecedentes, alergias, signos vitales, diagnósticos, prescripciones, plan y seguimiento | Validar permisos y datos de extremo a extremo |
| MongoDB | Transcripción, borrador, versiones, cambios por sección, revisión, aprobación y firma simulada; sincronización PostgreSQL | Prueba conjunta con Mongo y PostgreSQL |
| SQL avanzado | Siete JOIN, agregación, dos subconsultas, CTE, ventana, pruebas SP | Ejecutar script y adjuntar salidas |
| Datos | Carga sintética reproducible: 30 pacientes, 10 médicos, 50 citas y consultas y catálogos de muestra | Confirmar conteos y restricciones tras carga |
| Reportes | Indicadores del escriba: duración, frecuencia de diagnósticos, documentación, cambios; bitácora | Pruebas y capturas |
| Entrega | ZIP, guía de arranque y despliegue, checklist y pruebas | Video YouTube, publicación, reporte técnico final con capturas |

No se incluye el PDF antiguo como documento vigente ni el dump personal original. No se alteraron sus archivos originales ni su servidor. La firma es simulada y el modelo no se presenta como software médico validado. No se asegura cumplimiento íntegro hasta realizar pruebas de integración y revisar las nuevas instrucciones de la entrega final.

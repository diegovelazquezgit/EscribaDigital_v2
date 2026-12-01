\pset pager off
SET search_path TO public;
\echo '1 INNER: consultas y paciente'
SELECT c.id_consulta,p.nombres FROM consultas c JOIN citas ci USING(id_cita) JOIN pacientes p USING(id_paciente) ORDER BY 1;
\echo '2 LEFT: todos los pacientes, incluidos sin cita'
SELECT p.id_paciente,p.nombres,ci.id_cita FROM pacientes p LEFT JOIN citas ci USING(id_paciente) ORDER BY 1,3;
\echo '3 RIGHT: especialidades sin médico'
SELECT m.id_medico,e.nombre FROM medicos m RIGHT JOIN especialidades e USING(id_especialidad) ORDER BY e.id_especialidad,m.id_medico;
\echo '4 FULL OUTER: pacientes con alergia o antecedente (incluye ambos lados sin coincidencia)'
SELECT COALESCE(a.id_paciente,b.id_paciente) AS paciente,a.id_paciente_alergia,b.id_antecedentes FROM pacientes_alergias a FULL OUTER JOIN antecedentes_medicos b USING(id_paciente) ORDER BY 1;
\echo '5 CROSS: combinaciones de médico y especialidad'
SELECT m.id_medico,e.id_especialidad FROM medicos m CROSS JOIN especialidades e ORDER BY 1,2;
\echo '6 SELF: médicos de misma especialidad'
SELECT a.id_medico,b.id_medico,a.id_especialidad FROM medicos a JOIN medicos b ON a.id_especialidad=b.id_especialidad AND a.id_medico<b.id_medico ORDER BY 1,2;
\echo '7 JOIN 3+ tablas: consulta/paciente/médico/especialidad'
SELECT c.id_consulta,p.nombres,m.nombres,e.nombre FROM consultas c JOIN citas ci USING(id_cita) JOIN pacientes p USING(id_paciente) JOIN medicos m USING(id_medico) JOIN especialidades e USING(id_especialidad) ORDER BY 1;
\echo 'Agregación: duración por médico'
SELECT ci.id_medico,count(*) total,avg(extract(epoch FROM c.hora_fin-c.hora_inicio)/60) promedio_min,min(c.fecha_consulta),max(c.fecha_consulta) FROM consultas c JOIN citas ci USING(id_cita) GROUP BY 1 HAVING count(*)>0 ORDER BY 1;
\echo 'Subconsulta 1: pacientes con más de una consulta'
SELECT id_paciente,nombres FROM pacientes WHERE id_paciente IN (SELECT ci.id_paciente FROM citas ci JOIN consultas c USING(id_cita) GROUP BY ci.id_paciente HAVING count(*)>1) ORDER BY 1;
\echo 'Subconsulta 2: médicos con consultas'
SELECT m.id_medico,m.nombres FROM medicos m WHERE EXISTS(SELECT 1 FROM citas ci JOIN consultas c USING(id_cita) WHERE ci.id_medico=m.id_medico) ORDER BY 1;
\echo 'CTE: carga por especialidad'
WITH carga AS (SELECT ci.id_medico,count(*) total FROM citas ci JOIN consultas c USING(id_cita) GROUP BY 1) SELECT e.nombre,sum(carga.total) FROM carga JOIN medicos m USING(id_medico) JOIN especialidades e USING(id_especialidad) GROUP BY e.nombre ORDER BY 1;
\echo 'Ventana: secuencia de consultas por paciente'
SELECT ci.id_paciente,c.id_consulta,row_number() OVER(PARTITION BY ci.id_paciente ORDER BY c.fecha_consulta DESC,c.id_consulta DESC) AS orden FROM consultas c JOIN citas ci USING(id_cita) ORDER BY 1,3;
\echo 'Cinco vistas'
SELECT * FROM vw_consultas_pendientes; SELECT * FROM vw_consultas_por_especialidad; SELECT * FROM vw_historial_medicos; SELECT * FROM vw_indicadores_atencion; SELECT * FROM vw_pacientes_ultima_consulta;

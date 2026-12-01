\pset pager off
SET search_path TO public;
\echo 'Funciones de aplicación y definiciones'
SELECT proname,pg_get_functiondef(oid) FROM pg_proc WHERE pronamespace='public'::regnamespace AND prokind='f' ORDER BY proname;
\echo 'Triggers de aplicación y definiciones'
SELECT c.relname,t.tgname,pg_get_triggerdef(t.oid) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid WHERE c.relnamespace='public'::regnamespace AND NOT t.tgisinternal ORDER BY 1,2;
\echo 'Integridad de sincronización; esperado cero filas'
SELECT c.id_consulta,c.estatus,ci.estatus FROM consultas c JOIN citas ci USING(id_cita) WHERE ci.estatus<>CASE c.estatus WHEN 'COMPLETADA' THEN 'ATENDIDA' WHEN 'CANCELADA' THEN 'CANCELADA' ELSE 'EN_PROCESO' END;

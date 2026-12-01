BEGIN;

CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE public.horario_medicos
ADD CONSTRAINT horario_medico_sin_solapamiento
EXCLUDE USING gist (
    id_medico WITH =,
    (lower(dia_semana)) WITH =,
    (numrange(
        EXTRACT(EPOCH FROM hora_inicio),
        EXTRACT(EPOCH FROM hora_fin),
        '[)'
    )) WITH &&
)
WHERE (activo);

COMMIT;

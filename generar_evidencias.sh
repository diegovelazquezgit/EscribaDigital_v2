#!/usr/bin/env bash
set -euo pipefail
: "${DATABASE_URL:?Define DATABASE_URL}"
mkdir -p evidencias
psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f sql/04_consultas_avanzadas.sql > evidencias/consultas.txt
psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f sql/05_procedimientos_prueba.sql > evidencias/procedimientos.txt
psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f sql/06_funciones_triggers.sql > evidencias/funciones_triggers.txt
python -m unittest discover -s tests -v 2>&1 | tee evidencias/pruebas.txt

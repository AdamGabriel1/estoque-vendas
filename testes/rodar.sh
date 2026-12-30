#!/usr/bin/env bash
# Recria um banco descartável e roda os testes em ordem; para na primeira falha.
# Uso: ./testes/rodar.sh [etapa]   (com a etapa N, aplica as migrations e os testes de 1 a N)
# Usa as variáveis padrão do psql (PGHOST, PGUSER, PGPASSWORD...). Requer Postgres 15+ e superusuário.
set -euo pipefail
cd "$(dirname "$0")/.."
etapa=${1:-7}
export BANCO=estoque_teste PGOPTIONS='-c client_min_messages=notice'
rodar() { psql -X -q -v ON_ERROR_STOP=1 -d "$1" "${@:2}" 2>&1 | sed -E 's/^psql:[^ ]+ (NOTICE|NOTA):  //'; }

rodar postgres -c "drop database if exists $BANCO" -c "create database $BANCO"
rodar "$BANCO" -f testes/00_supabase_local.sql
# A hora no nome da migration é o número da etapa: 20261228030000 = etapa 3.
for f in supabase/migrations/*.sql; do
  n=$(basename "$f"); [ "${n:8:2}" -le "$etapa" ] && rodar "$BANCO" -f "$f"
done
for n in $(seq "$etapa"); do
  for f in testes/0"$n"_*; do
    echo "== Etapa $n: $f"
    case $f in *.sql) rodar "$BANCO" -o /dev/null -f "$f" ;; *.sh) bash "$f" ;; esac
  done
done
echo "Todos os testes passaram (etapas 1 a $etapa)."

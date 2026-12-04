#!/usr/bin/env bash
# Apply the default migration to a throwaway local database and check RLS.
# Does not talk to any hosted Supabase project.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if ! command -v psql >/dev/null 2>&1; then
  echo "psql is not installed" >&2
  exit 1
fi
run() {
  if [[ -n "${PGHOST:-}" ]]; then
    psql -h "$PGHOST" -U "${PGUSER:-postgres}" -v ON_ERROR_STOP=1 "$@"
  elif [[ "$(id -u)" -eq 0 ]] || [[ "$(whoami)" == "postgres" ]]; then
    psql -v ON_ERROR_STOP=1 "$@"
  elif sudo -n -u postgres true 2>/dev/null; then
    sudo -n -u postgres psql -v ON_ERROR_STOP=1 "$@"
  else
    psql -v ON_ERROR_STOP=1 "$@"
  fi
}

validate() {
  local db="$1"
  local extras="${2:-}"
  run -d postgres -v ON_ERROR_STOP=1 -c "drop database if exists ${db};"
  run -d postgres -v ON_ERROR_STOP=1 -c "create database ${db};"
  run -d "$db" -v ON_ERROR_STOP=1 -f "$ROOT/tool/auth_stub.sql"
  local migration
  for migration in "$ROOT"/supabase/migrations/*.sql; do
    run -d "$db" -v ON_ERROR_STOP=1 -f "$migration"
  done
  if [[ -n "$extras" ]]; then
    run -d "$db" -v ON_ERROR_STOP=1 -f "$ROOT/supabase/optional/20261204190000_profile_extras.sql"
  else
    run -d "$db" -v ON_ERROR_STOP=1 -f "$ROOT/supabase/tests/rls_check.sql"
    run -d "$db" -v ON_ERROR_STOP=1 -f "$ROOT/supabase/tests/matching_check.sql"
  fi
}

validate homizi_v2_validate
echo "DEFAULT MIGRATION OK"
validate homizi_v2_extras extras
run -d homizi_v2_extras -v ON_ERROR_STOP=1 -c "select photos, prompts from public.public_profiles limit 0;"
echo "OPTIONAL EXTRAS OK (not part of the default path)"

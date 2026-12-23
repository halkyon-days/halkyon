#!/bin/sh
# Each enabled app's role and database (ADR 0057, D2a), run by the one-shot `databases`
# service as PostgreSQL's superuser before the migrations: made where missing, the
# role's password set to .env's every time. An app is enabled where its file hands its
# password here as <APP>_PASSWORD. The roles are no superusers: each owns its database
# alone.
set -eu

made=
for app in halkyon myrmex taygete enhydra; do
  password=$(printenv "$(echo "$app" | tr a-z A-Z)_PASSWORD" || true)
  [ -n "$password" ] || continue
  psql -v ON_ERROR_STOP=1 -q -X -d postgres -v app="$app" -v password="$password" <<'SQL'
SELECT format('CREATE ROLE %I LOGIN', :'app')
  WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'app') \gexec
SELECT format('ALTER ROLE %I WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD %L',
  :'app', :'password') \gexec
SELECT format('CREATE DATABASE %I OWNER %I', :'app', :'app')
  WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = :'app') \gexec
-- No other app's role connects to it.
SELECT format('REVOKE ALL ON DATABASE %I FROM PUBLIC', :'app') \gexec
SQL
  # halkyond's own database (its migrations' table), which Serverpod's never go over.
  if [ "$(psql -q -X -A -t -d "$app" -c "SELECT to_regclass('public.goose_db_version') IS NOT NULL")" = t ]; then
    echo "databases.sh: the database $app is halkyond's: rename it first (README, From halkyond)" >&2
    exit 1
  fi
  made="$made $app"
done
echo "Databases ready:${made:- none}."

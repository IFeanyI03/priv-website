set -eu
db=$(mktemp -d /tmp/prive-test.XXXXXXXX)
echo "$db"
initdb -D "$db/cluster" -A trust --no-locale -E UTF8 >/dev/null
pg_ctl -D "$db/cluster" -l "$db/log" -o "-k $db -h '' -p 55386" -w start
trap 'pg_ctl -D "$db/cluster" -m fast -w stop' EXIT
export PGHOST="$db" PGPORT=55386 PGDATABASE=postgres
psql -v ON_ERROR_STOP=1 -qc 'create role anon; create role authenticated; create role service_role bypassrls;'
psql -v ON_ERROR_STOP=1 -q -f migrations/*_sponsorship.sql
psql -v ON_ERROR_STOP=1 -q -f tests/sponsorship.sql
psql -v ON_ERROR_STOP=1 -qc "create schema auth; create table auth.users (id uuid primary key, email text); create function auth.uid() returns uuid language sql stable as 'select nullif(current_setting(''test.uid'', true), '''')::uuid'; grant usage on schema auth to authenticated, anon;"
psql -v ON_ERROR_STOP=1 -q -f migrations/*_pin_unlock_requests.sql
psql -v ON_ERROR_STOP=1 -qAt -f tests/pin_unlock.sql
if [ "${WITH_EXTENSION:-0}" = 1 ]; then
    node --test ../../prive-extension/tests/reconciliation.mjs
fi

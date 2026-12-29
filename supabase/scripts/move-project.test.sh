#!/usr/bin/env bash
# Rehearse the move between two throwaway local databases. No network.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d /tmp/pmove.XXXX)
trap 'pg_ctl -D "$tmp/db" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$tmp"' EXIT
initdb -D "$tmp/db" -U postgres --auth=trust >/dev/null
pg_ctl -D "$tmp/db" -o "-k $tmp -c listen_addresses=''" -l "$tmp/log" -w start >/dev/null
url() { echo "postgresql://postgres@/$1?host=$tmp"; }
psql "$(url postgres)" -Xq -c "create role anon" -c "create role authenticated" -c "create role service_role" -c "create role supabase_admin superuser" -c "create database old" -c "create database new"
for db in old new; do psql "$(url $db)" -Xq -v ON_ERROR_STOP=1 <<'SQL'
create schema auth; create schema extensions; create extension pgcrypto schema extensions;
create table auth.users(id uuid primary key, email text, raw_user_meta_data jsonb, created_at timestamptz default now(), email_confirmed_at timestamptz, confirmed_at timestamptz generated always as (email_confirmed_at) stored);
create table auth.identities(id uuid primary key default gen_random_uuid(), user_id uuid references auth.users on delete cascade, provider text, provider_id text);
create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
grant usage on schema public to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
alter default privileges for role supabase_admin in schema public grant all on tables to anon;
SQL
done
psql "$(url old)" -Xq -v ON_ERROR_STOP=1 <<'SQL'
create table profiles(id uuid primary key references auth.users on delete cascade, salt text, validator text);
create table credentials(id bigint generated always as identity primary key, user_id uuid references auth.users, password text, meta jsonb);
revoke all on credentials from anon;
alter table profiles enable row level security; alter table credentials enable row level security;
create policy own on credentials to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create function new_profile() returns trigger language plpgsql security definer set search_path='' as $$begin insert into public.profiles(id) values(new.id); return new; end$$;
create function delete_own_account() returns void language sql security definer set search_path='' as $$delete from auth.users where id=(select auth.uid())$$;
revoke execute on function delete_own_account() from public, anon;
create trigger on_signup after insert on auth.users for each row execute function new_profile();
insert into auth.users(id,email,email_confirmed_at) select gen_random_uuid(),'u'||n||'@example.test',now() from generate_series(1,50) n;
insert into auth.identities(user_id,provider,provider_id) select id,'google',email from auth.users;
update profiles set salt=encode(extensions.gen_random_bytes(16),'base64'), validator=E'line\n\ttab\\slash é';
insert into credentials(user_id,password,meta) select id,encode(extensions.gen_random_bytes(40),'base64'),'{"a":"\\n"}' from auth.users, generate_series(1,20);
SQL
psql "$(url old)" -Xq -f "$here/../migrations/20261215153158_sponsorship.sql" >/dev/null
export PRIVE_BACKUP_DIR="$tmp/backup"
before=$(pg_dump "$(url old)" | grep -v restrict | shasum)
DB_URL=$(url old) bash "$here/move-project.sh" backup
[ "$before" = "$(pg_dump "$(url old)" | grep -v restrict | shasum)" ] && echo "PASS old project unchanged"
DB_URL=$(url new) bash "$here/move-project.sh" restore
if DB_URL=$(url new) bash "$here/move-project.sh" restore 2>/dev/null; then echo "FAIL overwrote target"; exit 1; else echo "PASS refuses a non-empty target"; fi
if DB_URL=$(url old) bash "$here/move-project.sh" restore 2>/dev/null; then echo "FAIL accepted old"; exit 1; else echo "PASS refuses the old project"; fi
n=$(psql "$(url new)" -XAtq -v ON_ERROR_STOP=1 -c "insert into auth.users(id,email) values(gen_random_uuid(),'new@example.test')" -c "insert into credentials(user_id,password) select id,'x' from auth.users where email='new@example.test'" -c "select count(*) from profiles")
[ "$n" = 51 ] && echo "PASS sign-up trigger and ID sequence work after the move"

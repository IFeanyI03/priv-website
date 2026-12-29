#!/usr/bin/env bash
# Copy Privé to a new Supabase project, keeping user IDs and vault data exact.
#   bash move-project.sh backup    reads the OLD project, changes nothing there
#   bash move-project.sh restore   fills the NEW, empty project and verifies it
# Backups hold emails and encrypted vaults. Keep them private; never commit them.
set -euo pipefail
umask 077
DIR="${PRIVE_BACKUP_DIR:-$HOME/prive-supabase-backup}"
fail() { echo "Error: $*" >&2; exit 1; }

connect() {
    if [ -n "${DB_URL:-}" ]; then URL="$DB_URL"; else
        echo "Paste the $1 project's Session pooler connection string (Dashboard > Connect)."
        echo "Leave [YOUR-PASSWORD] in it; the password is asked for separately."
        read -r URL
        read -rsp "$1 database password: " PGPASSWORD; echo
        export PGPASSWORD
        # Drop whatever sits in the password position.
        URL=$(printf '%s' "$URL" | sed -E 's#^(postgres(ql)?://[^:/@]+):.*@#\1@#')
        export PGSSLMODE=require
    fi
    q "select 1" >/dev/null || fail "could not connect to the $1 project"
}
q() { psql "$URL" -XAtq -v ON_ERROR_STOP=1 -c "$1"; }

# Row hashes, security rules and permissions, in a form that can be diffed.
fingerprint() {
    local t
    for t in $(q "select format('%I.%I',schemaname,tablename) from pg_tables
                  where schemaname in ('public','sponsorship') order by 1"); do
        q "select 'rows $t '||count(*)||' '||coalesce(md5(string_agg(h,'' order by h)),'-')
           from (select md5(x::text) h from $t x) s"
    done
    q "select 'users '||count(*)||' '||coalesce(md5(string_agg(id::text||coalesce(email,''),'' order by id)),'-') from auth.users"
    q "select 'identities '||count(*)||' '||coalesce(md5(string_agg(user_id::text||provider||provider_id,'' order by user_id,provider,provider_id)),'-') from auth.identities"
    q "select 'rls '||c.oid::regclass||' '||relrowsecurity||' '||relforcerowsecurity from pg_class c
       where relkind in ('r','p') and relnamespace in (select oid from pg_namespace where nspname in ('public','sponsorship')) order by 1"
    q "select 'policy '||md5(row(p.*)::text)||' '||schemaname||'.'||tablename||' '||policyname from pg_policies p
       where schemaname in ('public','sponsorship') order by 1"
    q "select 'function '||p.oid::regprocedure||' '||md5(pg_get_functiondef(p.oid)) from pg_proc p
       where prokind in ('f','p') and pronamespace in (select oid from pg_namespace where nspname in ('public','sponsorship'))
       and proname <> 'rls_auto_enable'
       and not exists (select from pg_depend d where d.objid=p.oid and d.deptype='e') order by 1"
    q "select 'trigger '||tgrelid::regclass||' '||md5(pg_get_triggerdef(t.oid)) from pg_trigger t join pg_class c on c.oid=tgrelid
       where not tgisinternal and relnamespace in (select oid from pg_namespace where nspname in ('public','sponsorship','auth')) order by 1"
    # What the API roles can do matters more than how the grant was written.
    q "select 'access '||r||' '||c.oid::regclass||' '||concat_ws(',',
         case when has_table_privilege(r,c.oid,'select') then 'select' end, case when has_table_privilege(r,c.oid,'insert') then 'insert' end,
         case when has_table_privilege(r,c.oid,'update') then 'update' end, case when has_table_privilege(r,c.oid,'delete') then 'delete' end)
       from pg_class c, unnest(array['anon','authenticated','service_role']) r where relkind in ('r','p','v','m')
       and relnamespace in (select oid from pg_namespace where nspname in ('public','sponsorship')) order by 1"
    q "select 'execute '||r||' '||p.oid::regprocedure||' '||has_function_privilege(r,p.oid,'execute')
       from pg_proc p, unnest(array['anon','authenticated','service_role']) r
       where pronamespace in (select oid from pg_namespace where nspname in ('public','sponsorship')) and proname <> 'rls_auto_enable'
       and not exists (select from pg_depend d where d.objid=p.oid and d.deptype='e') order by 1"
}

backup() {
    [ ! -e "$DIR" ] || fail "$DIR already exists. Move it, or set PRIVE_BACKUP_DIR."
    connect OLD
    mkdir -p "$DIR/partial"; local out="$DIR/partial" schemas=(-n public) tables=(-t 'public.*' -t auth.users -t auth.identities) s
    for s in sponsorship supabase_migrations; do
        if [ "$(q "select count(*) from pg_namespace where nspname='$s'")" = 1 ]; then
            schemas+=(-n "$s"); tables+=(-t "$s.*")
        fi
    done
    printf '%s' "$URL" > "$out/source-url"
    q "select format('create extension if not exists %I with schema %I;',extname,nspname) from pg_extension e
       join pg_namespace n on n.oid=extnamespace where nspname in ('public','extensions') order by 1" > "$out/extensions.sql"
    # Make it safe for a new project: public exists, and postgres cannot act as supabase_admin.
    pg_dump "$URL" --schema-only --no-owner "${schemas[@]}" | sed -E \
        -e 's/^CREATE SCHEMA /CREATE SCHEMA IF NOT EXISTS /' \
        -e 's/^CREATE FUNCTION /CREATE OR REPLACE FUNCTION /' \
        -e 's/^(ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin .*)$/-- \1/' > "$out/schema.sql"
    # Triggers on auth.users are outside the public schema, so a schema dump misses them.
    q "set search_path=''; select pg_get_triggerdef(t.oid)||';' from pg_trigger t where not tgisinternal
       and tgrelid in ('auth.users'::regclass,'auth.identities'::regclass)" > "$out/auth-triggers.sql"
    pg_dump "$URL" --data-only --no-owner "${tables[@]}" > "$out/data.sql"
    fingerprint > "$out/fingerprint.txt"
    mv "$out"/* "$DIR/"; rmdir "$out"
    echo; echo "Backup saved in $DIR"
    grep -E '^(rows|users|identities) ' "$DIR/fingerprint.txt" | awk '{ if ($1=="rows") print "  "$2": "$3; else print "  "$1": "$2 }'
    for s in storage.objects:"stored files" cron.job:"scheduled jobs" vault.secrets:"Vault secrets" auth.mfa_factors:"MFA factors"; do
        [ -n "$(q "select to_regclass('${s%%:*}')")" ] || continue
        n=$(q "select count(*) from ${s%%:*}" 2>/dev/null || echo unknown)
        [ "$n" = 0 ] || echo "  NOT COPIED: ${s#*:} ($n)"
    done
}

restore() {
    [ -f "$DIR/fingerprint.txt" ] || fail "no finished backup in $DIR. Run backup first."
    connect NEW
    [ "$URL" != "$(cat "$DIR/source-url")" ] || fail "that is the OLD project"
    [ "$(q "select (select count(*) from auth.users)+(select count(*) from pg_tables where schemaname in ('public','sponsorship'))")" = 0 ] ||
        fail "the target already has users or tables. Use a new, empty project."
    # New projects grant API roles access to every new object. Clear that first so
    # the copy gets only the old project's grants, which schema.sql then restores.
    cat > "$DIR/reset-grants.sql" <<'SQL'
alter default privileges in schema public revoke all on tables from anon, authenticated, service_role;
alter default privileges in schema public revoke all on sequences from anon, authenticated, service_role;
alter default privileges in schema public revoke all on functions from anon, authenticated, service_role;
SQL
    # One transaction: any error leaves the new project empty.
    psql "$URL" -Xq -v ON_ERROR_STOP=1 --single-transaction \
        -f "$DIR/extensions.sql" -f "$DIR/reset-grants.sql" -f "$DIR/schema.sql" \
        -c "set session_replication_role = replica" -f "$DIR/data.sql" \
        -c "set session_replication_role = origin" -f "$DIR/auth-triggers.sql" >/dev/null
    fingerprint > "$DIR/fingerprint-new.txt"
    if diff "$DIR/fingerprint.txt" "$DIR/fingerprint-new.txt"; then
        echo "Verified: users, rows, security rules, functions and permissions match."
    else
        fail "restored, but the differences above need review before you switch (< old, > new)"
    fi
}

case "${1:-}" in backup) backup;; restore) restore;; *) sed -n '2,6p' "$0"; exit 1;; esac

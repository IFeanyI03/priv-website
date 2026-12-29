-- Lets someone locked out by wrong PINs ask for fresh tries. An approval never
-- reveals or changes the PIN: it only ends the wait in their extension, once.
--
-- To approve: Supabase dashboard > Table Editor > pin_unlock_requests, match the
-- code AND the sender's address with the row's email, then set status to approved.
begin;
create table public.pin_unlock_requests (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users on delete cascade,
    email text,
    code text not null unique,
    status text not null default 'pending'
        check (status in ('pending', 'approved', 'declined', 'used', 'expired')),
    created_at timestamptz not null default clock_timestamp(),
    decided_at timestamptz
);
create unique index pin_unlock_requests_open on public.pin_unlock_requests (user_id)
    where status in ('pending', 'approved');
create index pin_unlock_requests_user on public.pin_unlock_requests (user_id, created_at desc);

-- No policies: people reach this table only through the two functions below.
alter table public.pin_unlock_requests enable row level security;
revoke all on public.pin_unlock_requests from public, anon, authenticated;

create function public.pin_unlock_decided() returns trigger
language plpgsql set search_path = '' as $$
begin
    if new.status in ('approved', 'declined') and new.status is distinct from old.status then
        new.decided_at = now();
    end if;
    return new;
end $$;
create trigger pin_unlock_decided before update on public.pin_unlock_requests
    for each row execute function public.pin_unlock_decided();

create function public.request_pin_unlock() returns text
language plpgsql security definer set search_path = '' as $$
declare
    me uuid := auth.uid();
    result text;
begin
    if me is null then raise exception 'Not signed in'; end if;
    perform pg_advisory_xact_lock(hashtextextended(me::text, 0));
    update public.pin_unlock_requests set status = 'expired'
        where user_id = me and (
            (status = 'approved' and decided_at < now() - interval '1 day') or
            (status = 'pending' and created_at < now() - interval '7 days'));
    select code into result from public.pin_unlock_requests
        where user_id = me and status in ('pending', 'approved');
    if result is not null then return result; end if;
    if (select count(*) from public.pin_unlock_requests
        where user_id = me and created_at > now() - interval '1 day') >= 3 then
        raise exception 'Too many requests';
    end if;
    result := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
    result := substr(result, 1, 4) || '-' || substr(result, 5);
    insert into public.pin_unlock_requests (user_id, email, code)
        values (me, (select u.email from auth.users u where u.id = me), result);
    return result;
end $$;

-- Uses up an approval. Works once, within a day of being approved.
create function public.claim_pin_unlock() returns text
language plpgsql security definer set search_path = '' as $$
declare
    me uuid := auth.uid();
    result text;
begin
    if me is null then raise exception 'Not signed in'; end if;
    update public.pin_unlock_requests set status = 'used'
        where user_id = me and status = 'approved' and decided_at > now() - interval '1 day';
    if found then return 'approved'; end if;
    select status into result from public.pin_unlock_requests
        where user_id = me order by created_at desc limit 1;
    -- Still marked approved here means it was approved over a day ago.
    return case result when 'approved' then 'expired' else coalesce(result, 'none') end;
end $$;

revoke all on function public.pin_unlock_decided(), public.request_pin_unlock(), public.claim_pin_unlock()
    from public, anon, authenticated;
grant execute on function public.request_pin_unlock(), public.claim_pin_unlock() to authenticated;
commit;

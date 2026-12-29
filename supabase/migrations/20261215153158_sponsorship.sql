-- Sandbox only. No references to auth.users, profiles, or vault tables.
begin;
create schema sponsorship;
revoke all on schema sponsorship from public, anon, authenticated;
grant usage on schema sponsorship to service_role;

create table sponsorship.advertisers (
    id uuid primary key default gen_random_uuid(),
    name text not null check (length(name) between 1 and 32)
);
create table sponsorship.campaigns (
    id uuid primary key default gen_random_uuid(),
    advertiser uuid not null references sponsorship.advertisers,
    starts timestamptz not null,
    ends timestamptz not null check (ends > starts),
    active boolean not null default false,
    cpm_micros bigint not null check (cpm_micros between 1000 and 1000000000 and cpm_micros % 1000 = 0),
    share_bps int not null default 4000 check (share_bps between 0 and 10000),
    budget_micros bigint not null check (budget_micros >= 0),
    spent_micros bigint not null default 0 check (spent_micros between 0 and budget_micros),
    reserved_micros bigint not null default 0 check (reserved_micros between 0 and budget_micros - spent_micros),
    min_percent int not null default 70 check (min_percent between 1 and 99),
    min_ms int not null default 1000 check (min_ms between 250 and 60000),
    daily_views int not null default 10 check (daily_views between 1 and 1000),
    cooldown_seconds int not null default 60 check (cooldown_seconds >= 30)
);
create index campaigns_advertiser on sponsorship.campaigns(advertiser);
create table sponsorship.advertisements (
    id uuid primary key default gen_random_uuid(),
    campaign uuid not null references sponsorship.campaigns,
    title text not null check (length(title) between 1 and 48),
    description text not null check (length(description) between 1 and 96),
    logo text not null check (logo = 'https://prive-extension.com/sponsors/sample.png'),
    banner text check (banner = 'https://prive-extension.com/sponsors/banner.png'),
    destination text check (destination = 'https://prive-extension.com/how-to-use'),
    unique (campaign, id)
);
create table sponsorship.accounts (
    id text primary key check (id ~ '^[a-f0-9]{64}$'),
    daily_limit bigint not null default 100000 check (daily_limit >= 0),
    last_serve timestamptz,
    window_start timestamptz not null default now(),
    requests int not null default 0
);
create table sponsorship.preferences (
    account text primary key references sponsorship.accounts,
    ads boolean not null default false,
    rewards boolean not null default false check (not rewards or ads),
    glow boolean not null default false check (not glow or rewards)
);
create table sponsorship.nonces (
    nonce uuid primary key,
    created timestamptz not null default now()
);
create index nonce_age on sponsorship.nonces(created);
create table sponsorship.impressions (
    token uuid primary key default gen_random_uuid(),
    account text not null references sponsorship.accounts,
    campaign uuid not null,
    ad uuid not null,
    foreign key (campaign, ad) references sponsorship.advertisements(campaign, id),
    issued timestamptz not null,
    expires timestamptz not null check (expires > issued),
    -- Privé accepts a viewability report before a provider confirms any revenue.
    accepted timestamptz check (accepted >= issued and accepted < expires),
    provider text not null default 'direct' check (provider = 'direct'),
    placement text not null default 'native-popup' check (placement = 'native-popup'),
    provider_impression_id text check (provider_impression_id ~ '^[A-Za-z0-9_-]{1,128}$'),
    unique (provider, provider_impression_id),
    confirmed_at timestamptz check (confirmed_at >= accepted),
    reversed_at timestamptz check (reversed_at >= coalesce(confirmed_at, accepted)),
    check ((provider_impression_id is not null) = (confirmed_at is not null or reversed_at is not null)),
    check (provider_impression_id is null or accepted is not null),
    -- The fixed-price quote survives a reversal. Settled amounts are null until
    -- a report, zero for rejected or reversed receipts, and exact on verification.
    revenue bigint not null check (revenue > 0),
    reward bigint not null check (reward between 0 and revenue),
    status text generated always as (
        case when accepted is null then 'issued' when reversed_at is not null then 'reversed'
             when confirmed_at is not null then 'confirmed' else 'pending' end) stored,
    gross_revenue bigint generated always as (
        case when reversed_at is not null then 0 when confirmed_at is not null then revenue end) stored,
    user_reward bigint generated always as (
        case when reversed_at is not null then 0 when confirmed_at is not null then reward end) stored,
    publisher_revenue bigint generated always as (
        case when reversed_at is not null then 0 when confirmed_at is not null then revenue - reward end) stored,
    min_percent int not null check (min_percent between 1 and 99),
    min_ms int not null check (min_ms between 250 and 60000),
    viewed_percent numeric check (viewed_percent > min_percent and viewed_percent <= 100),
    viewed_ms int check (viewed_ms between min_ms and 120000),
    check ((accepted is null) = (viewed_percent is null) and (accepted is null) = (viewed_ms is null))
);
create index impressions_daily on sponsorship.impressions(account, campaign, accepted desc);
create index impressions_owner on sponsorship.impressions(account, accepted desc);
create index impressions_creative on sponsorship.impressions(campaign, ad);
create table sponsorship.clicks (
    token uuid primary key references sponsorship.impressions,
    clicked timestamptz not null default now()
);
create table sponsorship.transactions (
    id bigint generated always as identity primary key,
    token uuid not null references sponsorship.impressions,
    status text not null check (status in ('pending','confirmed','reversed','withdrawn')),
    micros bigint not null check (micros > 0),
    created timestamptz not null default clock_timestamp(),
    unique (token, status)
);
-- Serialize transitions against the parent impression. A withdrawal is a
-- future full-lot settlement. No public API is allowed to perform it.
create function sponsorship.validate_entry() returns trigger language plpgsql
set search_path = pg_catalog, sponsorship as $$
declare
    amount bigint;
    receipt_status text;
    prior text;
begin
    if tg_op <> 'INSERT' then raise exception 'Append only'; end if;
    select reward, status into strict amount, receipt_status from impressions
        where token = new.token and accepted is not null for update;
    select status into prior from transactions where token = new.token order by id desc limit 1;
    if amount <> new.micros or receipt_status <> (case when new.status='withdrawn' then 'confirmed' else new.status end)
    or not (
        (prior is null and new.status = 'pending') or
        (coalesce(prior,'') = 'pending' and new.status in ('confirmed','reversed')) or
        (coalesce(prior,'') = 'confirmed' and new.status in ('reversed','withdrawn'))
    ) then raise exception 'Invalid transition'; end if;
    return new;
end $$;
create trigger ledger_guard before insert or update or delete on sponsorship.transactions
    for each row execute function sponsorship.validate_entry();

do $$
declare r record;
begin
    for r in select tablename from pg_tables where schemaname = 'sponsorship' loop
        execute format('alter table sponsorship.%I enable row level security', r.tablename);
    end loop;
end $$;
-- Default-deny RLS. Only the server's bypass-RLS role can reach the schema.
revoke all on all tables in schema sponsorship from public, anon, authenticated, service_role;
grant select on all tables in schema sponsorship to service_role;
grant insert on sponsorship.nonces, sponsorship.accounts, sponsorship.preferences,
    sponsorship.impressions, sponsorship.clicks, sponsorship.transactions to service_role;
grant update on sponsorship.accounts, sponsorship.preferences to service_role;
grant update(spent_micros, reserved_micros) on sponsorship.campaigns to service_role;
grant update(accepted, expires, viewed_percent, viewed_ms, provider_impression_id, confirmed_at, reversed_at)
    on sponsorship.impressions to service_role;
grant usage on all sequences in schema sponsorship to service_role;

create function public.sponsorship_request(actor text, operation text, nonce_id uuid, payload jsonb)
returns jsonb language plpgsql security invoker set search_path = pg_catalog, sponsorship as $$
declare
    a accounts;
    pref preferences;
    c campaigns;
    adrow advertisements;
    ticket impressions;
    t timestamptz;
    midnight timestamptz;
    amount bigint;
    earned bigint;
    percent_seen numeric;
    elapsed_ms numeric;
    output jsonb;
begin
    insert into accounts(id) values(actor) on conflict do nothing;
    select * into strict a from accounts where id = actor for update;
    t := clock_timestamp();
    midnight := date_trunc('day', t, 'UTC');
    if t >= a.window_start + interval '1 minute' then
        a.requests := 0;
        a.window_start := t;
    end if;
    if a.requests >= 30 then return '{"error":"rate"}'; end if;
    update accounts set requests = a.requests + 1, window_start = a.window_start where id = actor;
    insert into nonces(nonce) values(nonce_id) on conflict do nothing;
    if not found then return '{"error":"replay"}'; end if;
    insert into preferences(account) values(actor) on conflict do nothing;
    select * into strict pref from preferences where account = actor;
    if operation = 'configure' then
        update preferences set ads = (payload->>'ads')::boolean, rewards = (payload->>'rewards')::boolean,
            glow = (payload->>'glow')::boolean where account = actor returning * into pref;
        update impressions set expires = greatest(issued + interval '1 microsecond', t)
            where account = actor and accepted is null and expires > t;
    end if;
    if operation in ('settings','configure') then return to_jsonb(pref) - 'account'; end if;
    if operation = 'balance' then
        with latest as (
            select distinct on (i.token) l.status, l.micros
            from impressions i join transactions l using(token)
            where i.account = actor order by i.token, l.id desc
        ) select jsonb_build_object(
            'available', coalesce(sum(micros) filter (where status='confirmed'),0),
            'pending', coalesce(sum(micros) filter (where status='pending'),0),
            'lifetime', coalesce(sum(micros) filter (where status in ('confirmed','withdrawn')),0),
            'eligible', false) into output from latest;
        return output;
    end if;
    if operation = 'history' then
        select coalesce(jsonb_agg(x), '[]') into output from (
            select i.accepted, i.campaign, i.provider, i.placement, i.status,
                coalesce(i.user_reward, i.reward) as reward, coalesce((
                select jsonb_agg(jsonb_build_object('status',l.status,'at',l.created,'micros',l.micros)
                    order by l.id) from transactions l where l.token=i.token
            ),'[]') as entries from impressions i where i.account=actor and i.accepted is not null
            order by i.accepted desc limit 50
        ) x;
        return output;
    end if;
    if not pref.ads then return '{"error":"disabled"}'; end if;
    if operation = 'serve' then
        if a.last_serve > t - interval '5 seconds' then return 'null'; end if;
        update accounts set last_serve=t where id=actor;
        select * into c from campaigns k where active and starts <= t and ends > t + min_ms * interval '1 millisecond'
            and budget_micros - spent_micros - reserved_micros >= cpm_micros/1000
            and exists (select 1 from advertisements where campaign=k.id)
            and not exists (select 1 from impressions where account=actor and campaign=k.id
                and accepted > t - k.cooldown_seconds * interval '1 second')
            and (select count(*) from impressions where account=actor and campaign=k.id and accepted>=midnight) < daily_views
            order by ends, id limit 1;
        if not found then return 'null'; end if;
        select * into strict adrow from advertisements where campaign=c.id order by id limit 1;
        amount := c.cpm_micros/1000;
        earned := case when pref.rewards then amount*c.share_bps/10000 else 0 end;
        if earned + coalesce((select sum(reward) from impressions
            where account=actor and accepted>=midnight and status <> 'reversed'),0)
            > a.daily_limit then return 'null'; end if;
        update impressions set expires=t where account=actor and accepted is null and expires>t and issued<t;
        insert into impressions(account,campaign,ad,issued,expires,revenue,reward,min_percent,min_ms)
            values(actor,c.id,adrow.id,t,least(c.ends,t+interval '2 minutes'),amount,earned,c.min_percent,c.min_ms)
            returning * into ticket;
        return (to_jsonb(adrow) - 'campaign') || jsonb_build_object(
            'token',ticket.token,'campaignId',c.id,'advertiser',(select name from advertisers where id=c.advertiser),
            'label','Sponsored','percent',c.min_percent,'duration',c.min_ms,
            'expires',floor(extract(epoch from ticket.expires)*1000),'reward',earned);
    end if;
    if operation is null or operation not in ('impression','click') or
        not coalesce((payload->>'token') ~ '^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$',false)
        then return '{"error":"invalid"}'; end if;
    select * into ticket from impressions where account=actor and token=(payload->>'token')::uuid for update;
    if not found then return '{"error":"unknown"}'; end if;
    if operation = 'impression' and ticket.accepted is not null then
        return jsonb_build_object('status','duplicate','reward',coalesce(ticket.user_reward, ticket.reward));
    end if;
    select * into strict c from campaigns where id=ticket.campaign for update;
    t := clock_timestamp();
    midnight := date_trunc('day', t, 'UTC');
    if not c.active or t < c.starts or t >= c.ends or t >= ticket.expires then return '{"error":"expired"}'; end if;
    if operation = 'click' then
        if payload - 'token' <> '{}'::jsonb then return '{"error":"invalid"}'; end if;
        if not exists (select 1 from advertisements where id=ticket.ad and destination is not null)
            then return '{"error":"no destination"}'; end if;
        insert into clicks(token) values(ticket.token) on conflict do nothing;
        return '{"recorded":true}';
    end if;
    if payload - array['token','percent','duration'] <> '{}'::jsonb
        or jsonb_typeof(payload->'percent') is distinct from 'number'
        or jsonb_typeof(payload->'duration') is distinct from 'number'
        then return '{"error":"invalid"}'; end if;
    percent_seen := (payload->>'percent')::numeric;
    elapsed_ms := (payload->>'duration')::numeric;
    if ticket.min_percent <> c.min_percent or ticket.min_ms <> c.min_ms
        or percent_seen <= c.min_percent or percent_seen > 100
        or elapsed_ms not between c.min_ms and 120000 or elapsed_ms <> trunc(elapsed_ms)
        or elapsed_ms > extract(epoch from (t - ticket.issued)) * 1000
        or ticket.revenue <> c.cpm_micros/1000
        or ticket.reward <> (case when pref.rewards then ticket.revenue*c.share_bps/10000 else 0 end)
        then return '{"error":"invalid"}'; end if;
    if (select count(*) from impressions where account=actor and campaign=c.id and accepted>=midnight) >= c.daily_views
        or exists(select 1 from impressions where account=actor and campaign=c.id and
            accepted > t - c.cooldown_seconds * interval '1 second')
        then return '{"error":"frequency"}'; end if;
    if ticket.reward + coalesce((select sum(reward) from impressions
        where account=actor and accepted>=midnight and status <> 'reversed'),0)
        > a.daily_limit then return '{"error":"daily"}'; end if;
    update campaigns set reserved_micros=reserved_micros+ticket.revenue where id=c.id
        and budget_micros-spent_micros-reserved_micros>=ticket.revenue;
    if not found then return '{"error":"budget"}'; end if;
    update impressions set accepted=t, viewed_percent=percent_seen, viewed_ms=elapsed_ms::int
        where token=ticket.token;
    if ticket.reward > 0 then
        insert into transactions(token,status,micros) values(ticket.token,'pending',ticket.reward);
    end if;
    return jsonb_build_object('status','pending','reward',ticket.reward);
end $$;
revoke all on function public.sponsorship_request(text,text,uuid,jsonb) from public, anon, authenticated;
grant execute on function public.sponsorship_request(text,text,uuid,jsonb) to service_role;

-- Called only by a trusted report processor. The extension can never choose the
-- provider's receipt, change the ticket's owner or submit a settlement amount.
create function public.sponsorship_reconcile(receipt_token uuid, source_provider text, impression_id text,
    decision text, gross_micros bigint)
returns jsonb language plpgsql security invoker set search_path = pg_catalog, sponsorship as $$
declare
    ticket impressions;
    result jsonb;
begin
    if source_provider is distinct from 'direct' or impression_id is null
        or impression_id !~ '^[A-Za-z0-9_-]{1,128}$'
        or decision is null or decision not in ('confirmed','reversed') or gross_micros is null
        then return '{"error":"invalid"}'; end if;

    select * into ticket from impressions where token=receipt_token and provider=source_provider for update;
    if not found or ticket.accepted is null then return '{"error":"unknown"}'; end if;
    if gross_micros <> (case when decision='confirmed' then ticket.revenue else 0 end)
        then return '{"error":"amount"}'; end if;
    if ticket.provider_impression_id is not null and ticket.provider_impression_id <> impression_id
        then return '{"error":"conflict"}'; end if;

    result := jsonb_build_object('status',decision,'reward',case when decision='confirmed' then ticket.reward else 0 end);
    if ticket.status=decision then return result; end if;
    if ticket.status='reversed' or exists (
        select 1 from transactions where token=receipt_token and status='withdrawn'
    ) then return '{"error":"conflict"}'; end if;

    -- A unique index also arbitrates concurrent attempts to use one receipt on
    -- two different tickets. Keep the binding even after a chargeback.
    begin
        update impressions set provider_impression_id=impression_id,
            confirmed_at=case when decision='confirmed' then clock_timestamp() else confirmed_at end,
            reversed_at=case when decision='reversed' then clock_timestamp() end
            where token=receipt_token;
    exception when unique_violation then
        return '{"error":"conflict"}';
    end;
    if ticket.status='confirmed' then
        update campaigns set spent_micros=spent_micros-ticket.revenue where id=ticket.campaign;
    else
        update campaigns set reserved_micros=reserved_micros-ticket.revenue,
            spent_micros=spent_micros+gross_micros where id=ticket.campaign;
    end if;
    if ticket.reward > 0 then
        insert into transactions(token,status,micros) values(receipt_token,decision,ticket.reward);
    end if;
    return result;
end $$;
revoke all on function public.sponsorship_reconcile(uuid,text,text,text,bigint) from public, anon, authenticated;
grant execute on function public.sponsorship_reconcile(uuid,text,text,text,bigint) to service_role;
commit;

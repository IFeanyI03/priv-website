begin;
set search_path = sponsorship, public;
insert into advertisers(name) values('Example');
insert into campaigns(advertiser,starts,ends,active,cpm_micros,budget_micros)
    select id,now()-interval '2 hours',now()+interval '1 hour',true,3000000,6000 from advertisers;
insert into advertisements(campaign,title,description,logo,destination)
    select id,'Title','Short copy','https://prive-extension.com/sponsors/sample.png',
      'https://prive-extension.com/how-to-use' from campaigns;
do $$
begin
    assert not has_function_privilege('authenticated','public.sponsorship_request(text,text,uuid,jsonb)','execute');
    assert not has_function_privilege('anon','public.sponsorship_reconcile(uuid,text,text,text,bigint)','execute');
    assert not has_function_privilege('authenticated','public.sponsorship_reconcile(uuid,text,text,text,bigint)','execute');
    assert not has_schema_privilege('anon','sponsorship','usage');
    assert not has_table_privilege('authenticated','sponsorship.transactions','insert');
    assert not has_table_privilege('service_role','sponsorship.transactions','update');
    assert not exists (select 1 from pg_class where relnamespace='sponsorship'::regnamespace
        and relkind='r' and not relrowsecurity);
end $$;
create function pg_temp.api(op text, args jsonb default '{}', who text default 'a') returns jsonb
language sql as 'select public.sponsorship_request(repeat(who,64),op,gen_random_uuid(),args)';
set local role service_role;
do $$
declare
    prefs jsonb := '{"ads":true,"rewards":true,"glow":false}';
    ad jsonb;
    first_token uuid;
    second_token uuid;
    expired_token uuid;
    no_reward_token uuid;
    ev jsonb;
    history jsonb;
    nonce uuid := gen_random_uuid();
begin
    assert pg_temp.api('serve')->>'error'='disabled';
    perform pg_temp.api('configure',prefs);
    perform pg_temp.api('configure',prefs,'b');
    perform pg_temp.api('configure',prefs,'c');
    perform pg_temp.api('configure',prefs,'d');
    perform pg_temp.api('configure','{"ads":true,"rewards":false,"glow":false}','e');
    ad := pg_temp.api('serve');
    first_token := (ad->>'token')::uuid;
    second_token := (pg_temp.api('serve','{}','b')->>'token')::uuid;
    expired_token := (pg_temp.api('serve','{}','d')->>'token')::uuid;
    no_reward_token := (pg_temp.api('serve','{}','e')->>'token')::uuid;
    assert ad @> '{"reward":1200,"percent":70,"duration":1000}';
    assert pg_temp.api('serve')='null'::jsonb;
    ev := jsonb_build_object('token',first_token,'duration',1000,'percent',70.01);
    assert pg_temp.api('impression',ev)->>'error'='invalid';
    assert pg_temp.api('impression',ev,'b')->>'error'='unknown';
    perform pg_temp.api('click',jsonb_build_object('token',first_token));
    perform pg_temp.api('click',jsonb_build_object('token',first_token));
    assert (select count(*) from sponsorship.clicks)=1;
    assert pg_temp.api('balance') @> '{"pending":0,"available":0,"lifetime":0}';
    assert sponsorship_reconcile(first_token,'direct','imp_A','confirmed',3000)->>'error'='unknown';
    perform pg_sleep(1.05);
    assert pg_temp.api('impression',ev || '{"percent":70}'::jsonb)->>'error'='invalid';
    assert pg_temp.api('impression',ev || '{"percent":100.1}'::jsonb)->>'error'='invalid';
    assert pg_temp.api('impression',ev || '{"duration":999}'::jsonb)->>'error'='invalid';
    assert pg_temp.api('impression',ev || '{"duration":1000.1}'::jsonb)->>'error'='invalid';
    assert pg_temp.api('impression',ev || '{"reward":90000}'::jsonb)->>'error'='invalid';
    assert pg_temp.api('impression',ev || '{"status":"confirmed"}'::jsonb)->>'error'='invalid';
    assert pg_temp.api('impression',ev)='{"status":"pending","reward":1200}'::jsonb;
    assert pg_temp.api('impression',ev)->>'status'='duplicate';
    assert pg_temp.api('balance') @> '{"pending":1200,"available":0,"lifetime":0}';
    assert pg_temp.api('balance','{}','b') @> '{"pending":0,"available":0,"lifetime":0}';
    history := pg_temp.api('history')->0;
    assert history @> '{"status":"pending","reward":1200,"provider":"direct","placement":"native-popup"}';
    assert jsonb_array_length(history->'entries')=1;
    assert (select reserved_micros=3000 and spent_micros=0 from sponsorship.campaigns);
    assert (select viewed_percent=70.01 and viewed_ms=1000 and gross_revenue is null
        and provider_impression_id is null from sponsorship.impressions where token=first_token);
    -- The ledger cannot be confirmed without a receipt, even by an accidental direct write.
    begin
        insert into sponsorship.transactions(token,status,micros) values(first_token,'confirmed',1200);
        raise exception 'missing failure';
    exception when raise_exception then
        assert sqlerrm='Invalid transition';
    end;
    update sponsorship.accounts set last_serve=null where id=repeat('a',64);
    assert pg_temp.api('serve')='null'::jsonb;
    update sponsorship.accounts set daily_limit=10 where id=repeat('b',64);
    ev := ev || jsonb_build_object('token',second_token);
    assert pg_temp.api('impression',ev,'b')->>'error'='daily';
    update sponsorship.accounts set daily_limit=100000 where id=repeat('b',64);
    assert pg_temp.api('impression',ev,'b')->>'status'='pending';
    ev := ev || jsonb_build_object('token',expired_token);
    assert pg_temp.api('impression',ev,'d')->>'error'='budget';
    update sponsorship.impressions set expires=clock_timestamp() where token=expired_token;
    assert pg_temp.api('impression',ev,'d')->>'error'='expired';
    assert (select reserved_micros=6000 and spent_micros=0 from sponsorship.campaigns);

    assert sponsorship_reconcile(first_token,'other','imp_A','confirmed',3000)->>'error'='invalid';
    assert sponsorship_reconcile(first_token,'direct','bad/id','confirmed',3000)->>'error'='invalid';
    assert sponsorship_reconcile(first_token,'direct','imp_A','confirmed',3001)->>'error'='amount';
    assert sponsorship_reconcile(first_token,'direct','imp_A','confirmed',3000)='{"status":"confirmed","reward":1200}'::jsonb;
    assert sponsorship_reconcile(first_token,'direct','imp_A','confirmed',3000)->>'status'='confirmed';
    assert sponsorship_reconcile(first_token,'direct','another','confirmed',3000)->>'error'='conflict';
    assert sponsorship_reconcile(second_token,'direct','imp_A','confirmed',3000)->>'error'='conflict';
    assert (select reserved_micros=3000 and spent_micros=3000 from sponsorship.campaigns);
    assert (select gross_revenue=3000 and user_reward=1200 and publisher_revenue=1800
        from sponsorship.impressions where token=first_token);
    assert pg_temp.api('balance') @> '{"pending":0,"available":1200,"lifetime":1200}';
    assert pg_temp.api('balance','{}','b') @> '{"pending":1200,"available":0}';
    history := pg_temp.api('history')->0;
    assert history->>'status'='confirmed' and jsonb_array_length(history->'entries')=2;
    assert not (history ?| array['account','provider_impression_id','token']);
    -- Chargeback after confirmation vs. rejection before confirmation.
    assert sponsorship_reconcile(first_token,'direct','imp_A','reversed',3000)->>'error'='amount';
    assert sponsorship_reconcile(first_token,'direct','imp_A','reversed',0)='{"status":"reversed","reward":0}'::jsonb;
    assert sponsorship_reconcile(first_token,'direct','imp_A','reversed',0)->>'status'='reversed';
    assert sponsorship_reconcile(first_token,'direct','imp_A','confirmed',3000)->>'error'='conflict';
    assert sponsorship_reconcile(second_token,'direct','imp_A','confirmed',3000)->>'error'='conflict';
    assert sponsorship_reconcile(second_token,'direct','imp-B','reversed',0)->>'status'='reversed';
    assert (select count(*) from sponsorship.transactions)=5;
    assert (select reserved_micros=0 and spent_micros=0 from sponsorship.campaigns);
    assert pg_temp.api('balance') @> '{"pending":0,"available":0,"lifetime":0}';
    assert pg_temp.api('balance','{}','b') @> '{"pending":0,"available":0,"lifetime":0}';
    assert pg_temp.api('history')->0 @> '{"status":"reversed","reward":0}';
    assert (select gross_revenue=0 and user_reward=0 and publisher_revenue=0
        from sponsorship.impressions where token=first_token);

    -- Ads-only participation records verified publisher revenue without a wallet transaction.
    ev := ev || jsonb_build_object('token',no_reward_token);
    assert pg_temp.api('impression',ev,'e')='{"status":"pending","reward":0}'::jsonb;
    assert sponsorship_reconcile(no_reward_token,'direct','imp_E','confirmed',3000)='{"status":"confirmed","reward":0}'::jsonb;
    assert (select user_reward=0 and publisher_revenue=3000 from sponsorship.impressions where token=no_reward_token);
    assert pg_temp.api('history','{}','e')->0 @> '{"status":"confirmed","reward":0,"entries":[]}';
    assert not exists (select 1 from sponsorship.transactions where token=no_reward_token);
    assert pg_temp.api('balance','{}','e') @> '{"pending":0,"available":0,"lifetime":0}';

    perform public.sponsorship_request(repeat('b',64),'settings',nonce,'{}');
    assert public.sponsorship_request(repeat('b',64),'settings',nonce,'{}')->>'error'='replay';
    for i in 1..30 loop perform pg_temp.api('settings','{}','c'); end loop;
    assert pg_temp.api('settings','{}','c')->>'error'='rate';
end $$;
reset role;
-- A failed reconciliation must leave the original view and reservation pending.
create function pg_temp.stop_confirmation() returns trigger language plpgsql as $$
begin
    if new.status='confirmed' then raise exception 'simulation fault'; end if;
    return new;
end $$;
create trigger simulation_fault before insert on transactions
    for each row execute function pg_temp.stop_confirmation();
set local role service_role;
do $$
declare
    receipt uuid;
    ev jsonb;
begin
    perform pg_temp.api('configure','{"ads":true,"rewards":true,"glow":false}','f');
    receipt := (pg_temp.api('serve','{}','f')->>'token')::uuid;
    ev := jsonb_build_object('token',receipt,'duration',1000,'percent',100);
    perform pg_sleep(1.05);
    assert pg_temp.api('impression',ev,'f')->>'status'='pending';
    begin
        perform sponsorship_reconcile(receipt,'direct','imp_F','confirmed',3000);
        raise exception 'missing failure';
    exception when raise_exception then
        assert sqlerrm='simulation fault';
    end;
    assert (select reserved_micros=3000 and spent_micros=3000 from sponsorship.campaigns);
    assert pg_temp.api('balance','{}','f') @> '{"pending":1200,"available":0,"lifetime":0}';
    assert (select status='pending' and provider_impression_id is null and gross_revenue is null
        from sponsorship.impressions where token=receipt);
end $$;
reset role;
rollback;

-- Données fictives exclusivement ; aucune modification conservée.
begin;
create temporary table sync_test_state(actor uuid,tenant uuid,account uuid,device uuid,patient uuid);
insert into sync_test_state(actor,device,patient) values(gen_random_uuid(),gen_random_uuid(),gen_random_uuid());
insert into auth.users(id,email,email_confirmed_at,is_anonymous) select actor,'sync-owner@example.invalid',now(),false from sync_test_state;
select set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true) from sync_test_state;
select public.create_establishment('{"name":"Établissement fictif de synchronisation","type":"Autre","country":"Test","city":"Test","timezone":"UTC","services":["Service fictif"],"rooms":[],"roles":[],"levels":[{"name":"Niveau fictif","tone":"standard","delay":"0"}],"admin":{"email":"sync-owner@example.invalid","last_name":"Test","first_name":"Fictif","function":"Test"}}'::jsonb);
update sync_test_state set tenant=(public.get_owner_bootstrap()->>'establishment_id')::uuid, account=(public.get_owner_bootstrap()->>'account_id')::uuid;
-- Vérifie le flux après un curseur existant, pas seulement l'état SQL.
do $$
declare s record; staff uuid:=gen_random_uuid(); phone uuid:=gen_random_uuid(); claim uuid:=gen_random_uuid();
 key text:=encode(decode(repeat('07',32),'hex'),'base64'); page jsonb; cursor_before text;
 stamp text; snapshot jsonb; count_before bigint;
begin
 select * into s from sync_test_state;
 perform public.sync_identity(s.device,s.account,encode(decode(repeat('01',32),'hex'),'base64'),s.actor,null);
 page := public.sync_exchange(s.device,gen_random_uuid(),null,'[]'::jsonb,100);
 cursor_before := page->>'cursor';
 insert into public.accounts(id,establishment_id,updated_at,username,last_name,first_name,is_owner,status,
   activation_code_hash,activation_expires_at)
 values(staff,s.tenant,lpad((extract(epoch from now()+interval '1 hour')*1000)::bigint::text,15,'0')||'-0000-'||s.device,
   'ACTIVATION-FICTIVE','Fictif','Activation',false,'pending','empreinte-fictive',now()+interval '7 days');
 insert into private.staff_invitations(account_id,establishment_id,publisher_id,code_hash,expires_at,snapshot,
   claimed_by,claimed_at,sync_public_key)
 values(staff,s.tenant,s.actor,'empreinte-invitation-fictive',now()+interval '7 days','{}',claim,now(),key);
 -- L'enrôlement consomme un reçu lié à la clé et publie l'activation.
 perform public.sync_identity(phone,staff,key,null,claim);
 assert (select status from public.accounts where id=staff)='active';
 select updated_at into stamp from public.accounts where id=staff;
 assert stamp>(select lpad((extract(epoch from now()+interval '1 hour')*1000)::bigint::text,15,'0'));
 assert (select hlc from private.sync_field_versions where table_name='accounts' and row_id=staff and field='status')=stamp;
 page := public.sync_exchange(s.device,gen_random_uuid(),cursor_before,'[]'::jsonb,100);
 select x into snapshot from jsonb_array_elements(page->'snapshots') x where x->>'table'='accounts' and x->'row'->>'id'=staff::text;
 assert snapshot is not null,'Activation absente du flux administrateur';
 assert snapshot->'row'->>'status'='active';
 assert (select activation_code_hash is null and activation_expires_at is null from public.accounts where id=staff);
 assert not (snapshot->'row' ?| array['password_hash','activation_code_hash','activation_expires_at','auth_provider_id']);
 cursor_before := page->>'cursor';
 select count(*) into count_before from private.sync_feed;
 perform public.sync_identity(phone,staff,key,null,claim);
 assert (select count(*) from private.sync_feed)=count_before,'Un nouvel échange a republié l’activation';
 page := public.sync_exchange(s.device,gen_random_uuid(),cursor_before,'[]'::jsonb,100);
 assert jsonb_array_length(page->'snapshots')=0;
 assert not has_function_privilege('anon','private.sync_staff_activation(uuid,timestamptz)','execute');
 assert not has_function_privilege('authenticated','private.sync_staff_activation(uuid,timestamptz)','execute');
 -- Une suspension ne peut jamais être annulée par ce parcours.
 update public.accounts set status='disabled' where id=staff;
 perform private.sync_staff_activation(staff,now());
 assert (select status from public.accounts where id=staff)='disabled';
 assert (select count(*) from private.sync_feed)=count_before;
 begin
   perform public.sync_identity(gen_random_uuid(),staff,key,null,claim);
   raise exception 'Compte suspendu accepté';
 exception when insufficient_privilege then null;
 end;
end $$;
-- Rejouer la migration sur des comptes historiques vérifie le rattrapage.
create temporary table activation_backfill_fixture(id uuid,expected_status text,expected_feed boolean);
do $$
declare s record; staff uuid; state text; phone uuid; key text;
begin
 select * into s from sync_test_state;
 foreach state in array array['active','pending','disabled','deleted','revoked'] loop
   staff := gen_random_uuid(); phone := gen_random_uuid(); key := 'cle-fictive-'||staff;
   insert into public.accounts(id,establishment_id,updated_at,username,last_name,is_owner,status,deleted_at)
     values(staff,s.tenant,'bootstrap:test','FICTIF-'||staff,'Fictif',false,
       case when state in ('deleted','revoked') then 'active' else state end,
       case when state='deleted' then now() end);
   insert into private.staff_invitations(account_id,establishment_id,publisher_id,code_hash,expires_at,snapshot,
     claimed_by,claimed_at,sync_public_key,revoked_at)
     values(staff,s.tenant,s.actor,'fictif-'||staff,now()+interval '7 days','{}',gen_random_uuid(),now(),key,
       case when state='revoked' then now() end);
   insert into public.devices(id,establishment_id,account_id,public_key,platform,token_hash,enrolled_at,updated_at)
     values(phone,s.tenant,staff,key,'android','fictif',now(),'bootstrap:test');
   insert into activation_backfill_fixture values(staff,
     case when state in ('deleted','revoked') then 'active' else state end,state='active');
 end loop;
end $$;
\ir ../migrations/20261213223000_sync_staff_activation.sql
do $$
declare entry record;
begin
 for entry in select * from activation_backfill_fixture loop
   assert (select status from public.accounts where id=entry.id)=entry.expected_status;
   assert exists(select 1 from private.sync_feed where snapshot->>'table'='accounts'
     and snapshot->'row'->>'id'=entry.id::text)=entry.expected_feed,'Rattrapage incorrect';
 end loop;
end $$;
rollback;

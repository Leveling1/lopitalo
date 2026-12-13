-- Données fictives exclusivement ; aucune modification conservée.
begin;
create temporary table sync_test_state(actor uuid,tenant uuid,account uuid,device uuid,patient uuid);
insert into sync_test_state(actor,device,patient) values(gen_random_uuid(),gen_random_uuid(),gen_random_uuid());
insert into auth.users(id,email,email_confirmed_at,is_anonymous) select actor,'sync-owner@example.invalid',now(),false from sync_test_state;
select set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true) from sync_test_state;
select public.create_establishment('{"name":"Établissement fictif de synchronisation","type":"Autre","country":"Test","city":"Test","timezone":"UTC","services":["Service fictif"],"rooms":[],"roles":[],"levels":[{"name":"Niveau fictif","tone":"standard","delay":"0"}],"admin":{"email":"sync-owner@example.invalid","last_name":"Test","first_name":"Fictif","function":"Test"}}'::jsonb);
update sync_test_state set tenant=(public.get_owner_bootstrap()->>'establishment_id')::uuid, account=(public.get_owner_bootstrap()->>'account_id')::uuid;
create function pg_temp.sync_op(t text,r uuid,act text,c jsonb,n int) returns jsonb language sql as $$
 select jsonb_build_object('id',gen_random_uuid(),'establishment_id',tenant,'device_id',device,'account_id',account,
   'table',t,'row_id',r,'action',act,'hlc',lpad((extract(epoch from now())*1000)::bigint::text,15,'0')||'-'||lpad(to_hex(n),4,'0')||'-'||device,
   'changes',c,'changes_json',c::text,'schema_version',3,'signature','signature-fictive-sql') from sync_test_state
$$;
do $$
declare s record; identity jsonb; op jsonb; page jsonb; c text; before_count int; bad jsonb; n bigint;
begin
 select * into s from sync_test_state;
 assert not has_function_privilege('anon','public.sync_identity(uuid,uuid,text,uuid,uuid,jsonb)','execute');
 assert not has_function_privilege('authenticated','public.sync_exchange(uuid,uuid,text,jsonb,integer)','execute');
 assert not has_table_privilege('authenticated','public.patients','select');
 identity := public.sync_identity(s.device,s.account,encode(decode(repeat('01',32),'hex'),'base64'),s.actor,null);
 assert identity->>'establishment_id'=s.tenant::text;
 op := pg_temp.sync_op('patients',s.patient,'insert',jsonb_build_object('provisional_number','P-FICTIF-0001','last_name','Dossier fictif','created_at',extract(epoch from now())::bigint,'created_by',s.account),1);
 page := public.sync_exchange(s.device,gen_random_uuid(),null,jsonb_build_array(op),100);
 assert page->'acknowledged_ids'=jsonb_build_array(op->>'id');
 assert jsonb_array_length(page->'snapshots')>0;
 assert not exists(select 1 from jsonb_array_elements(page->'devices') d where d->>'device_id' is null), 'Origine technique du registre absente';
 assert not exists(select 1 from jsonb_array_elements(page->'snapshots') x where x->'row' ? 'device_id' and x->'row'->>'device_id' is null), 'Origine technique de copie absente';
 assert exists(select 1 from public.patients where id=s.patient and status='active' and file_number='1');
 assert not exists(select 1 from jsonb_array_elements(page->'devices') d where d ? 'token_hash');
 assert not exists(select 1 from jsonb_array_elements(page->'snapshots') x where x->>'table'='accounts' and (x->'row' ? 'password_hash' or x->'row' ? 'activation_code_hash'));
 c := page->>'cursor';
 select count(*) into before_count from public.ops;
 page := public.sync_exchange(s.device,gen_random_uuid(),c,jsonb_build_array(op),100);
 assert jsonb_array_length(page->'operations')=0;
 assert (select count(*) from public.ops)=before_count,'Une réponse perdue a dupliqué le journal';
 -- Les vieux HLC arrivés tard restent visibles via la séquence serveur.
 op := pg_temp.sync_op('patients',s.patient,'update','{"first_name":"Fictif"}'::jsonb,3);
 perform public.sync_exchange(s.device,gen_random_uuid(),c,jsonb_build_array(op),100);
 bad := pg_temp.sync_op('patients',s.patient,'update','{"last_name":"Version fictive"}'::jsonb,2);
 page := public.sync_exchange(s.device,gen_random_uuid(),c,jsonb_build_array(bad),1);
 assert (select first_name from public.patients where id=s.patient)='Fictif';
 assert (select last_name from public.patients where id=s.patient)='Version fictive','Fusion par champ';
 assert (page->>'has_more')::boolean;
 c := page->>'cursor';
 page := public.sync_exchange(s.device,gen_random_uuid(),c,'[]'::jsonb,100);
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=bad->>'id');
 -- Un lot contenant une opération interdite est annulé en entier.
 select count(*) into before_count from public.ops;
 op := pg_temp.sync_op('patients',s.patient,'update','{"first_name":"Ne doit pas rester"}'::jsonb,4);
 bad := pg_temp.sync_op('patients',s.patient,'update','{"file_number":"99"}'::jsonb,5);
 begin
   perform public.sync_exchange(s.device,gen_random_uuid(),null,jsonb_build_array(op,bad),100);
   raise exception 'Numéro serveur modifiable';
 exception when insufficient_privilege then null;
 end;
 assert (select count(*) from public.ops)=before_count;
 assert (select first_name from public.patients where id=s.patient)='Fictif';
 -- Régression : les champs facultatifs SQLite ne bloquent pas tout le lot.
 declare
   admission uuid:=gen_random_uuid(); exam uuid:=gen_random_uuid(); request uuid:=gen_random_uuid(); unit_id uuid;
 begin
   select id into unit_id from public.units where establishment_id=s.tenant limit 1;
   insert into public.exam_types(id,establishment_id,updated_at,name,result_kind)
     values(exam,s.tenant,'test','Examen fictif','text');
   op := pg_temp.sync_op('admissions',admission,'insert',jsonb_build_object(
     'patient_id',s.patient,'unit_id',unit_id,'admitted_at',extract(epoch from now())::bigint,'status_id',null,
     'created_at',extract(epoch from now())::bigint,'created_by',s.account),20);
   bad := pg_temp.sync_op('exam_requests',request,'insert',jsonb_build_object(
     'patient_id',s.patient,'exam_type_id',exam,'requested_at',extract(epoch from now())::bigint,
     'performing_unit_id',null,'requesting_unit_id',null,'requested_by',null,
     'created_at',extract(epoch from now())::bigint,'created_by',s.account),21);
   page := public.sync_exchange(s.device,gen_random_uuid(),null,jsonb_build_array(op,bad),100);
   assert jsonb_array_length(page->'acknowledged_ids')=2;
   assert exists(select 1 from public.admissions where id=admission and status_id is null);
   assert exists(select 1 from public.exam_requests where id=request and performing_unit_id is null);
   op := pg_temp.sync_op('devices',s.device,'insert',jsonb_build_object(
     'account_id',s.account,'public_key',encode(decode(repeat('01',32),'hex'),'base64'),
     'platform','macos','enrolled_at',extract(epoch from now())::bigint),22);
   perform public.sync_exchange(s.device,gen_random_uuid(),null,jsonb_build_array(op),100);
   assert (select platform from public.devices where id=s.device)='macos';
 end;
 -- Rejeu d'enveloppe refusé et remplacement de clé refusé.
 n := 1;
 begin
  perform public.sync_identity(s.device,s.account,encode(decode(repeat('02',32),'hex'),'base64'),s.actor,null);
  raise exception 'Clé remplacée';
 exception when insufficient_privilege then null;
 end;
 update public.devices set revoked_at=now() where id=s.device;
 begin
  perform public.sync_exchange(s.device,gen_random_uuid(),null,'[]'::jsonb,100);
  raise exception 'Appareil révoqué accepté';
 exception when insufficient_privilege then null;
 end;
end $$;
-- Enrôlement signé sur le réseau local puis permissions et périmètre de service.
do $$
declare s record; staff uuid:=gen_random_uuid(); phone uuid:=gen_random_uuid(); role_id uuid:=gen_random_uuid();
 unit_a uuid; unit_b uuid:=gen_random_uuid(); other_patient uuid:=gen_random_uuid(); op jsonb; page jsonb;
 public_key text:=encode(decode(repeat('03',32),'hex'),'base64');
begin
 select * into s from sync_test_state;
 update public.devices set revoked_at=null where id=s.device;
 select id into unit_a from public.units where establishment_id=s.tenant limit 1;
 insert into public.units(id,establishment_id,updated_at,kind,name) values(unit_b,s.tenant,'test','care','Autre service fictif');
 insert into public.accounts(id,establishment_id,updated_at,username,last_name,first_name,is_owner,status)
 values(staff,s.tenant,'test','SYNC-PERSONNEL-FICTIF','Fictif','Personnel',false,'active');
 insert into public.roles(id,establishment_id,updated_at,name,scope) values(role_id,s.tenant,'test','Rôle fictif','own_units');
 insert into public.role_permissions(id,establishment_id,updated_at,role_id,permission_code) values(gen_random_uuid(),s.tenant,'test',role_id,'patient.admit');
 insert into public.account_roles(id,establishment_id,updated_at,account_id,role_id) values(gen_random_uuid(),s.tenant,'test',staff,role_id);
 insert into public.account_units(id,establishment_id,updated_at,account_id,unit_id) values(gen_random_uuid(),s.tenant,'test',staff,unit_a);
 insert into public.patients(id,establishment_id,updated_at,provisional_number,last_name,status) values(other_patient,s.tenant,'test','P-FICTIF-0002','Autre dossier fictif','active');
 insert into public.visits(id,establishment_id,updated_at,patient_id,unit_id,started_at) values
   (gen_random_uuid(),s.tenant,'test',s.patient,unit_a,now()),(gen_random_uuid(),s.tenant,'test',other_patient,unit_b,now());
 op := pg_temp.sync_op('devices',phone,'insert',jsonb_build_object('account_id',staff,'public_key',public_key,
   'platform','android','enrolled_at',extract(epoch from now())::bigint,'enrolled_by',s.account),10);
 perform public.sync_identity(phone,staff,public_key,null,null,op);
 assert exists(select 1 from public.devices where id=phone and account_id=staff);
 update sync_test_state set device=phone,account=staff;
 op := pg_temp.sync_op('patients',s.patient,'update','{"phone":"Contact fictif"}',11);
 perform public.sync_exchange(phone,gen_random_uuid(),null,jsonb_build_array(op),100);
 assert (select patients.phone from public.patients where id=s.patient)='Contact fictif';
 op := pg_temp.sync_op('patients',other_patient,'update','{"phone":"Interdit"}',12);
 begin
   perform public.sync_exchange(phone,gen_random_uuid(),null,jsonb_build_array(op),100);
   raise exception 'Service étranger accepté';
 exception when insufficient_privilege then null;
 end;
 assert (select patients.phone from public.patients where id=other_patient) is null;
 op := pg_temp.sync_op('roles',role_id,'update','{"scope":"establishment"}',13);
 begin
   perform public.sync_exchange(phone,gen_random_uuid(),null,jsonb_build_array(op),100);
   raise exception 'Élévation de droits acceptée';
 exception when insufficient_privilege then null;
 end;
end $$;
-- Une modification de chambre est persistée et distribuée au même tenant.
do $$
declare s record; owner public.accounts%rowtype; creator uuid; receiver uuid:=gen_random_uuid();
 room uuid:=gen_random_uuid(); unit_id uuid; op jsonb; page jsonb;
begin
 select * into s from sync_test_state;
 select * into owner from public.accounts where auth_provider_id=s.actor::text;
 select id into creator from public.devices where account_id=owner.id limit 1;
 select id into unit_id from public.units where establishment_id=owner.establishment_id limit 1;
 insert into public.rooms(id,establishment_id,unit_id,name,prefix,updated_at)
  values(room,owner.establishment_id,unit_id,'Chambre fictive source','F','bootstrap:test');
 update sync_test_state set account=owner.id,device=creator;
 op := pg_temp.sync_op('rooms',room,'update','{"name":"Chambre fictive modifiée","prefix":"G"}',100);
 page := public.sync_exchange(creator,gen_random_uuid(),null,jsonb_build_array(op),100);
 assert exists(select 1 from public.rooms where id=room and name='Chambre fictive modifiée' and prefix='G');
 perform public.sync_identity(receiver,owner.id,encode(decode(repeat('04',32),'hex'),'base64'),s.actor,null);
 page := public.sync_exchange(receiver,gen_random_uuid(),null,'[]',100);
 assert page->>'establishment_id'=owner.establishment_id::text;
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=op->>'id'), 'La chambre manque dans le flux du second appareil';
end $$;
rollback;

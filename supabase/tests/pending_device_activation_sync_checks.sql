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
-- Activation locale du personnel : son propre enrôlement précède l'activation.
do $$
declare s record; staff uuid:=gen_random_uuid(); phone uuid:=gen_random_uuid(); role_id uuid:=gen_random_uuid();
 key text:=encode(decode(repeat('21',32),'hex'),'base64');
 enrollment jsonb; own_enrollment jsonb; activation jsonb; patient_op jsonb; page jsonb;
begin
 select * into s from sync_test_state;
 perform public.sync_identity(s.device,s.account,encode(decode(repeat('20',32),'hex'),'base64'),s.actor,null);
 insert into public.accounts(id,establishment_id,updated_at,username,last_name,is_owner,status)
 values(staff,s.tenant,'bootstrap:test','PERSONNEL-FICTIF-ANDROID','Fictif',false,'pending');
 insert into public.roles(id,establishment_id,updated_at,name,scope)
 values(role_id,s.tenant,'bootstrap:test','Rôle fictif','establishment');
 insert into public.role_permissions(id,establishment_id,updated_at,role_id,permission_code)
 values(gen_random_uuid(),s.tenant,'bootstrap:test',role_id,'patient.admit');
 insert into public.account_roles(id,establishment_id,updated_at,account_id,role_id)
 values(gen_random_uuid(),s.tenant,'bootstrap:test',staff,role_id);
 enrollment := pg_temp.sync_op('devices',phone,'insert',jsonb_build_object(
   'account_id',staff,'public_key',key,'platform','android',
   'enrolled_at',extract(epoch from now())::bigint,'enrolled_by',s.account),1);
 perform public.sync_identity(phone,staff,key,null,null,enrollment);
 update sync_test_state set device=phone,account=staff;
 own_enrollment := pg_temp.sync_op('devices',phone,'insert',jsonb_build_object(
   'account_id',staff,'public_key',key,'platform','android',
   'enrolled_at',extract(epoch from now())::bigint,'enrolled_by',staff),2);
 activation := pg_temp.sync_op('accounts',staff,'update',jsonb_build_object(
   'password_hash','empreinte-fictive','status','active','activated_at',extract(epoch from now())::bigint,
   'activation_code_hash',null,'activation_expires_at',null,'activation_attempts',0),3);
 patient_op := pg_temp.sync_op('patients',s.patient,'insert',jsonb_build_object(
   'provisional_number','P-FICTIF-ANDROID','last_name','Dossier fictif'),4);
 -- Un compte en attente ne peut pas écrire de données métier.
 begin
   perform public.sync_exchange(phone,gen_random_uuid(),null,jsonb_build_array(patient_op),100);
   raise exception 'Écriture clinique avant activation acceptée';
 exception when insufficient_privilege then null;
 end;
 page := public.sync_exchange(phone,gen_random_uuid(),null,
   jsonb_build_array(own_enrollment,activation,patient_op),100);
 assert jsonb_array_length(page->'acknowledged_ids')=3;
 assert (select status from public.accounts where id=staff)='active';
 assert exists(select 1 from public.patients where id=s.patient);
 page := public.sync_exchange(s.device,gen_random_uuid(),null,'[]',100);
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=patient_op->>'id'),
   'Le propriétaire ne reçoit pas le dossier du personnel';
 -- Le personnel reçoit également les modifications ultérieures du propriétaire.
 update sync_test_state set device=s.device,account=s.account;
 patient_op := pg_temp.sync_op('patients',s.patient,'update',
   '{"first_name":"Mise à jour fictive du propriétaire"}'::jsonb,6);
 perform public.sync_exchange(s.device,gen_random_uuid(),page->>'cursor',jsonb_build_array(patient_op),100);
 page := public.sync_exchange(phone,gen_random_uuid(),page->>'cursor','[]',100);
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=patient_op->>'id'),
   'Le personnel ne reçoit pas la modification du propriétaire';
 update sync_test_state set device=phone,account=staff;
 -- Les suspensions restent bloquantes, y compris pour un enrôlement personnel.
 update public.accounts set status='disabled' where id=staff;
 own_enrollment := pg_temp.sync_op('devices',phone,'insert',jsonb_build_object(
   'account_id',staff,'public_key',key,'platform','android',
   'enrolled_at',extract(epoch from now())::bigint),5);
 begin
   perform public.sync_exchange(phone,gen_random_uuid(),null,jsonb_build_array(own_enrollment),100);
   raise exception 'Compte suspendu accepté';
 exception when insufficient_privilege then null;
 end;
end $$;
rollback;

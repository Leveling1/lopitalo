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
-- Un Android relaie un lot provenant aussi d'un iPhone, puis un second
-- Android reçoit les appareils, la chambre, le dossier et l'examen.
do $$
declare s record; android uuid:=gen_random_uuid(); receiver uuid:=gen_random_uuid();
 ios_key text:=encode(decode(repeat('11',32),'hex'),'base64');
 android_key text:=encode(decode(repeat('12',32),'hex'),'base64');
 receiver_key text:=encode(decode(repeat('13',32),'hex'),'base64');
 unit_id uuid; room uuid:=gen_random_uuid(); exam uuid:=gen_random_uuid();
 ios_op jsonb; android_op jsonb; room_op jsonb; patient_op jsonb; exam_op jsonb; page jsonb;
begin
 select * into s from sync_test_state;
 select id into unit_id from public.units where establishment_id=s.tenant limit 1;
 perform public.sync_identity(s.device,s.account,ios_key,s.actor,null);
 perform public.sync_identity(android,s.account,android_key,s.actor,null);
 perform public.sync_identity(receiver,s.account,receiver_key,s.actor,null);
 ios_op := pg_temp.sync_op('devices',s.device,'insert',jsonb_build_object(
   'account_id',s.account,'public_key',ios_key,'platform','iOS',
   'enrolled_at',extract(epoch from now())::bigint),1);
 update sync_test_state set device=android;
 android_op := pg_temp.sync_op('devices',android,'insert',jsonb_build_object(
   'account_id',s.account,'public_key',android_key,'platform','android',
   'enrolled_at',extract(epoch from now())::bigint),2);
 room_op := pg_temp.sync_op('rooms',room,'insert',jsonb_build_object(
   'unit_id',unit_id,'name','Chambre fictive interplateforme','prefix','F'),3);
 patient_op := pg_temp.sync_op('patients',s.patient,'insert',jsonb_build_object(
   'provisional_number','P-FICTIF-PLATEFORMES','last_name','Dossier fictif'),4);
 exam_op := pg_temp.sync_op('exam_types',exam,'insert',jsonb_build_object(
   'name','Examen fictif interplateforme','result_kind','text'),5);
 page := public.sync_exchange(android,gen_random_uuid(),null,
   jsonb_build_array(ios_op,android_op,room_op,patient_op,exam_op),100);
 assert jsonb_array_length(page->'acknowledged_ids')=5,'Lot Android non acquitté';
 assert (select platform from public.devices where id=s.device)='iOS';
 assert (select platform from public.devices where id=android)='android';
 assert exists(select 1 from public.rooms where id=room);
 assert exists(select 1 from public.patients where id=s.patient);
 assert exists(select 1 from public.exam_types where id=exam);
 page := public.sync_exchange(receiver,gen_random_uuid(),null,'[]',100);
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=ios_op->>'id');
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=room_op->>'id');
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=patient_op->>'id');
 assert exists(select 1 from jsonb_array_elements(page->'operations') x where x->>'id'=exam_op->>'id');
 -- Une plateforme inconnue reste interdite et son lot est annulé.
 begin
   update public.devices set platform='plateforme-invalide' where id=android;
   raise exception 'Plateforme inconnue acceptée';
 exception when check_violation then null;
 end;
 assert (select platform from public.devices where id=android)='android';
end $$;
rollback;

-- Données fictives exclusivement ; aucune modification conservée.
begin;
create temporary table sync_test_state(actor uuid,tenant uuid,account uuid,device uuid,patient uuid);
insert into sync_test_state(actor,device,patient) values(gen_random_uuid(),gen_random_uuid(),gen_random_uuid());
insert into auth.users(id,email,email_confirmed_at,is_anonymous) select actor,'sync-owner@example.invalid',now(),false from sync_test_state;
select set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true) from sync_test_state;
select public.create_establishment('{"name":"Établissement fictif de synchronisation","type":"Autre","country":"Test","city":"Test","timezone":"UTC","services":["Service fictif"],"rooms":[],"roles":[],"levels":[{"name":"Niveau fictif","tone":"standard","delay":"0"}],"admin":{"email":"sync-owner@example.invalid","last_name":"Test","first_name":"Fictif","function":"Test"}}'::jsonb);
update sync_test_state set tenant=(public.get_owner_bootstrap()->>'establishment_id')::uuid, account=(public.get_owner_bootstrap()->>'account_id')::uuid;
do $$
declare s record; phone uuid:=gen_random_uuid(); staff uuid:=gen_random_uuid();
 role_key uuid:=gen_random_uuid(); unit_key uuid; request_key uuid:=gen_random_uuid();
 exam uuid:=gen_random_uuid(); result_key uuid:=gen_random_uuid(); nonce uuid:=gen_random_uuid();
 token_a text:='fictif_A_0123456789012345'; token_b text:='fictif_B_0123456789012345';
 page jsonb; job jsonb;
begin
  select * into s from sync_test_state;
  assert not has_function_privilege('anon','public.sync_push(uuid,uuid,text,boolean)','execute');
  assert not has_function_privilege('authenticated','public.finish_push(uuid,text,boolean)','execute');
  assert not has_table_privilege('authenticated','private.push_devices','select');
  assert has_function_privilege('service_role','public.sync_push(uuid,uuid,text,boolean)','execute');
  perform public.sync_identity(s.device,s.account,encode(decode(repeat('31',32),'hex'),'base64'),s.actor,null);
  perform public.sync_exchange(s.device,nonce,null,'[]',100);
  perform public.sync_push(s.device,nonce,token_b,false);
  insert into public.accounts(id,establishment_id,updated_at,username,last_name,is_owner,status)
    values(staff,s.tenant,'bootstrap:test','PUSH-FICTIF','Test',false,'active');
  insert into public.roles(id,establishment_id,updated_at,name,scope)
    values(role_key,s.tenant,'bootstrap:test','Fictif','establishment');
  insert into public.account_roles(id,establishment_id,updated_at,role_id,account_id)
    values(gen_random_uuid(),s.tenant,'bootstrap:test',role_key,staff);
  insert into public.role_permissions(id,establishment_id,updated_at,role_id,permission_code)
    values(gen_random_uuid(),s.tenant,'bootstrap:test',role_key,'lab.request');
  insert into public.devices(id,establishment_id,account_id,platform,public_key,token_hash,enrolled_at,updated_at)
    values(phone,s.tenant,staff,'iOS','fictif','fictif',now(),'bootstrap:test');
  begin
    perform public.sync_push(phone,nonce,token_a,false);
    raise exception 'Nonce étranger accepté';
  exception when insufficient_privilege then null; end;
  page:=public.sync_exchange(phone,nonce,null,'[]',100);
  assert position(token_b in page::text)=0;
  perform public.sync_push(phone,nonce,token_a,false);
  select id into unit_key from public.units where establishment_id=s.tenant limit 1;
  insert into public.patients(id,establishment_id,updated_at,last_name,provisional_number,status)
    values(s.patient,s.tenant,'bootstrap:test','Fictif','FICTIF-PUSH','active');
  insert into public.exam_types(id,establishment_id,updated_at,name,result_kind)
    values(exam,s.tenant,'bootstrap:test','Examen fictif','text');
  insert into public.exam_requests(id,establishment_id,updated_at,patient_id,exam_type_id,requesting_unit_id,performing_unit_id,requested_by,requested_at)
    values(request_key,s.tenant,'bootstrap:test',s.patient,exam,unit_key,unit_key,staff,now());
  -- Simulation SQL seulement, jamais de transport réseau. Tout est annulé.
  update private.push_settings set enabled=false;
  insert into public.exam_results(id,establishment_id,updated_at,request_id,patient_id,entered_by,entered_at)
    values(gen_random_uuid(),s.tenant,'bootstrap:test',request_key,s.patient,s.account,now());
  assert not exists(select 1 from private.push_jobs where device_id=phone);
  update private.push_settings set enabled=true;
  insert into public.exam_results(id,establishment_id,updated_at,request_id,patient_id,entered_by,entered_at)
    values(result_key,s.tenant,'bootstrap:test',request_key,s.patient,s.account,now());
  assert (select count(*) from private.push_jobs where result_id=result_key)=1;
  assert not private.lab_push_allowed(s.device,result_key);
  update public.devices set revoked_at=now() where id=phone;
  assert not private.lab_push_allowed(phone,result_key);
  update public.devices set revoked_at=null where id=phone;
  update public.accounts set status='disabled' where id=staff;
  assert not private.lab_push_allowed(phone,result_key);
  update public.accounts set status='active' where id=staff;
  update public.role_permissions set deleted_at=now() where role_id=role_key;
  assert not private.lab_push_allowed(phone,result_key);
  update public.role_permissions set deleted_at=null where role_id=role_key;
  assert public.sync_push(s.device,nonce,null,false)->'jobs'='[]'::jsonb;
  job:=public.sync_push(s.device,nonce,null,true)->'jobs'->0;
  assert job->>'token'=token_a;
  assert public.sync_push(s.device,nonce,null,true)->'jobs'='[]'::jsonb;
  perform public.sync_push(phone,nonce,token_a||'new',false);
  perform public.finish_push((job->>'id')::uuid,token_a,true);
  assert (select token from private.push_devices where device_id=phone)=token_a||'new';
  perform public.sync_push(phone,nonce,'',false);
  assert not private.lab_push_allowed(phone,result_key);
end $$;
rollback;

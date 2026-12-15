-- Données fictives uniquement, transaction annulée.
-- Fictif uniquement ; aucune donnée n'est conservée.
begin;
create temporary table registration_test_actor(id uuid);
insert into registration_test_actor values(gen_random_uuid());
insert into auth.users(id,email,email_confirmed_at,is_anonymous)
select id,'owner-registration@example.invalid',now(),false from registration_test_actor;
select set_config('request.jwt.claims',jsonb_build_object('sub',id,'role','authenticated')::text,true) from registration_test_actor;
create temporary table registration_test_draft(value jsonb);
insert into registration_test_draft values ('{"name":"Établissement de test","type":"Autre","country":"Test","city":"Test","timezone":"UTC","services":["Service fictif"],"rooms":[{"name":"Salle fictive","service":"Service fictif","prefix":"T","beds":["T1","T2"]}],"roles":[{"name":"Rôle fictif","rights":[true,false,true,false,false,false,false]}],"levels":[{"name":"Niveau fictif","tone":"standard","delay":"0"}],"admin":{"email":"owner-registration@example.invalid","last_name":"Test","first_name":"Fictif","function":"Test"}}');
grant select on registration_test_draft to authenticated;
set local role authenticated;
select public.create_establishment(value) is not null as authenticated_creation from registration_test_draft;
reset role;
create temporary table staff_invitation_fixture(payload jsonb, account_id uuid, request_id uuid);
do $$
declare d jsonb := public.get_owner_bootstrap(); a jsonb; staff_id uuid:=gen_random_uuid(); role_id text;
begin
  -- L'amorçage propriétaire contient aussi le clinique depuis son extension.
  -- Une invitation n'en publie que l'organisation, comme le client réel.
  d := jsonb_set(d,'{tables}',(select jsonb_object_agg(key,value) from jsonb_each(d->'tables')
    where key=any(array['establishments','establishment_settings','establishment_modules',
      'units','rooms','beds','accounts','roles','role_permissions','account_roles','account_units',
      'priority_levels','admission_statuses','visit_types','vital_parameters','vital_normal_ranges',
      'exam_types','exam_parameters','alert_rules','custom_fields'])));
  a := d->'tables'->'accounts'->0;
  a := a || jsonb_build_object('id',staff_id,'username','FICTIF-invite','is_owner',false,'status','pending',
    'last_name','Fictif','first_name','Invitation','deleted_at',null,
    'contact_phone','+243000000001','password_hash','secret-fictif',
    'activation_code_hash','code-fictif','auth_provider_id','prive-fictif','email','staff@example.invalid');
  d := jsonb_set(d,'{account_id}',to_jsonb(staff_id));
  d := jsonb_set(d,'{tables,accounts}',jsonb_build_array(a));
  role_id := d->'tables'->'roles'->0->>'id';
  d := jsonb_set(d,'{tables,account_roles}',jsonb_build_array(jsonb_build_object(
    'id',gen_random_uuid(),'establishment_id',d->>'establishment_id','account_id',staff_id,
    'role_id',role_id,'created_at',now(),'updated_at','test:invitation','deleted_at',null)));
  insert into staff_invitation_fixture values(d,staff_id,gen_random_uuid());
end $$;
do $$
declare f record; owner_id uuid; tenant uuid; admin uuid:=gen_random_uuid();
  phone uuid:=gen_random_uuid(); replacement uuid:=gen_random_uuid();
  k text:=encode(decode(repeat('35',32),'hex'),'base64');
  page jsonb; result jsonb; before_cursor text; stamp text; claim uuid:=gen_random_uuid();
begin
  select * into f from staff_invitation_fixture;
  tenant:=(f.payload->>'establishment_id')::uuid;
  owner_id:=(public.get_owner_bootstrap()->>'account_id')::uuid;
  perform public.sync_identity(admin,owner_id,encode(decode(repeat('25',32),'hex'),'base64'),
    (select id from registration_test_actor),null);
  stamp:='000000000000001-0000-'||admin;
  insert into public.accounts(id,establishment_id,username,last_name,is_owner,status,updated_at,contact_phone)
    values(f.account_id,tenant,'FICTIF-invite','Fictif',false,'pending',stamp,'+243000000001');
  insert into public.account_roles(id,establishment_id,account_id,role_id,updated_at)
    values(gen_random_uuid(),tenant,f.account_id,(f.payload#>>'{tables,account_roles,0,role_id}')::uuid,stamp);
  page:=public.sync_exchange(admin,gen_random_uuid(),null,'[]',100);
  before_cursor:=page->>'cursor';
  f.payload:=jsonb_set(f.payload,'{tables,accounts,0,updated_at}',to_jsonb(stamp));
  perform public.publish_staff_invitation('FICT12',now()+interval '7 days',f.payload);
  result:=public.claim_staff_invitation('FICT12',f.request_id,k);
  assert result#>>'{tables,accounts,0,contact_phone}'='+243000000001';
  perform public.sync_identity(phone,f.account_id,k,null,f.request_id);
  page:=public.sync_exchange(phone,gen_random_uuid(),null,'[]',100);
  assert exists(select 1 from jsonb_array_elements(page->'snapshots') x where x->>'table'='rooms');
  page:=public.sync_exchange(admin,gen_random_uuid(),before_cursor,'[]',100);
  assert exists(select 1 from jsonb_array_elements(page->'snapshots') x
    where x#>>'{row,id}'=f.account_id::text and x#>>'{row,status}'='active');
  before_cursor:=page->>'cursor';
  -- Nouvelle invitation et même clé après réinstallation.
  stamp:='000000000000002-0000-'||admin;
  update public.accounts set status='pending',updated_at=stamp where id=f.account_id;
  update private.sync_field_versions set hlc=stamp where row_id=f.account_id and field='status';
  begin
    perform public.sync_identity(phone,f.account_id,k,null,f.request_id);
    raise exception 'Ancien reçu accepté';
  exception when insufficient_privilege then null; end;
  f.payload:=jsonb_set(f.payload,'{tables,accounts,0,updated_at}',to_jsonb(stamp));
  perform public.publish_staff_invitation('FICT34',now()+interval '7 days',f.payload);
  perform public.claim_staff_invitation('FICT34',claim,k);
  begin
    update public.devices set revoked_at=now() where id=phone;
    perform public.sync_identity(replacement,f.account_id,k,null,claim);
    raise exception 'Clé révoquée acceptée';
  exception when insufficient_privilege then null; end;
  perform public.sync_identity(replacement,f.account_id,k,null,claim);
  perform public.sync_exchange(replacement,gen_random_uuid(),null,'[]',100);
  perform public.sync_identity(replacement,f.account_id,k,null,claim);
  begin
    perform public.sync_identity(gen_random_uuid(),f.account_id,k,null,claim);
    raise exception 'Réutilisation du reçu';
  exception when insufficient_privilege then null; end;
  page:=public.sync_exchange(admin,gen_random_uuid(),before_cursor,'[]',100);
  assert (select count(*) from jsonb_array_elements(page->'snapshots') x
    where x#>>'{row,id}'=f.account_id::text and x#>>'{row,status}'='active')=1;
end $$;
rollback;

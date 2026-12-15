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
grant select on staff_invitation_fixture to authenticated;
set local role authenticated;
select public.publish_staff_invitation('FICT12',now()+interval '7 days',payload) from staff_invitation_fixture;
reset role;
do $$
begin
  assert not has_table_privilege('anon','private.staff_invitations','select');
  assert not has_table_privilege('authenticated','private.staff_invitations','select');
  assert not has_function_privilege('anon','public.publish_staff_invitation(text,timestamptz,jsonb)','execute');
  assert not has_table_privilege('anon','public.accounts','select');
  assert not has_table_privilege('authenticated','public.accounts','select');
  assert not has_function_privilege('anon','private.invitation_attempt_allowed()','execute');
end $$;
set local role anon;
do $$
declare preview jsonb;
begin
  preview := public.check_staff_invitation('FICT12');
  assert preview->>'identifier'='+243000000001', preview::text;
  assert preview->>'establishment_name'='Établissement de test';
  assert not (preview ? 'tables');
  assert public.check_staff_invitation('NOPE12')->>'error'='invalid';
  assert public.claim_staff_invitation('FICT12',null)->>'error'='invalid';
end $$;
reset role;
do $$
declare d jsonb; expected uuid; request uuid; bad jsonb; original_actor uuid:=auth.uid(); stranger uuid:=gen_random_uuid();
begin
  select payload,account_id,request_id into d,expected,request from staff_invitation_fixture;
  -- Publication inter-établissement et champs étrangers refusés.
  bad := jsonb_set(d,'{establishment_id}',to_jsonb(gen_random_uuid()));
  begin
    perform public.publish_staff_invitation('FICT13',now()+interval '7 days',bad);
    raise exception 'Tenant mismatch accepted';
  exception when raise_exception then
    if sqlerrm='Tenant mismatch accepted' then raise; end if;
  end;
  bad := jsonb_set(d,'{tables,patients}','[]'::jsonb);
  begin
    perform public.publish_staff_invitation('FICT13',now()+interval '7 days',bad);
    raise exception 'Clinical table accepted';
  exception when raise_exception then
    if sqlerrm='Clinical table accepted' then raise; end if;
  end;
  insert into auth.users(id,email,email_confirmed_at,is_anonymous) values(stranger,'stranger@example.invalid',now(),false);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',stranger,'role','authenticated')::text,true);
  begin
    perform public.publish_staff_invitation('FICT13',now()+interval '7 days',d);
    raise exception 'Non-owner accepted';
  exception when insufficient_privilege then null;
  end;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',original_actor,'role','authenticated')::text,true);
  -- Code consommé une seule fois, nouvelle tentative du même appareil autorisée.
  bad := public.claim_staff_invitation('FICT12',request);
  assert bad->>'account_id'=expected::text, bad::text;
  assert bad->'tables'->'accounts'->0->>'status'='active';
  assert bad->'tables'->'accounts'->0->>'is_owner'='false';
  assert not (bad->'tables' ? 'patients');
  assert bad->'tables'->'accounts'->0->>'password_hash' is null;
  assert not (bad->'tables'->'accounts'->0 ? 'auth_provider_id');
  assert not (bad->'tables'->'accounts'->0 ? 'email');
  assert bad->'tables'->'accounts'->0->>'activation_code_hash' is null;
  assert bad->'tables'->'accounts'->0->>'contact_phone'='+243000000001';
  assert bad->'tables'->'accounts'->0->>'username'='FICTIF-invite';
  assert public.claim_staff_invitation('FICT12',request)=bad;
  assert public.check_staff_invitation('FICT12')->>'error'='used';
  assert public.claim_staff_invitation('FICT12',gen_random_uuid())->>'error'='used';
  -- Republier la même invitation ne réinitialise pas son usage unique.
  perform public.publish_staff_invitation('FICT12',now()+interval '7 days',d);
  assert public.check_staff_invitation('FICT12')->>'error'='used';
  -- Un nouveau code invalide l'ancien.
  perform public.publish_staff_invitation('FICT13',now()+interval '7 days',d);
  assert public.check_staff_invitation('FICT12')->>'error'='invalid';
  assert public.check_staff_invitation('FICT13')->>'identifier'='+243000000001';
  update private.staff_invitations set expires_at=now()-interval '1 second' where account_id=expected;
  assert public.check_staff_invitation('FICT13')->>'error'='expired';
  perform public.publish_staff_invitation('FICT14',now()+interval '7 days',d);
  perform public.revoke_staff_invitation(expected);
  assert public.check_staff_invitation('FICT14')->>'error'='invalid';
  perform public.publish_staff_invitation('FICT15',now()+interval '7 days',d);
  update public.establishments set status='suspended' where id=(d->>'establishment_id')::uuid;
  assert public.check_staff_invitation('FICT15')->>'error'='invalid';
  update public.establishments set status='active' where id=(d->>'establishment_id')::uuid;
  -- Les échecs participent au compteur ; ils ne sont pas annulés par une exception.
  update private.invitation_rate_limits set attempts=60;
  assert public.check_staff_invitation('NOPE12')->>'error'='rate_limited';
  update private.invitation_rate_limits set window_start=now()-interval '2 minutes';
  assert public.check_staff_invitation('FICT15')->>'identifier'='+243000000001';
  -- Le nouveau protocole lie le reçu à la clé, y compris après réémission.
  request := gen_random_uuid();
  assert public.claim_staff_invitation('FICT15',request,encode(decode(repeat('01',32),'hex'),'base64'))->>'account_id'=expected::text;
  assert public.claim_staff_invitation('FICT15',request,encode(decode(repeat('02',32),'hex'),'base64'))->>'error'='used';
  d := jsonb_set(d,'{tables,accounts,0,contact_phone}','null'::jsonb);
  perform public.publish_staff_invitation('FICT16',now()+interval '7 days',d);
  assert public.check_staff_invitation('FICT16')->>'identifier'='FICTIF-invite';
  assert (select sync_public_key from private.staff_invitations where account_id=expected) is null;
  assert public.claim_staff_invitation('FICT16',gen_random_uuid(),encode(decode(repeat('02',32),'hex'),'base64'))->>'account_id'=expected::text;
  d := jsonb_set(d,'{tables,accounts,0,contact_phone}','"   "'::jsonb);
  perform public.publish_staff_invitation('FICT17',now()+interval '7 days',d);
  assert public.check_staff_invitation('FICT17')->>'identifier'='FICTIF-invite';
  -- Compatibilité avec les anciennes applications qui n'exportaient pas le téléphone.
  d := d #- '{tables,accounts,0,contact_phone}';
  perform public.publish_staff_invitation('FICT18',now()+interval '7 days',d);
  assert public.check_staff_invitation('FICT18')->>'identifier'='FICTIF-invite';
end $$;
select 'staff invitation checks passed' as result;
rollback;

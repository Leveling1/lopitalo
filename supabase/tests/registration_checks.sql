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
set constraints all immediate;
set constraints all deferred;
do $$
declare d jsonb; eid uuid; repeated uuid; actor_b uuid := gen_random_uuid(); before_count integer; failed boolean := false;
begin
  select value into d from registration_test_draft;
  eid := public.create_establishment(d);
  repeated := public.create_establishment(d);
  assert eid = repeated, 'La reprise doit être idempotente';
  assert (select count(*) from public.accounts where establishment_id=eid)=1;
  assert (select count(*) from public.units where establishment_id=eid)=1;
  assert (select count(*) from public.rooms where establishment_id=eid)=1;
  assert (select count(*) from public.beds where establishment_id=eid)=2;
  assert (select count(*) from public.roles where establishment_id=eid)=1;
  assert (select count(*) from public.role_permissions where establishment_id=eid)=2;
  assert (select count(*) from public.priority_levels where establishment_id=eid)=1;
  assert not has_function_privilege('anon','public.create_establishment(jsonb)','execute');
  assert not has_function_privilege('anon','private.create_establishment(jsonb)','execute');
  assert not has_table_privilege('authenticated','public.accounts','select');
  assert not has_table_privilege('authenticated','public.establishments','insert');
  begin
    perform public.create_establishment(jsonb_set(d,'{admin,email}','"other@example.invalid"'));
    raise exception 'Une autre identité a été acceptée';
  exception when insufficient_privilege then null;
  end;
  insert into auth.users(id,email,email_confirmed_at,is_anonymous) values(actor_b,'empty-registration@example.invalid',now(),false);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor_b,'role','authenticated')::text,true);
  d := jsonb_set(d,'{admin,email}','"empty-registration@example.invalid"');
  select count(*) into before_count from public.establishments;
  begin
    perform public.create_establishment(jsonb_set(d,'{roles}','[{"name":"Rôle invalide","rights":[]}]'));
  exception when others then failed := true;
  end;
  assert failed, 'Les droits incomplets doivent être refusés';
  assert (select count(*) from public.establishments)=before_count, 'Création partielle interdite';
  d := d || '{"services":[],"rooms":[],"roles":[],"levels":[]}'::jsonb;
  eid := public.create_establishment(d);
  assert (select count(*) from public.accounts where establishment_id=eid)=1;
  assert not exists(select from public.units where establishment_id=eid);
  assert not exists(select from public.rooms where establishment_id=eid);
  assert not exists(select from public.roles where establishment_id=eid);
  assert not exists(select from public.priority_levels where establishment_id=eid);
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.create_establishment(d);
    raise exception 'Un appel anonyme a été accepté';
  exception when insufficient_privilege then null;
  end;
end $$;
set constraints all immediate;
select 'registration checks passed' as result;
rollback;

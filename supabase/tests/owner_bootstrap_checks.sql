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
set local role authenticated;
do $$
declare payload jsonb;
begin
  payload := public.get_owner_bootstrap();
  assert payload->>'schema_version' = '1';
  assert jsonb_array_length(payload->'tables'->'accounts') = 1;
  assert (payload->'tables'->'accounts'->0->>'is_owner')::boolean;
  assert payload->>'account_id' = payload->'tables'->'accounts'->0->>'id';
  assert payload->>'establishment_id' = payload->'tables'->'establishments'->0->>'id';
  assert not (payload->'tables'->'accounts'->0 ? 'password_hash');
  assert not (payload->'tables'->'accounts'->0 ? 'activation_code_hash');
  assert not (payload->'tables' ? 'patients');
  assert not (payload->'tables' ? 'devices');
  assert jsonb_array_length(payload->'tables'->'units') = 1;
  assert jsonb_array_length(payload->'tables'->'beds') = 2;
end $$;
reset role;
do $$
declare actor uuid := auth.uid(); other uuid := gen_random_uuid(); d jsonb; original_id text; payload jsonb;
begin
  assert not has_table_privilege('authenticated','public.accounts','select');
  assert not has_function_privilege('anon','public.get_owner_bootstrap()','execute');
  assert not has_function_privilege('anon','private.get_owner_bootstrap()','execute');
  original_id := public.get_owner_bootstrap()->>'establishment_id';
  insert into auth.users(id,email,email_confirmed_at,is_anonymous)
    values(other,'other-owner@example.invalid',now(),false);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',other,'role','authenticated')::text,true);
  begin
    perform public.get_owner_bootstrap();
    raise exception 'Une identité sans établissement a été acceptée';
  exception when insufficient_privilege then null;
  end;
  select value into d from registration_test_draft;
  perform public.create_establishment(jsonb_set(d,'{admin,email}','"other-owner@example.invalid"'));
  payload := public.get_owner_bootstrap();
  assert payload->>'establishment_id' <> original_id, 'Isolation des établissements';
  assert not exists (
    select 1 from jsonb_each(payload->'tables') t,
      lateral jsonb_array_elements(t.value) r
    where r->>'establishment_id' <> payload->>'establishment_id'
  ), 'La copie contient un autre établissement';
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  update auth.users set email_confirmed_at=null where id=actor;
  begin
    perform public.get_owner_bootstrap();
    raise exception 'Un e-mail non confirmé a été accepté';
  exception when insufficient_privilege then null;
  end;
  update auth.users set email_confirmed_at=now() where id=actor;
  update public.establishments set status='suspended' where id=original_id::uuid;
  begin
    perform public.get_owner_bootstrap();
    raise exception 'Un établissement suspendu a été accepté';
  exception when insufficient_privilege then null;
  end;
  update public.establishments set status='active' where id=original_id::uuid;

  update public.accounts set status='disabled' where auth_provider_id=actor::text;
  begin
    perform public.get_owner_bootstrap();
    raise exception 'Un propriétaire désactivé a été accepté';
  exception when insufficient_privilege then null;
  end;
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.get_owner_bootstrap();
    raise exception 'Un appel anonyme a été accepté';
  exception when insufficient_privilege then null;
  end;
end $$;
select 'owner bootstrap checks passed' as result;
rollback;

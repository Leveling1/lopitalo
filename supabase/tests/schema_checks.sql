-- Données fictives, entièrement annulées en fin de test.
begin;
set constraints all immediate;
do $$
declare
  hospital_a uuid := gen_random_uuid();
  hospital_b uuid := gen_random_uuid();
  patient_a uuid := gen_random_uuid();
  patient_b uuid := gen_random_uuid();
  plan_id uuid := gen_random_uuid();
  n integer;
begin
  select count(*) into n from pg_tables where schemaname = 'public';
  assert n = 42, '42 tables attendues';
  select count(*) into n from pg_tables where schemaname = 'public' and rowsecurity;
  assert n = 42, 'RLS obligatoire sur toutes les tables';
  select count(*) into n from pg_policies where schemaname = 'public' and policyname = 'establishment_guard' and permissive = 'RESTRICTIVE';
  assert n = 40, '40 gardes par établissement attendues';
  assert not exists (select from pg_tables where schemaname = 'public' and tablename in ('local_session','local_credentials','sync_state','sync_peers','scheduled_notifications','notifications')), 'Tables locales interdites sur le serveur';
  insert into public.establishments(id, establishment_id, code, name, updated_at) values
    (hospital_a, hospital_a, 'TEST-A', 'Établissement fictif A', 'test:1'),
    (hospital_b, hospital_b, 'TEST-B', 'Établissement fictif B', 'test:1');
  insert into public.patients(id, establishment_id, provisional_number, last_name, status, updated_at) values
    (patient_a, hospital_a, 'P-TEST-1', 'Patient fictif A', 'active', 'test:1'),
    (patient_b, hospital_b, 'P-TEST-1', 'Patient fictif B', 'active', 'test:1');
  begin
    insert into public.allergies(id, establishment_id, patient_id, substance, updated_at)
    values (gen_random_uuid(), hospital_a, patient_b, 'Substance fictive', 'test:1');
    raise exception 'Lien entre établissements accepté';
  exception when foreign_key_violation then null;
  end;
  begin
    insert into public.patients(id, establishment_id, provisional_number, last_name, status, updated_at)
    values (gen_random_uuid(), hospital_a, 'P-TEST-1', 'Doublon fictif', 'active', 'test:1');
    raise exception 'Numéro provisoire dupliqué accepté';
  exception when unique_violation then null;
  end;
  insert into public.care_plans(id, establishment_id, patient_id, kind, content, written_at, updated_at)
    values (plan_id, hospital_a, patient_a, 'care_plan', 'Contenu de test fictif', now(), 'test:1');
  begin
    update public.care_plans set content = 'Modification de test' where id = plan_id;
    raise exception 'Modification ajout seul acceptée';
  exception when check_violation then null;
  end;
  begin
    delete from public.patients where id = patient_a;
    raise exception 'Suppression physique acceptée';
  exception when check_violation then null;
  end;
end;
$$;
set local role authenticated;
do $$
begin
  begin
    perform 1 from public.patients;
    raise exception 'Lecture applicative ouverte prématurément';
  exception when insufficient_privilege then null;
  end;
end;
$$;
reset role;
rollback;

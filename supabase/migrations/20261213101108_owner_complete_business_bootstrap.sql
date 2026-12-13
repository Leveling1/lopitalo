-- Copie complète des données métier pour le propriétaire authentifié.
-- Aucun accès direct aux tables, secret de compte ou clé d’appareil.
create or replace function private.get_owner_bootstrap()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  owner public.accounts%rowtype;
  table_name text;
  rows jsonb;
  snapshot jsonb := '{}'::jsonb;
begin
  if actor is null or not exists (
    select 1 from auth.users u where u.id=actor
      and u.email_confirmed_at is not null and u.is_anonymous is not true
  ) then
    raise exception 'Confirmed authentication required' using errcode='42501';
  end if;
  select a.* into owner from public.accounts a
    join public.establishments e on e.id=a.establishment_id
      and e.owner_account_id=a.id and e.deleted_at is null and e.status='active'
    where a.auth_provider_id=actor::text and a.is_owner
      and a.status='active' and a.deleted_at is null;
  if owner.id is null then
    raise exception 'Active owner required' using errcode='42501';
  end if;
  select coalesce(jsonb_agg(
    to_jsonb(a) - 'password_hash' - 'activation_code_hash'
      - 'activation_expires_at' - 'activation_attempts' - 'activation_blocked_until'
    order by a.id
  ), '[]'::jsonb) into rows from public.accounts a
    where a.establishment_id=owner.establishment_id and a.deleted_at is null;
  snapshot := jsonb_build_object('accounts', rows);
  -- Liste fermée : ne jamais accepter de table ni d'établissement du client.
  foreach table_name in array array[
    'establishments','establishment_settings','establishment_modules',
    'units','rooms','beds','roles','role_permissions','priority_levels',
    'admission_statuses','visit_types','vital_parameters','vital_normal_ranges',
    'exam_types','exam_parameters','alert_rules','custom_fields',
    'patients','visits','admissions','bed_assignments','diagnoses',
    'medical_history','allergies','vital_readings','vital_values',
    'care_plans','clinical_notes','custom_field_values','exam_requests',
    'exam_request_events','exam_results','exam_result_values','reminders',
    'record_access_logs'
  ] loop
    execute format(
      'select coalesce(jsonb_agg(to_jsonb(t) order by t.id), ''[]''::jsonb) '
      'from public.%I t where t.establishment_id=$1 and t.deleted_at is null', table_name
    ) into rows using owner.establishment_id;
    snapshot := snapshot || jsonb_build_object(table_name, rows);
  end loop;
  select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) into rows
    from public.account_roles t where t.establishment_id=owner.establishment_id
      and t.deleted_at is null;
  snapshot := snapshot || jsonb_build_object('account_roles', rows);
  select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) into rows
    from public.account_units t where t.establishment_id=owner.establishment_id
      and t.deleted_at is null;
  snapshot := snapshot || jsonb_build_object('account_units', rows);
  return jsonb_build_object('schema_version',1,'establishment_id',owner.establishment_id,
    'account_id',owner.id,'tables',snapshot);
end;
$$;
revoke all on function private.get_owner_bootstrap() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.get_owner_bootstrap() to authenticated;

create or replace function public.get_owner_bootstrap()
returns jsonb language sql stable security invoker set search_path = '' as $$
  select private.get_owner_bootstrap();
$$;
revoke all on function public.get_owner_bootstrap() from public, anon;
grant execute on function public.get_owner_bootstrap() to authenticated;

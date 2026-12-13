-- Correction du filtre de colonnes détectée par les tests de publication.
create or replace function private.publish_staff_invitation(p_code text, p_expires_at timestamptz, p_snapshot jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare
  owner public.accounts%rowtype;
  tenant public.establishments%rowtype;
  account jsonb;
  row_data jsonb;
  clean_tables jsonb := '{}'::jsonb;
  clean_rows jsonb;
  invitation_table text;
  allowed_tables text[] := array['establishments','establishment_settings','establishment_modules',
    'units','rooms','beds','accounts','roles','role_permissions','account_roles','account_units',
    'priority_levels','admission_statuses','visit_types','vital_parameters','vital_normal_ranges',
    'exam_types','exam_parameters','alert_rules','custom_fields'];
begin
  select a.* into owner from public.accounts a join auth.users u on u.id::text=a.auth_provider_id
    join public.establishments e on e.id=a.establishment_id and e.owner_account_id=a.id
    where u.id=auth.uid() and u.email_confirmed_at is not null and u.is_anonymous is not true
      and a.is_owner and a.status='active' and a.deleted_at is null
      and e.status='active' and e.deleted_at is null;
  if owner.id is null then raise exception 'Active confirmed owner required' using errcode='42501'; end if;
  select * into tenant from public.establishments where id=owner.establishment_id;
  if p_code is null or p_code !~ '^[A-Z0-9]{6}$' or p_expires_at is null
    or p_expires_at <= now() or p_expires_at > now() + interval '30 days'
    or p_snapshot->>'schema_version' is distinct from '1'
    or p_snapshot->>'establishment_id' is distinct from owner.establishment_id::text
    or pg_column_size(p_snapshot) > 2097152
    or jsonb_typeof(p_snapshot->'tables') is distinct from 'object'
  then raise exception 'Invalid invitation'; end if;
  if exists(select 1 from jsonb_object_keys(p_snapshot->'tables') k where not (k=any(allowed_tables)))
    then raise exception 'Forbidden table'; end if;
  if jsonb_array_length(p_snapshot->'tables'->'accounts') <> 1
    or jsonb_array_length(p_snapshot->'tables'->'establishments') <> 1
    or jsonb_array_length(p_snapshot->'tables'->'account_roles') < 1
    then raise exception 'Invalid account or organization'; end if;
  account := p_snapshot->'tables'->'accounts'->0;
  if account->>'id' is distinct from p_snapshot->>'account_id'
    or account->>'is_owner' is distinct from 'false'
    or account->>'status' is distinct from 'pending'
    or account->>'deleted_at' is not null
    or account->>'username' is null
    then raise exception 'Invalid staff account'; end if;
  if exists (select 1 from private.staff_invitations i where i.account_id=(account->>'id')::uuid
    and i.establishment_id<>owner.establishment_id)
    then raise exception 'Account belongs to another establishment' using errcode='42501'; end if;
  foreach invitation_table in array allowed_tables loop
    if jsonb_typeof(p_snapshot->'tables'->invitation_table) is distinct from 'array'
      then raise exception 'Missing organization table'; end if;
    clean_rows := '[]'::jsonb;
    for row_data in select value from jsonb_array_elements(p_snapshot->'tables'->invitation_table) loop
      if row_data->>'establishment_id' is distinct from owner.establishment_id::text
        or row_data->>'deleted_at' is not null then raise exception 'Tenant mismatch'; end if;
      if invitation_table in ('account_roles','account_units') and row_data->>'account_id' is distinct from account->>'id'
        then raise exception 'Foreign account link'; end if;
      -- Ne garder que des colonnes connues du schéma pour empêcher l'injection
      -- de tables ou de champs privés, même par un client modifié.
      select coalesce(jsonb_object_agg(k.key,k.value), '{}'::jsonb) into row_data
      from jsonb_each(row_data) k where k.key not in
        ('password_hash','activation_code_hash','activation_expires_at','auth_provider_id','email','contact_phone','token_hash')
      and exists(select 1 from information_schema.columns c
        where c.table_schema='public' and c.table_name=invitation_table and c.column_name=k.key);
      clean_rows := clean_rows || jsonb_build_array(row_data);
    end loop;
    clean_tables := clean_tables || jsonb_build_object(invitation_table,clean_rows);
  end loop;
  -- L'identité de l'établissement vient du serveur, pas du client.
  clean_tables := jsonb_set(clean_tables,'{establishments}',jsonb_build_array(to_jsonb(tenant)));
  -- Republier la même invitation après une réponse perdue ne la réactive pas.
  if exists(select 1 from private.staff_invitations i where i.account_id=(account->>'id')::uuid
    and i.code_hash=encode(extensions.digest(p_code,'sha256'),'hex')) then return; end if;
  insert into private.staff_invitations(account_id,establishment_id,publisher_id,code_hash,expires_at,snapshot)
  values((account->>'id')::uuid,owner.establishment_id,auth.uid(),encode(extensions.digest(p_code,'sha256'),'hex'),
    p_expires_at,jsonb_build_object('schema_version',1,'establishment_id',owner.establishment_id,
      'account_id',account->>'id','tables',clean_tables))
  on conflict (account_id) do update set code_hash=excluded.code_hash,expires_at=excluded.expires_at,
    snapshot=excluded.snapshot,publisher_id=excluded.publisher_id,claimed_by=null,claimed_at=null,
    revoked_at=null,published_at=now();
end;
$$;
revoke all on function private.publish_staff_invitation(text,timestamptz,jsonb) from public,anon;
grant execute on function private.publish_staff_invitation(text,timestamptz,jsonb) to authenticated;


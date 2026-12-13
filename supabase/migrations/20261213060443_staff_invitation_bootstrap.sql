-- Invitations d'amorçage : organisation et compte invité uniquement.
-- Les tables métier restent fermées ; le propriétaire publie une copie locale.
create table private.staff_invitations (
  account_id uuid primary key,
  establishment_id uuid not null references public.establishments(id),
  publisher_id uuid not null references auth.users(id),
  code_hash text not null unique,
  expires_at timestamptz not null,
  snapshot jsonb not null,
  claimed_by uuid,
  claimed_at timestamptz,
  revoked_at timestamptz,
  published_at timestamptz not null default now()
);
alter table private.staff_invitations enable row level security;
revoke all on private.staff_invitations from public, anon, authenticated;

-- Frein global durable, y compris pour les codes inexistants. Les erreurs sont
-- retournées en JSON : une exception annulerait aussi le compteur d'essais.
create table private.invitation_rate_limits (
  slot boolean primary key default true check (slot),
  window_start timestamptz not null,
  attempts integer not null
);
alter table private.invitation_rate_limits enable row level security;
revoke all on private.invitation_rate_limits from public, anon, authenticated;

create function private.invitation_attempt_allowed()
returns boolean language plpgsql security definer set search_path = '' as $$
declare total integer;
begin
  insert into private.invitation_rate_limits(slot, window_start, attempts)
    values(true, clock_timestamp(), 1)
  on conflict (slot) do update set
    attempts = case when private.invitation_rate_limits.window_start < clock_timestamp() - interval '1 minute'
      then 1 else private.invitation_rate_limits.attempts + 1 end,
    window_start = case when private.invitation_rate_limits.window_start < clock_timestamp() - interval '1 minute'
      then clock_timestamp() else private.invitation_rate_limits.window_start end
  returning attempts into total;
  return total <= 60;
end;
$$;
revoke all on function private.invitation_attempt_allowed() from public, anon, authenticated;

create function private.publish_staff_invitation(p_code text, p_expires_at timestamptz, p_snapshot jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare
  owner public.accounts%rowtype;
  tenant public.establishments%rowtype;
  account jsonb;
  row_data jsonb;
  clean_tables jsonb := '{}'::jsonb;
  clean_rows jsonb;
  table_name text;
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
  foreach table_name in array allowed_tables loop
    if jsonb_typeof(p_snapshot->'tables'->table_name) is distinct from 'array'
      then raise exception 'Missing organization table'; end if;
    clean_rows := '[]'::jsonb;
    for row_data in select value from jsonb_array_elements(p_snapshot->'tables'->table_name) loop
      if row_data->>'establishment_id' is distinct from owner.establishment_id::text
        or row_data->>'deleted_at' is not null then raise exception 'Tenant mismatch'; end if;
      if table_name in ('account_roles','account_units') and row_data->>'account_id' is distinct from account->>'id'
        then raise exception 'Foreign account link'; end if;
      -- Ne garder que des colonnes connues du schéma pour empêcher l'injection
      -- de tables ou de champs privés, même par un client modifié.
      select coalesce(jsonb_object_agg(k.key,k.value), '{}'::jsonb) into row_data
      from jsonb_each(row_data) k where k.key not in
        ('password_hash','activation_code_hash','activation_expires_at','auth_provider_id','email','contact_phone','token_hash')
      and exists(select 1 from information_schema.columns c
        where c.table_schema='public' and c.table_name=publish_staff_invitation.table_name and c.column_name=k.key);
      clean_rows := clean_rows || jsonb_build_array(row_data);
    end loop;
    clean_tables := clean_tables || jsonb_build_object(table_name,clean_rows);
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

create function private.read_staff_invitation(p_code text, p_request_id uuid default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  invite private.staff_invitations%rowtype;
  account jsonb;
  establishment jsonb;
  roles text;
  services text;
  result jsonb;
begin
  if not private.invitation_attempt_allowed() then return jsonb_build_object('error','rate_limited'); end if;
  if p_code is null or p_code !~ '^[A-Z0-9]{6}$' then return jsonb_build_object('error','invalid'); end if;
  select * into invite from private.staff_invitations i
    where i.code_hash=encode(extensions.digest(p_code,'sha256'),'hex') for update;
  if invite.account_id is null or invite.revoked_at is not null or not exists (
    select 1 from public.establishments e join public.accounts a on a.id=e.owner_account_id
      join auth.users u on u.id::text=a.auth_provider_id
    where e.id=invite.establishment_id and e.status='active' and e.deleted_at is null
      and a.is_owner and a.status='active' and a.deleted_at is null
      and u.id=invite.publisher_id and u.email_confirmed_at is not null and u.is_anonymous is not true
  ) then return jsonb_build_object('error','invalid'); end if;
  if invite.claimed_by is not null and (p_request_id is null or p_request_id<>invite.claimed_by)
    then return jsonb_build_object('error','used'); end if;
  if (invite.claimed_by is null and invite.expires_at<=now()) or
     (invite.claimed_by is not null and invite.claimed_at<now()-interval '1 day')
    then return jsonb_build_object('error','expired'); end if;
  account := invite.snapshot->'tables'->'accounts'->0;
  if p_request_id is not null then
    update private.staff_invitations set claimed_by=p_request_id,claimed_at=coalesce(claimed_at,now())
      where account_id=invite.account_id;
    account := account || jsonb_build_object('status','active','activated_at',coalesce(invite.claimed_at,now()),
      'activation_attempts',0,'activation_code_hash',null,'activation_expires_at',null,'password_hash',null);
    result := jsonb_set(invite.snapshot,'{tables,accounts}',jsonb_build_array(account));
    return result;
  end if;
  establishment := invite.snapshot->'tables'->'establishments'->0;
  select string_agg(r->>'name',' · ' order by r->>'name') into roles
    from jsonb_array_elements(invite.snapshot->'tables'->'roles') r
    where exists(select 1 from jsonb_array_elements(invite.snapshot->'tables'->'account_roles') l where l->>'role_id'=r->>'id');
  select string_agg(u->>'name',' · ' order by u->>'name') into services
    from jsonb_array_elements(invite.snapshot->'tables'->'units') u
    where exists(select 1 from jsonb_array_elements(invite.snapshot->'tables'->'account_units') l where l->>'unit_id'=u->>'id');
  return jsonb_build_object('initials',upper(left(account->>'last_name',1)||left(account->>'first_name',1)),
    'full_name',concat_ws(' ',account->>'last_name',account->>'first_name'),
    'identifier',account->>'username','role_label',coalesce(roles,''),'service_name',coalesce(services,''),
    'establishment_name',establishment->>'name',
    'establishment_place',concat_ws(' · ',nullif(establishment->>'city',''),nullif(establishment->>'country','')));
end;
$$;
revoke all on function private.read_staff_invitation(text,uuid) from public;
grant execute on function private.read_staff_invitation(text,uuid) to anon,authenticated;

create function private.revoke_staff_invitation(p_account_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update private.staff_invitations i set revoked_at=now()
    where i.account_id=p_account_id and exists (
      select 1 from public.accounts a join public.establishments e on e.owner_account_id=a.id
        join auth.users u on u.id::text=a.auth_provider_id
      where u.id=auth.uid() and u.email_confirmed_at is not null and u.is_anonymous is not true
        and a.is_owner and a.status='active' and a.deleted_at is null
        and e.status='active' and e.deleted_at is null and e.id=i.establishment_id
    );
  if exists(select 1 from private.staff_invitations i where i.account_id=p_account_id and i.revoked_at is null)
    then raise exception 'Owner required' using errcode='42501'; end if;
end;
$$;
revoke all on function private.revoke_staff_invitation(uuid) from public,anon;
grant execute on function private.revoke_staff_invitation(uuid) to authenticated;

grant usage on schema private to anon,authenticated;
create function public.publish_staff_invitation(p_code text,p_expires_at timestamptz,p_snapshot jsonb)
returns void language sql security invoker set search_path = '' as $$
  select private.publish_staff_invitation(p_code,p_expires_at,p_snapshot);
$$;
revoke all on function public.publish_staff_invitation(text,timestamptz,jsonb) from public,anon;
grant execute on function public.publish_staff_invitation(text,timestamptz,jsonb) to authenticated;
create function public.check_staff_invitation(p_code text)
returns jsonb language sql security invoker set search_path = '' as $$
  select private.read_staff_invitation(p_code,null);
$$;
revoke all on function public.check_staff_invitation(text) from public;
grant execute on function public.check_staff_invitation(text) to anon,authenticated;
create function public.claim_staff_invitation(p_code text,p_request_id uuid)
returns jsonb language sql security invoker set search_path = '' as $$
  select case when p_request_id is null then jsonb_build_object('error','invalid')
    else private.read_staff_invitation(p_code,p_request_id) end;
$$;
revoke all on function public.claim_staff_invitation(text,uuid) from public;
grant execute on function public.claim_staff_invitation(text,uuid) to anon,authenticated;
create function public.revoke_staff_invitation(p_account_id uuid)
returns void language sql security invoker set search_path = '' as $$
  select private.revoke_staff_invitation(p_account_id);
$$;
revoke all on function public.revoke_staff_invitation(uuid) from public,anon;
grant execute on function public.revoke_staff_invitation(uuid) to authenticated;

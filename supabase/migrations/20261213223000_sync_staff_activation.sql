-- L'activation serveur doit être versionnée et publiée comme les écritures
-- des appareils. Une simple UPDATE n'atteint jamais les curseurs déjà ouverts.
create or replace function private.sync_staff_activation(p_account_id uuid,p_activated_at timestamptz)
returns void language plpgsql security definer set search_path='' as $$
declare a public.accounts%rowtype; stamp text; prior text; millis bigint;
begin
  select * into a from public.accounts where id=p_account_id;
  if a.id is null then return; end if;
  -- Même verrou que sync_exchange : aucune page ne saute cette transaction.
  perform pg_advisory_xact_lock(hashtextextended(a.establishment_id::text,0));
  select * into a from public.accounts where id=p_account_id for update;
  if a.is_owner or a.deleted_at is not null or a.status='disabled' then return; end if;
  select max(v collate "C") into prior from (
    select hlc as v from private.sync_field_versions
      where establishment_id=a.establishment_id and table_name='accounts' and row_id=a.id
    union all select a.updated_at
  ) clocks where v ~ '^[0-9]{15}-[0-9a-f]{4}-';
  -- Avancer au-delà de toute version connue, même avec une horloge décalée.
  millis := greatest(floor(extract(epoch from clock_timestamp())*1000)::bigint,
    coalesce(left(prior,15)::bigint+1,0));
  stamp := lpad(millis::text,15,'0')||'-0000-server';
  update public.accounts set status='active',activated_at=coalesce(p_activated_at,activated_at,now()),
    activation_code_hash=null,activation_expires_at=null,activation_attempts=0,updated_at=stamp
    where id=a.id;
  insert into private.sync_field_versions(establishment_id,table_name,row_id,field,hlc)
    select a.establishment_id,'accounts',a.id,k,stamp
    from unnest(array['status','activated_at','activation_attempts']) k
    on conflict(establishment_id,table_name,row_id,field) do update set hlc=excluded.hlc;
  -- Copie minimale : ni mot de passe, ni code, ni identité Auth.
  insert into private.sync_feed(establishment_id,snapshot)
    select a.establishment_id,jsonb_build_object('table','accounts','row',jsonb_build_object(
      'id',id,'establishment_id',establishment_id,'status',status,
      'activated_at',activated_at,'activation_attempts',activation_attempts,'updated_at',stamp))
    from public.accounts where id=a.id;
end $$;
revoke all on function private.sync_staff_activation(uuid,timestamptz) from public,anon,authenticated;

create or replace function private.sync_identity(p_device_id uuid,p_account_id uuid,p_public_key text,p_owner_uid uuid,p_claim_id uuid,p_enrollment jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a public.accounts%rowtype; d public.devices%rowtype; invite private.staff_invitations%rowtype; roster jsonb;
begin
  -- Le reçu d'enrôlement local porte la signature d'un appareil déjà connu.
  -- Cette signature est vérifiée par l'Edge Function avant ce point privilégié.
  if p_enrollment is not null and not exists(select 1 from public.devices where id=p_device_id) then
    if p_enrollment->>'table'<>'devices' or p_enrollment->>'action'<>'insert'
      or p_enrollment->>'row_id'<>p_device_id::text
      or p_enrollment->'changes'->>'public_key'<>p_public_key
      or p_enrollment->'changes'->>'account_id'<>p_account_id::text
      then raise exception 'Invalid local enrollment' using errcode='42501'; end if;
    select * into a from public.accounts where id=p_account_id and deleted_at is null and status<>'disabled';
    if a.id is null then raise exception 'Synchronize account first' using errcode='42501'; end if;
    perform pg_advisory_xact_lock(hashtextextended(a.establishment_id::text,0));
    perform private.sync_apply(a.establishment_id,p_enrollment);
  end if;
  select * into d from public.devices where id=p_device_id;
  if d.id is not null then
    if d.public_key<>p_public_key or d.account_id<>p_account_id or d.revoked_at is not null or d.deleted_at is not null
      then raise exception 'Device refused' using errcode='42501'; end if;
    select * into a from public.accounts where id=d.account_id and status<>'disabled' and deleted_at is null;
  else
    select * into a from public.accounts where id=p_account_id and status='active' and deleted_at is null
      and is_owner and auth_provider_id=p_owner_uid::text
      and exists(select 1 from auth.users where id=p_owner_uid and email_confirmed_at is not null and is_anonymous is not true);
    if a.id is null then
      select * into invite from private.staff_invitations where claimed_by=p_claim_id
        and account_id=p_account_id and sync_public_key=p_public_key and revoked_at is null
        and claimed_at>now()-interval '1 day' for update;
      if invite.account_id is null or exists(select 1 from public.devices where account_id=p_account_id and public_key=p_public_key)
        then raise exception 'Enrollment refused' using errcode='42501'; end if;
      select * into a from public.accounts where id=p_account_id and deleted_at is null and status<>'disabled';
      -- Le propriétaire doit avoir synchronisé la création et les droits du compte.
      if a.id is null then raise exception 'Synchronize invitation first' using errcode='42501'; end if;
      perform private.sync_staff_activation(a.id,invite.claimed_at);
      a.status := 'active';
    end if;
    if not exists(select 1 from public.establishments where id=a.establishment_id and status='active' and deleted_at is null)
      then raise exception 'Establishment refused' using errcode='42501'; end if;
    insert into public.devices(id,establishment_id,account_id,platform,public_key,token_hash,enrolled_at,enrolled_by,updated_at)
      values(p_device_id,a.establishment_id,a.id,'android',p_public_key,'signature-only',now(),a.id,'000000000000000-0000-'||p_device_id::text);
  end if;
  if a.id is null or not exists(select 1 from public.establishments where id=a.establishment_id and status='active' and deleted_at is null)
    then raise exception 'Account refused' using errcode='42501'; end if;
  select coalesce(jsonb_agg(to_jsonb(dev)-'token_hash'-'last_sync_at'),'[]'::jsonb) into roster
    from public.devices dev where dev.establishment_id=a.establishment_id;
  return jsonb_build_object('establishment_id',a.establishment_id,'account_id',a.id,'devices',roster);
end $$;
revoke all on function private.sync_identity(uuid,uuid,text,uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function private.sync_identity(uuid,uuid,text,uuid,uuid,jsonb) to service_role;
-- Rattrapage des invitations déjà enrôlées : ne réactive jamais un compte
-- suspendu, supprimé ou repassé en attente pour une nouvelle invitation.
do $$
declare entry record;
begin
  for entry in
    select a.id,i.claimed_at from public.accounts a
      join private.staff_invitations i on i.account_id=a.id and i.establishment_id=a.establishment_id
    where a.status='active' and not a.is_owner and a.deleted_at is null
      and i.claimed_at is not null and i.revoked_at is null
      and exists(select 1 from public.devices d where d.account_id=a.id
        and d.establishment_id=a.establishment_id and d.public_key=i.sync_public_key
        and d.deleted_at is null and d.revoked_at is null)
    order by a.establishment_id,a.id
  loop
    perform private.sync_staff_activation(entry.id,entry.claimed_at);
  end loop;
end $$;

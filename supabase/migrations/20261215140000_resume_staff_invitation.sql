-- La fonction Edge a vérifié la signature de l'enveloppe. Une réinstallation
-- peut conserver la clé mais générer un nouvel identifiant d'appareil.
create or replace function private.resume_staff_invitation(
  p_account uuid,p_tenant uuid,p_claim uuid,p_key text
) returns void language plpgsql security definer set search_path='' as $$
declare invite private.staff_invitations%rowtype; stamp text; known boolean;
begin
  select * into invite from private.staff_invitations where account_id=p_account
    and establishment_id=p_tenant and claimed_by=p_claim and sync_public_key=p_key
    and revoked_at is null and claimed_at>now()-interval '1 day' for update;
  if invite.account_id is null then raise exception 'Invalid receipt' using errcode='42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_tenant::text,0));
  stamp:=invite.snapshot#>>'{tables,accounts,0,updated_at}';
  select exists(select 1 from public.devices where account_id=p_account and public_key=p_key) into known;
  if exists(select 1 from public.devices where account_id=p_account and public_key=p_key
      and (revoked_at is not null or deleted_at is not null))
    then raise exception 'Revoked key' using errcode='42501'; end if;
  -- Un ancien reçu ne doit jamais annuler une nouvelle mise en attente.
  -- Attendre aussi la création du compte si le journal arrive après le code.
  if not exists(
    select 1 from public.accounts a left join private.sync_field_versions v
      on v.establishment_id=a.establishment_id and v.row_id=a.id
        and v.table_name='accounts' and v.field='status'
    where a.id=p_account and a.establishment_id=p_tenant and not a.is_owner
      and a.deleted_at is null and a.status='pending'
      and (v.hlc=stamp or (not known and stamp is null))
  ) then raise exception 'Invitation version mismatch' using errcode='42501'; end if;
  perform private.sync_staff_activation(p_account,invite.claimed_at);
end $$;
revoke all on function private.resume_staff_invitation(uuid,uuid,uuid,text) from public,anon,authenticated;

create or replace function private.sync_identity(p_device_id uuid,p_account_id uuid,p_public_key text,p_owner_uid uuid,p_claim_id uuid,p_enrollment jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a public.accounts%rowtype; d public.devices%rowtype; roster jsonb;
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
    if a.status='pending' and p_claim_id is not null then
      perform private.resume_staff_invitation(a.id,a.establishment_id,p_claim_id,p_public_key);
    end if;
  else
    select * into a from public.accounts where id=p_account_id and status='active' and deleted_at is null
      and is_owner and auth_provider_id=p_owner_uid::text
      and exists(select 1 from auth.users where id=p_owner_uid and email_confirmed_at is not null and is_anonymous is not true);
    if a.id is null then
      select * into a from public.accounts where id=p_account_id and deleted_at is null
        and status='pending' and not is_owner;
      if a.id is null then raise exception 'Synchronize invitation first' using errcode='42501'; end if;
      perform private.resume_staff_invitation(a.id,a.establishment_id,p_claim_id,p_public_key);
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

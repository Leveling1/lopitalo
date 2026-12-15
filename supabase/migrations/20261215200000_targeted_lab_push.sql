-- Les jetons ne doivent jamais apparaître dans le registre partagé des appareils.
create table private.push_devices (
  device_id uuid primary key references public.devices(id) on delete cascade,
  token text unique,
  seen_at timestamptz not null
);
create table private.push_jobs (
  id uuid primary key default gen_random_uuid(),
  device_id uuid not null references private.push_devices(device_id) on delete cascade,
  result_id uuid not null references public.exam_results(id) on delete cascade,
  expires_at timestamptz not null default now()+interval '1 hour',
  retry_at timestamptz not null default now(),
  unique(device_id,result_id)
);
create index push_retry on private.push_jobs(retry_at);
create table private.push_settings (singleton boolean primary key check(singleton), enabled boolean not null default false);
insert into private.push_settings(singleton) values(true);
alter table private.push_devices enable row level security;
alter table private.push_jobs enable row level security;
alter table private.push_settings enable row level security;
revoke all on private.push_devices,private.push_jobs,private.push_settings from public,anon,authenticated;

-- Vérifié à la création et juste avant chaque tentative, y compris après suspension.
create function private.lab_push_allowed(p_device uuid,p_result uuid) returns boolean
language sql stable set search_path='' as $$
 select exists (
   select 1 from public.exam_results r
   join public.exam_requests q on q.id=r.request_id and q.establishment_id=r.establishment_id
     and q.patient_id=r.patient_id and q.deleted_at is null
   join public.accounts a on a.id=q.requested_by and a.establishment_id=q.establishment_id
     and a.status='active' and a.deleted_at is null
   join public.establishments e on e.id=a.establishment_id and e.status='active' and e.deleted_at is null
   join public.devices d on d.account_id=a.id and d.establishment_id=e.id
     and d.revoked_at is null and d.deleted_at is null
   join private.push_devices b on b.device_id=d.id and b.token is not null and b.seen_at>now()-interval '30 days'
   where r.id=p_result and r.deleted_at is null and d.id=p_device and (
     a.is_owner or exists (
       select 1 from public.account_roles ar
       join public.roles ro on ro.id=ar.role_id and ro.establishment_id=e.id and ro.deleted_at is null
       join public.role_permissions rp on rp.role_id=ro.id and rp.establishment_id=e.id and rp.deleted_at is null
       where ar.account_id=a.id and ar.establishment_id=e.id and ar.deleted_at is null
         and rp.permission_code='lab.request' and (ro.scope='establishment'
           or private.sync_covers(a.id,e.id,'exam_requests',to_jsonb(q),'lab.request'))
     )
   )
 );
$$;
create function private.queue_lab_push() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if (select enabled from private.push_settings where singleton) then
    insert into private.push_jobs(device_id,result_id)
      select d.id,new.id from public.exam_requests q join public.devices d
        on d.account_id=q.requested_by and d.establishment_id=q.establishment_id
      where q.id=new.request_id and q.establishment_id=new.establishment_id
        and private.lab_push_allowed(d.id,new.id) on conflict do nothing;
  end if;
  return new;
end $$;
create trigger queue_lab_push after insert on public.exam_results
  for each row execute function private.queue_lab_push();

-- Seule la fonction Edge peut lier le jeton signé après acceptation du nonce.
create function private.sync_push(p_device uuid,p_nonce uuid,p_token text,p_send boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
declare stamp timestamptz; jobs jsonb;
begin
  select n.seen_at into stamp from private.sync_nonces n
    join public.devices d on d.id=n.device_id and d.revoked_at is null and d.deleted_at is null
    join public.accounts a on a.id=d.account_id and a.establishment_id=d.establishment_id
      and a.status='active' and a.deleted_at is null
    where n.device_id=p_device and n.nonce=p_nonce and n.seen_at>now()-interval '10 minutes';
  if stamp is null then raise exception 'Invalid exchange' using errcode='42501'; end if;
  if p_token is not null then
    if p_token<>'' and (length(p_token) not between 20 and 4096 or p_token !~ '^[a-zA-Z0-9:_-]+$') then
      raise exception 'Invalid registration' using errcode='22023';
    end if;
    insert into private.push_devices(device_id,token,seen_at) values(p_device,nullif(p_token,''),stamp)
      on conflict(device_id) do update set token=excluded.token,seen_at=excluded.seen_at
      where private.push_devices.seen_at<=excluded.seen_at;
    if found and p_token='' then delete from private.push_jobs where device_id=p_device; end if;
  end if;
  if p_send is not true or not (select enabled from private.push_settings where singleton)
    then return '{"jobs":[]}'::jsonb; end if;
  delete from private.push_jobs where expires_at<=now();
  with picked as (
    select j.id,b.token from private.push_jobs j join private.push_devices b using(device_id)
    where j.retry_at<=now() and private.lab_push_allowed(j.device_id,j.result_id)
    order by j.retry_at limit 10 for update of j skip locked
  ), leased as (
    update private.push_jobs j set retry_at=now()+interval '2 minutes'
    from picked p where j.id=p.id returning j.id,p.token
  ) select coalesce(jsonb_agg(to_jsonb(l)),'[]'::jsonb) into jobs from leased l;
  return jsonb_build_object('jobs',jobs);
end $$;
create function private.finish_push(p_job uuid,p_token text,p_invalid boolean)
returns void language plpgsql security definer set search_path='' as $$
declare target uuid;
begin
  delete from private.push_jobs where id=p_job returning device_id into target;
  if p_invalid then
    update private.push_devices set token=null where device_id=target and token=p_token;
  end if;
end $$;
create function public.sync_push(p_device uuid,p_nonce uuid,p_token text,p_send boolean)
returns jsonb language sql security invoker set search_path='' as $$
  select private.sync_push(p_device,p_nonce,p_token,p_send);
$$;
create function public.finish_push(p_job uuid,p_token text,p_invalid boolean)
returns void language sql security invoker set search_path='' as $$
  select private.finish_push(p_job,p_token,p_invalid);
$$;
revoke all on function private.queue_lab_push(),private.lab_push_allowed(uuid,uuid),
  private.sync_push(uuid,uuid,text,boolean),public.sync_push(uuid,uuid,text,boolean),
  private.finish_push(uuid,text,boolean),public.finish_push(uuid,text,boolean) from public,anon,authenticated;
grant execute on function private.sync_push(uuid,uuid,text,boolean),public.sync_push(uuid,uuid,text,boolean),
  private.finish_push(uuid,text,boolean),public.finish_push(uuid,text,boolean) to service_role;

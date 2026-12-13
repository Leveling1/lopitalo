-- Amorçage strict : seul un propriétaire avec e-mail confirmé peut créer.
-- Aucune ouverture des tables ni des politiques existantes.
create or replace function private.create_establishment(draft jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  eid uuid; aid uuid := gen_random_uuid(); uid uuid; rid uuid; role_id uuid;
  stamp text := 'bootstrap:' || clock_timestamp()::text;
  item jsonb; room jsonb; bed jsonb; level jsonb;
  service text; position integer; right_index integer; email text;
  codes text[] := array['patient.read','patient.admit','vitals.write','lab.request','lab.result.write','staff.manage','settings.manage'];
begin
  if actor is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select u.email into email from auth.users u where u.id = actor and u.email_confirmed_at is not null and u.is_anonymous is not true;
  if email is null then raise exception 'Confirmed email required' using errcode = '42501'; end if;
  if pg_column_size(draft) > 1048576 or jsonb_typeof(draft) <> 'object' then raise exception 'Invalid draft'; end if;
  if coalesce(lower(btrim(draft->'admin'->>'email')), '') <> lower(email) then raise exception 'Email mismatch' using errcode = '42501'; end if;
  if exists (select from unnest(array[draft->>'name',draft->>'type',draft->>'country',draft->>'city',draft->>'timezone',draft->'admin'->>'last_name',draft->'admin'->>'first_name']) v where coalesce(length(btrim(v)),0) not between 1 and 200) then raise exception 'Incomplete draft'; end if;
  if jsonb_typeof(draft->'services') is distinct from 'array' or jsonb_typeof(draft->'rooms') is distinct from 'array' or jsonb_typeof(draft->'roles') is distinct from 'array' or jsonb_typeof(draft->'levels') is distinct from 'array' then raise exception 'Invalid lists'; end if;
  if jsonb_array_length(draft->'services') > 200 or jsonb_array_length(draft->'rooms') > 1000 or jsonb_array_length(draft->'roles') > 100 or jsonb_array_length(draft->'levels') > 50 then raise exception 'Draft too large'; end if;
  perform pg_advisory_xact_lock(hashtextextended(actor::text, 0));
  select a.establishment_id into eid from public.accounts a where a.auth_provider_id = actor::text and a.is_owner;
  if eid is not null then return eid; end if;
  eid := gen_random_uuid();
  insert into public.establishments(id,establishment_id,updated_at,code,name,type,country,city,timezone,locale,status,owner_account_id)
    values(eid,eid,stamp,replace(eid::text,'-',''),btrim(draft->>'name'),draft->>'type',draft->>'country',draft->>'city',draft->>'timezone','fr','active',aid);
  insert into public.accounts(id,establishment_id,updated_at,username,last_name,first_name,job_title,email,auth_provider_id,is_owner,status,activated_at)
    values(aid,eid,stamp,'owner-'||actor::text,btrim(draft->'admin'->>'last_name'),btrim(draft->'admin'->>'first_name'),draft->'admin'->>'function',email,actor::text,true,'active',now());
  if (select count(*) from jsonb_array_elements_text(draft->'services')) <> (select count(distinct lower(btrim(value))) from jsonb_array_elements_text(draft->'services')) then raise exception 'Duplicate services'; end if;
  for service in select jsonb_array_elements_text(draft->'services') loop
    if length(btrim(service)) not between 1 and 200 then raise exception 'Invalid service'; end if;
    uid := gen_random_uuid();
    insert into public.units(id,establishment_id,updated_at,kind,name,short_name) values(uid,eid,stamp,'service',service,service);
    for room in select value from jsonb_array_elements(draft->'rooms') where value->>'service'=service loop
      if coalesce(length(btrim(room->>'name')),0) not between 1 and 200 or coalesce(length(btrim(room->>'prefix')),0) not between 1 and 100 or jsonb_typeof(room->'beds') is distinct from 'array' then raise exception 'Invalid room'; end if;
      if jsonb_array_length(room->'beds') not between 1 and 500 then raise exception 'Invalid beds'; end if;
      rid := gen_random_uuid();
      insert into public.rooms(id,establishment_id,updated_at,unit_id,name,prefix) values(rid,eid,stamp,uid,btrim(room->>'name'),room->>'prefix');
      for bed in select value from jsonb_array_elements(room->'beds') loop
        if jsonb_typeof(bed) <> 'string' or length(bed #>> '{}') not between 1 and 200 then raise exception 'Invalid bed'; end if;
        insert into public.beds(id,establishment_id,updated_at,room_id,label,status) values(gen_random_uuid(),eid,stamp,rid,bed #>> '{}','available');
      end loop;
    end loop;
  end loop;
  if exists(select from jsonb_array_elements(draft->'rooms') r where not (draft->'services' ? (r->>'service'))) then raise exception 'Unknown service'; end if;
  position := 0;
  for item in select value from jsonb_array_elements(draft->'roles') loop
    if coalesce(length(btrim(item->>'name')),0) not between 1 and 200 or jsonb_typeof(item->'rights') is distinct from 'array' then raise exception 'Invalid role'; end if;
    if jsonb_array_length(item->'rights') <> 7 or exists(select from jsonb_array_elements(item->'rights') v where jsonb_typeof(v) <> 'boolean') then raise exception 'Invalid rights'; end if;
    role_id := gen_random_uuid();
    insert into public.roles(id,establishment_id,updated_at,name,scope,is_system,sort_order) values(role_id,eid,stamp,btrim(item->>'name'),'establishment',false,position);
    for right_index in 0..6 loop
      if (item->'rights'->>right_index)::boolean then
        insert into public.role_permissions(id,establishment_id,updated_at,role_id,permission_code) values(gen_random_uuid(),eid,stamp,role_id,codes[right_index+1]);
      end if;
    end loop;
    position := position+1;
  end loop;
  position := 0;
  for level in select value from jsonb_array_elements(draft->'levels') loop
    if coalesce(length(btrim(level->>'name')),0) not between 1 and 200 or coalesce(level->>'tone','') not in ('standard','watch','urgent') or (level->>'delay')::integer not between 0 and 10080 then raise exception 'Invalid priority'; end if;
    insert into public.priority_levels(id,establishment_id,updated_at,name,tone,sort_order,default_unseen_delay_min,is_default) values(gen_random_uuid(),eid,stamp,btrim(level->>'name'),level->>'tone',position,(level->>'delay')::integer,position=0);
    position := position+1;
  end loop;
  insert into public.establishment_settings(id,establishment_id,updated_at,key,value_json) values(gen_random_uuid(),eid,stamp,'registration',draft);
  return eid;
end;
$$;
revoke all on function private.create_establishment(jsonb) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.create_establishment(jsonb) to authenticated;

create or replace function public.create_establishment(draft jsonb)
returns uuid language sql security invoker set search_path = '' as $$
  select private.create_establishment(draft);
$$;
revoke all on function public.create_establishment(jsonb) from public, anon;
grant execute on function public.create_establishment(jsonb) to authenticated;

-- Le catalogue est fixé par le code, sans aucun rôle ou service prérempli.
insert into public.permissions(id,updated_at,code,module,label)
select gen_random_uuid(),'bootstrap:permissions:v1',v.code,v.module,v.label from (values
 ('patient.read','patients','Voir les patients'),('patient.admit','patients','Admettre, faire sortir'),
 ('vitals.write','vitals','Saisir les constantes'),('lab.request','lab','Demander un examen'),
 ('lab.result.write','lab','Saisir un résultat'),('staff.manage','users','Gérer le personnel'),('settings.manage','settings','Paramètres')
) as v(code,module,label) on conflict(code) do nothing;

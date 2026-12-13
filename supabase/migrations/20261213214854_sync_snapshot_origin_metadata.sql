-- Compatibilité des copies serveur historiques avec les colonnes locales obligatoires.
create or replace function private.sync_exchange(p_device_id uuid,p_nonce uuid,p_cursor text,p_operations jsonb,p_limit int default 100)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 d public.devices%rowtype; a public.accounts%rowtype; eid uuid; op jsonb; value jsonb;
 t text; row_data jsonb; rows jsonb; after_seq bigint; next_seq bigint; max_seq bigint; batch jsonb;
 acks jsonb := '[]'::jsonb; ops jsonb := '[]'::jsonb; snapshots jsonb := '[]'::jsonb;
 permission text; whole boolean; own public.accounts%rowtype; fresh_ids uuid[] := '{}'::uuid[];
begin
 select * into d from public.devices where id=p_device_id and revoked_at is null and deleted_at is null;
 select * into a from public.accounts where id=d.account_id and status<>'disabled' and deleted_at is null;
 eid := d.establishment_id;
 if a.id is null or not exists(select 1 from public.establishments where id=eid and status='active' and deleted_at is null)
   then raise exception 'Sync denied' using errcode='42501'; end if;
 -- Avant toute séquence : garantit que le curseur ne saute pas une transaction
 -- qui se serait validée après une transaction plus récente.
 perform pg_advisory_xact_lock(hashtextextended(eid::text,0));
 if p_limit not between 1 and 100 or jsonb_typeof(p_operations)<>'array' or jsonb_array_length(p_operations)>100 or pg_column_size(p_operations)>524288
   then raise exception 'Invalid batch' using errcode='22023'; end if;
 if p_cursor is not null and p_cursor !~ '^[0-9]{1,19}$' then raise exception 'Invalid cursor' using errcode='22023'; end if;
 after_seq := coalesce(p_cursor,'0')::bigint;
 delete from private.sync_nonces where seen_at<now()-interval '10 minutes';
 insert into private.sync_nonces(device_id,nonce) values(p_device_id,p_nonce);
 if not exists(select 1 from private.sync_tenants where establishment_id=eid) then
   insert into private.sync_tenants values(eid);
   for t in select table_name from private.sync_table_policy order by table_name loop
     execute format('select coalesce(jsonb_agg(to_jsonb(t) order by id),''[]''::jsonb) from public.%I t where establishment_id=$1',t) into rows using eid;
     for row_data in select * from jsonb_array_elements(rows) loop
       if t='accounts' then row_data := row_data-'password_hash'-'activation_code_hash'-'activation_expires_at'-'auth_provider_id'; end if;
       if t='devices' then row_data := row_data-'token_hash'-'last_sync_at'; end if;
       if row_data->>'updated_at' !~ '^[0-9]{15}-[0-9a-f]{4}-' then
         row_data := jsonb_set(row_data,'{updated_at}','"000000000000000-0000-server"'); end if;
       insert into private.sync_field_versions(establishment_id,table_name,row_id,field,hlc)
         select eid,t,(row_data->>'id')::uuid,k,row_data->>'updated_at' from jsonb_object_keys(row_data) k
         on conflict do nothing;
       insert into private.sync_feed(establishment_id,snapshot) values(eid,jsonb_build_object('table',t,'row',row_data,'baseline',true));
     end loop;
   end loop;
 end if;
 for op in select * from jsonb_array_elements(p_operations) loop
   if not exists(select 1 from public.ops where id=(op->>'id')::uuid) then fresh_ids := array_append(fresh_ids,(op->>'id')::uuid); end if;
   perform private.sync_apply(eid,op);
   acks := acks || jsonb_build_array(op->>'id');
 end loop;
 if not exists(select 1 from public.accounts where id=d.account_id and status='active' and deleted_at is null) then raise exception 'Activation required' using errcode='42501'; end if;
 -- Le périmètre est contrôlé après matérialisation : une admission du même
 -- lot peut prouver le service d'un nouveau patient, même si elle vient après.
 for op in select * from jsonb_array_elements(p_operations) loop
   if not (op->>'id')::uuid=any(fresh_ids) then continue; end if;
   select * into own from public.accounts where id=(op->>'account_id')::uuid;
   t := op->>'table';
   if own.is_owner or (t='devices' and op->>'row_id'=op->>'device_id') or
      (t='accounts' and op->>'row_id'=op->>'account_id') then continue; end if;
   select permission_code into permission from private.sync_table_policy where table_name=t;
   if t='exam_request_events' and op->'changes'->>'event'='requested' then permission := 'lab.request'; end if;
   if t='exam_requests' and op->>'action'='update' and private.sync_object_length(op->'changes')=1 and op->'changes'->>'current_status' in ('received','result_entered') then permission := 'lab.result.write'; end if;
   select exists(select 1 from public.account_roles ar join public.roles r on r.id=ar.role_id and r.establishment_id=ar.establishment_id
     join public.role_permissions rp on rp.role_id=r.id and rp.establishment_id=r.establishment_id
     where ar.account_id=own.id and ar.establishment_id=eid and ar.deleted_at is null and r.deleted_at is null and rp.deleted_at is null and rp.permission_code=permission and r.scope='establishment') into whole;
   if whole then continue; end if;
   execute format('select to_jsonb(t) from public.%I t where id=$1 and establishment_id=$2',t) into row_data using (op->>'row_id')::uuid,eid;
   if not private.sync_covers(own.id,eid,t,row_data,permission) then
     -- L'identité d'un nouveau patient peut précéder sa première consultation
     -- dans le lot suivant. Cette exception ne permet ni de réutiliser une
     -- ligne existante, ni de modifier un dossier hors périmètre.
     if not (t='patients' and op->>'action'='insert' and exists(
         select 1 from public.account_units where account_id=own.id and establishment_id=eid and deleted_at is null)
       and not exists(select 1 from public.visits where patient_id=(op->>'row_id')::uuid and establishment_id=eid)
       and not exists(select 1 from public.admissions where patient_id=(op->>'row_id')::uuid and establishment_id=eid))
       then raise exception 'Scope denied' using errcode='42501'; end if;
   end if;
 end loop;
 select coalesce(max(seq),0) into max_seq from private.sync_feed where establishment_id=eid;
 if after_seq>max_seq then raise exception 'Cursor ahead of server' using errcode='22023'; end if;
 select coalesce(jsonb_agg(to_jsonb(f) order by seq),'[]'::jsonb) into batch from
   (select * from private.sync_feed where establishment_id=eid and seq>after_seq order by seq limit p_limit) f;
 next_seq := after_seq;
 for value in select * from jsonb_array_elements(batch) loop
   next_seq := (value->>'seq')::bigint;
   if value->'operation'<>'null'::jsonb then ops := ops || jsonb_build_array(value->'operation');
   else
     -- Les anciennes lignes créées par le serveur n'ont pas toujours une
     -- origine d'appareil. SQLite impose cette métadonnée technique.
     -- Seule la copie est adaptée ; les opérations signées restent intactes.
     if value->'snapshot'->'row' ? 'device_id' and value->'snapshot'->'row'->>'device_id' is null then
       value := jsonb_set(value,'{snapshot,row,device_id}',to_jsonb(p_device_id));
     end if;
     snapshots := snapshots || jsonb_build_array(value->'snapshot');
   end if;
 end loop;
 select coalesce(jsonb_agg((to_jsonb(dev)-'token_hash'-'last_sync_at')||jsonb_build_object('device_id',coalesce(dev.device_id,dev.id))),'[]'::jsonb) into rows from public.devices dev where establishment_id=eid;
 return jsonb_build_object('protocol_version',1,'establishment_id',eid,'device_id',p_device_id,
   'acknowledged_ids',acks,'operations',ops,'snapshots',snapshots,'devices',rows,'cursor',next_seq::text,
   'has_more',next_seq<max_seq,'server_time',clock_timestamp());
end $$;

-- Sauvegarde du 17 décembre 2026, avant la migration des examens libres
-- (`supabase/migrations/20261217055553_sync_free_exam_request.sql`).
--
-- Texte exact des trois fonctions du projet de production, lu avec
-- pg_get_functiondef. Empreintes MD5 de chaque définition (sans le « ; ») :
--   private.sync_apply    ec21f49b9e5fec463e6c2ba6df5cb78e
--   private.sync_covers   8bf88884470051556c3aafb1f81d5f6f
--   private.sync_exchange ebf9cb28b8a4da9d2611c5db6804bb3b
-- Droits d'exécution : sync_apply et sync_covers → postgres ;
-- sync_exchange → postgres et service_role. « create or replace » les conserve.
--
-- Retour arrière : exécuter ce fichier, puis
--   drop function if exists private.sync_free_exam(jsonb);
begin;

CREATE OR REPLACE FUNCTION private.sync_apply(p_tenant uuid, p_op jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 t text := p_op->>'table'; rid uuid := (p_op->>'row_id')::uuid;
 did uuid := (p_op->>'device_id')::uuid; aid uuid := (p_op->>'account_id')::uuid;
 clock text := p_op->>'hlc'; action text := p_op->>'action'; changes jsonb := (p_op->>'changes_json')::jsonb;
 actor public.accounts%rowtype; origin public.devices%rowtype; policy private.sync_table_policy%rowtype;
 old jsonb; merged jsonb; accepted jsonb := '{}'::jsonb; value record; prior text;
 permission text; self_enrollment boolean; self_activation boolean;
 names text; projection text; assignments text; column_count int; number bigint; target text; target_exists boolean;
begin
 select * into policy from private.sync_table_policy where table_name=t;
 if policy.table_name is null or p_op->>'establishment_id' is distinct from p_tenant::text
   or (p_op->>'schema_version')::int not between 1 and 3 or action not in ('insert','update','delete')
   or jsonb_typeof(changes)<>'object' or changes='{}'::jsonb or p_op->'changes' is distinct from changes
   or clock !~ ('^[0-9]{15}-[0-9a-f]{4}-'||did::text||'$')
   or left(clock,15)::bigint > extract(epoch from clock_timestamp())*1000+86400000
 then raise exception 'Invalid operation' using errcode='22023'; end if;
 if exists(select 1 from public.ops where id=(p_op->>'id')::uuid) then
   if not exists(select 1 from private.sync_feed where operation_id=(p_op->>'id')::uuid and operation=p_op and establishment_id=p_tenant)
     then raise exception 'Operation identity reused' using errcode='23505'; end if;
   return;
 end if;
 select * into actor from public.accounts where id=aid and establishment_id=p_tenant and deleted_at is null;
 select * into origin from public.devices where id=did and establishment_id=p_tenant and revoked_at is null and deleted_at is null;
 if actor.id is null or origin.id is null or origin.account_id<>aid then raise exception 'Inactive origin' using errcode='42501'; end if;
 execute format('select to_jsonb(t) from public.%I t where id=$1',t) into old using rid;
 if old is not null and old->>'establishment_id'<>p_tenant::text then raise exception 'Cross tenant row' using errcode='42501'; end if;
 if old is null and action<>'insert' then raise exception 'Missing creation' using errcode='23503'; end if;
 select count(*) into column_count from jsonb_object_keys(changes) k
  where not exists(select 1 from information_schema.columns c where c.table_schema='public' and c.table_name=t and c.column_name=k)
    or k in ('id','updated_at','updated_by')
    or (t<>'record_access_logs' and k in ('establishment_id','device_id'))
    or (action<>'insert' and k in ('created_at','created_by'));
 if column_count<>0 or (changes ? 'created_by' and changes->>'created_by' is distinct from aid::text)
   or (changes ? 'establishment_id' and changes->>'establishment_id' is distinct from p_tenant::text)
   or (action='delete' and (private.sync_object_length(changes)<>1 or changes->>'deleted_at' is null))
   or (action='insert' and changes ? 'deleted_at')
   or (t='record_access_logs' and (changes->>'device_id' is distinct from did::text or changes->>'account_id' is distinct from aid::text))
 then raise exception 'Forbidden fields' using errcode='42501'; end if;
 if t in ('bed_assignments','vital_readings','vital_values','care_plans','clinical_notes','exam_request_events','exam_result_values','record_access_logs') then
   if action<>'insert' or old is not null then raise exception 'Append only row' using errcode='42501'; end if;
 end if;
 if t='devices' and (changes ? 'token_hash' or changes ? 'last_sync_at' or
    (action<>'insert' and changes ?| array['public_key','account_id','enrolled_by','enrolled_at'])) then
   raise exception 'Protected device identity' using errcode='42501'; end if;
 if t='accounts' and (changes ? 'auth_provider_id' or
      (changes ? 'is_owner' and coalesce(changes->>'is_owner','false') not in ('false','0')) or
      (not actor.is_owner and (changes ? 'is_owner' or rid=aid))) then
   -- L'activation personnelle constitue la seule exception, vérifiée ci-dessous.
   if not (rid=aid and actor.status='pending' and action='update' and changes->>'status'='active'
     and changes->>'password_hash' is not null and not changes ?| array['is_owner','auth_provider_id']) then
     raise exception 'Protected account identity' using errcode='42501'; end if;
 end if;
 if t='accounts' and old->>'is_owner'='true' and
   (action='delete' or changes->>'status'='disabled' or changes ? 'is_owner') then
   raise exception 'Owner is protected' using errcode='42501'; end if;
 if t='establishments' and (action<>'update' or changes ?| array['owner_account_id','status','code','template_id']) then
   raise exception 'Protected establishment' using errcode='42501'; end if;
 if t='patients' and changes ?| array['file_number','file_number_assigned_at'] then
   raise exception 'Server assigned number' using errcode='42501'; end if;
 self_enrollment := t='devices' and rid=did and action='insert'
   and changes->>'public_key'=origin.public_key and changes->>'account_id'=aid::text;
 self_activation := t='accounts' and rid=aid and actor.status='pending' and action='update'
   and changes->>'status'='active' and changes->>'password_hash' is not null
   and not exists(select 1 from jsonb_object_keys(changes) k where k not in
     ('password_hash','status','activated_at','activation_code_hash','activation_expires_at','activation_attempts'))
   and changes->>'activation_code_hash' is null and changes->>'activation_expires_at' is null;
 if actor.status<>'active' and not self_activation and not (self_enrollment and actor.status='pending') then raise exception 'Inactive author' using errcode='42501'; end if;
 permission := policy.permission_code;
 if t='exam_request_events' and changes->>'event'='requested' then permission := 'lab.request'; end if;
 if t='exam_requests' and action='update' and private.sync_object_length(changes)=1 and changes->>'current_status' in ('received','result_entered') then permission := 'lab.result.write'; end if;
 if not actor.is_owner and not self_enrollment and not self_activation and not exists(
   select 1 from public.account_roles ar join public.roles r on r.id=ar.role_id and r.establishment_id=ar.establishment_id
     join public.role_permissions rp on rp.role_id=r.id and rp.establishment_id=r.establishment_id
   where ar.account_id=aid and ar.establishment_id=p_tenant and ar.deleted_at is null and r.deleted_at is null
     and rp.deleted_at is null and rp.permission_code=permission) then
   raise exception 'Permission denied' using errcode='42501'; end if;
 -- Un changement de parent ne peut pas attirer une ligne hors périmètre
 -- dans le service de l'auteur pour contourner la vérification finale.
 if old is not null and not actor.is_owner and not self_activation and not self_enrollment
   and changes ?| array['unit_id','performing_unit_id','requesting_unit_id','patient_id','visit_id','admission_id','reading_id','result_id','request_id','room_id','field_id','target_id']
   and not exists(select 1 from public.account_roles ar join public.roles r on r.id=ar.role_id and r.establishment_id=ar.establishment_id
     join public.role_permissions rp on rp.role_id=r.id and rp.establishment_id=r.establishment_id
     where ar.account_id=aid and ar.establishment_id=p_tenant and ar.deleted_at is null and r.deleted_at is null and rp.deleted_at is null and rp.permission_code=permission and r.scope='establishment')
   and not private.sync_covers(aid,p_tenant,t,old,permission) then raise exception 'Original scope denied' using errcode='42501'; end if;
 -- Une création déjà présente dans la copie initiale est une réémission
 -- d'amorçage, autorisée seulement si elle n'a jamais eu d'opération insert.
 if action='insert' and old is not null and not self_enrollment and not actor.is_owner then raise exception 'Existing creation' using errcode='23505'; end if;
 if action='insert' and old is not null and not self_enrollment and exists(
   select 1 from public.ops where establishment_id=p_tenant and table_name=t and row_id=rid and ops.action='insert') then
   raise exception 'Creation reused' using errcode='23505'; end if;
 changes := private.sync_sql_values(t,changes);
 merged := coalesce(old,policy.defaults)||changes;
 if t='devices' and old is null then merged := jsonb_build_object('token_hash','signature-only')||merged; end if;
 if t='custom_field_values' then
   select f.target into target from public.custom_fields f where f.id=(merged->>'field_id')::uuid and f.establishment_id=p_tenant and f.deleted_at is null;
   target := case target when 'patient' then 'patients' when 'visit' then 'visits' when 'admission' then 'admissions' end;
   if target is null then raise exception 'Invalid custom target'; end if;
   execute format('select exists(select 1 from public.%I where id=$1 and establishment_id=$2)',target)
     into target_exists using (merged->>'target_id')::uuid,p_tenant;
   if not target_exists then raise exception 'Foreign custom target' using errcode='42501'; end if;
 end if;
 for value in select * from jsonb_each(case when old is null then policy.defaults||changes else changes end) loop
   select hlc into prior from private.sync_field_versions where establishment_id=p_tenant and table_name=t and row_id=rid and field=value.key;
   if prior is null or prior collate "C" < clock collate "C" then
     accepted := accepted || jsonb_build_object(value.key,value.value);
     insert into private.sync_field_versions values(p_tenant,t,rid,value.key,clock)
       on conflict(establishment_id,table_name,row_id,field) do update set hlc=excluded.hlc;
   end if;
 end loop;
 if old is null then
   accepted := accepted || jsonb_build_object('id',rid,'establishment_id',p_tenant,
     'updated_at',clock,'updated_by',aid,'device_id',did);
   if t='record_access_logs' then accepted := accepted || jsonb_build_object('created_at',now(),'created_by',aid); end if;
   if t='devices' then accepted := jsonb_build_object('token_hash','signature-only')||accepted; end if;
   select string_agg(format('%I',k),','),string_agg(format('(jsonb_populate_record(null::public.%I,$1)).%I',t,k),',') into names,projection from jsonb_object_keys(accepted) k;
   execute format('insert into public.%I (%s) select %s',t,names,projection) using accepted;
 elsif accepted<>'{}'::jsonb then
   if old->>'updated_at' !~ '^[0-9]{15}-[0-9a-f]{4}-' or old->>'updated_at' collate "C" < clock collate "C" then
     accepted := accepted || jsonb_build_object('updated_at',clock,'updated_by',aid,'device_id',did);
   end if;
   select string_agg(format('%I=(jsonb_populate_record(null::public.%I,$1)).%I',k,t,k),',') into assignments from jsonb_object_keys(accepted) k;
   execute format('update public.%I set %s where id=$2 and establishment_id=$3',t,assignments) using accepted,rid,p_tenant;
 end if;
 insert into public.ops(id,establishment_id,hlc,device_id,account_id,table_name,row_id,action,changes_json,schema_version,signature)
   values((p_op->>'id')::uuid,p_tenant,clock,did,aid,t,rid,action,(p_op->>'changes_json')::jsonb,(p_op->>'schema_version')::int,p_op->>'signature');
 insert into private.sync_feed(establishment_id,operation_id,operation) values(p_tenant,(p_op->>'id')::uuid,p_op);
 -- Numéro définitif attribué une fois, avec un compteur verrouillé par tenant.
 if t='patients' and not exists(select 1 from public.patients where id=rid and file_number is not null) then
   insert into private.patient_number_counters values(p_tenant,1)
     on conflict(establishment_id) do nothing;
   loop
     update private.patient_number_counters set next_number=next_number+1 where establishment_id=p_tenant returning next_number-1 into number;
     exit when not exists(select 1 from public.patients where establishment_id=p_tenant and file_number=number::text);
   end loop;
   update public.patients set file_number=number::text,file_number_assigned_at=now() where id=rid;
   insert into private.sync_feed(establishment_id,snapshot)
     select p_tenant,jsonb_build_object('table','patients','row',jsonb_build_object('id',id,'establishment_id',establishment_id,'updated_at',updated_at,'file_number',file_number,'file_number_assigned_at',file_number_assigned_at)) from public.patients where id=rid;
 end if;
end $function$
;

CREATE OR REPLACE FUNCTION private.sync_covers(p_account uuid, p_tenant uuid, p_table text, p_row jsonb, p_permission text, p_depth integer DEFAULT 0)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare requested_unit text; parent text; parent_table text; parent_row jsonb; patient uuid;
begin
 if p_depth>4 then return false; end if;
 if p_table='custom_field_values' then
   select case f.target when 'patient' then 'patients' when 'visit' then 'visits' when 'admission' then 'admissions' end
     into parent_table from public.custom_fields f where f.id=(p_row->>'field_id')::uuid and f.establishment_id=p_tenant;
   if parent_table is null then return false; end if;
   execute format('select to_jsonb(t) from public.%I t where id=$1 and establishment_id=$2',parent_table)
     into parent_row using (p_row->>'target_id')::uuid,p_tenant;
   return parent_row is not null and private.sync_covers(p_account,p_tenant,parent_table,parent_row,p_permission,p_depth+1);
 end if;
 requested_unit := coalesce(p_row->>'unit_id',case when p_permission='lab.result.write' then p_row->>'performing_unit_id' else p_row->>'requesting_unit_id' end);
 if requested_unit is not null then return exists(select 1 from public.account_units where account_id=p_account and establishment_id=p_tenant and deleted_at is null and account_units.unit_id=requested_unit::uuid); end if;
 for parent,parent_table in select * from (values ('reading_id','vital_readings'),('result_id','exam_results'),('request_id','exam_requests'),('admission_id','admissions'),('visit_id','visits'),('room_id','rooms')) p(k,t) loop
  if p_row->>parent is null then continue; end if;
  execute format('select to_jsonb(t) from public.%I t where id=$1 and establishment_id=$2',parent_table)
    into parent_row using (p_row->>parent)::uuid,p_tenant;
  if parent_row is not null and private.sync_covers(p_account,p_tenant,parent_table,parent_row,p_permission,p_depth+1) then return true; end if;
 end loop;
 patient := coalesce(p_row->>'patient_id',case when p_table='patients' then p_row->>'id' end)::uuid;
 return patient is not null and (
   exists(select 1 from public.visits v join public.account_units u on u.unit_id=v.unit_id and u.establishment_id=v.establishment_id where v.patient_id=patient and v.establishment_id=p_tenant and v.deleted_at is null and u.account_id=p_account and u.deleted_at is null)
   or exists(select 1 from public.admissions v join public.account_units u on u.unit_id=v.unit_id and u.establishment_id=v.establishment_id where v.patient_id=patient and v.establishment_id=p_tenant and v.deleted_at is null and u.account_id=p_account and u.deleted_at is null));
end $function$
;

CREATE OR REPLACE FUNCTION private.sync_exchange(p_device_id uuid, p_nonce uuid, p_cursor text, p_operations jsonb, p_limit integer DEFAULT 100)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end $function$
;

commit;

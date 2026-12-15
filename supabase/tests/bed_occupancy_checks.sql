-- Données fictives exclusivement ; aucune modification conservée.
begin;
create temporary table bed_test_state(actor uuid,tenant uuid,account uuid,device uuid,patient uuid);
insert into bed_test_state(actor,device,patient) values(gen_random_uuid(),gen_random_uuid(),gen_random_uuid());
insert into auth.users(id,email,email_confirmed_at,is_anonymous) select actor,'bed-owner@example.invalid',now(),false from bed_test_state;
select set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true) from bed_test_state;
select public.create_establishment('{"name":"Établissement fictif de synchronisation","type":"Autre","country":"Test","city":"Test","timezone":"UTC","services":["Service fictif"],"rooms":[],"roles":[],"levels":[{"name":"Niveau fictif","tone":"standard","delay":"0"}],"admin":{"email":"bed-owner@example.invalid","last_name":"Test","first_name":"Fictif","function":"Test"}}'::jsonb);
update bed_test_state set tenant=(public.get_owner_bootstrap()->>'establishment_id')::uuid, account=(public.get_owner_bootstrap()->>'account_id')::uuid;
create function pg_temp.bed_op(t text,r uuid,act text,c jsonb,n int) returns jsonb language sql as $$
 select jsonb_build_object('id',gen_random_uuid(),'establishment_id',tenant,'device_id',device,'account_id',account,
   'table',t,'row_id',r,'action',act,'hlc',lpad((extract(epoch from now())*1000)::bigint::text,15,'0')||'-'||lpad(to_hex(n),4,'0')||'-'||device,
   'changes',c,'changes_json',c::text,'schema_version',3,'signature','signature-fictive-sql') from bed_test_state
$$;
create temporary table bed_fixture(admission uuid, patient uuid, bed uuid, position int);
insert into bed_fixture select gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),i from generate_series(1,4) i;
do $$
declare s record; unit_id uuid; room uuid:=gen_random_uuid(); f record;
begin
  select * into s from bed_test_state;
  perform public.sync_identity(s.device,s.account,encode(decode(repeat('05',32),'hex'),'base64'),s.actor,null);
  select id into unit_id from public.units where establishment_id=s.tenant limit 1;
  insert into public.rooms(id,establishment_id,unit_id,name,prefix,updated_at)
    values(room,s.tenant,unit_id,'Chambre fictive','F','test');
  for f in select * from bed_fixture loop
    insert into public.beds(id,establishment_id,room_id,label,status,updated_at)
      values(f.bed,s.tenant,room,f.position::text,'available','test');
    insert into public.patients(id,establishment_id,provisional_number,last_name,status,updated_at)
      values(f.patient,s.tenant,'P-LIT-FICTIF-'||f.position,'Dossier fictif','active','test');
    insert into public.admissions(id,establishment_id,patient_id,unit_id,admitted_at,updated_at)
      values(f.admission,s.tenant,f.patient,unit_id,now(),'test');
  end loop;
end $$;
create function pg_temp.assign_bed(p_admission int,p_bed int,p_time int) returns void language sql as $$
  insert into public.bed_assignments(id,establishment_id,admission_id,bed_id,started_at,assigned_by,updated_at)
  select gen_random_uuid(),s.tenant,a.admission,b.bed,
    timestamptz '2026-01-01 00:00:00+00'+p_time*interval '1 second',s.account,'test'
  from bed_test_state s,bed_fixture a,bed_fixture b
  where a.position=p_admission and b.position=p_bed;
$$;
-- Les déclencheurs maintiennent la projection ; l'unicité est vérifiée en fin
-- de transaction pour autoriser les transferts et les sorties dans le même lot.
do $$
declare a uuid; b uuid; c uuid; bed_a uuid; bed_b uuid; bed_c uuid;
  s record; op jsonb; accepted jsonb; before_ops bigint; before_feed bigint; constraint_name text;
begin
  select * into s from bed_test_state;
  select admission,bed into a,bed_a from bed_fixture where position=1;
  select admission,bed into b,bed_b from bed_fixture where position=2;
  select admission,bed into c,bed_c from bed_fixture where position=3;
  assert not has_table_privilege('authenticated','private.current_bed_occupancies','select');
  assert not has_function_privilege('anon','private.refresh_bed_occupancy(uuid,uuid)','execute');
  assert not has_function_privilege('authenticated','private.track_bed_occupancy()','execute');
  perform pg_temp.assign_bed(1,1,10);
  perform pg_temp.assign_bed(2,2,10);
  set constraints all immediate;
  set constraints all deferred;
  begin
    perform pg_temp.assign_bed(3,1,20);
    set constraints all immediate;
    raise exception 'Deux séjours occupent le même lit';
  exception when unique_violation then
    get stacked diagnostics constraint_name=CONSTRAINT_NAME;
    assert constraint_name='one_active_admission_per_bed';
  end;
  assert not exists(select 1 from public.bed_assignments where admission_id=c);
  -- Une ancienne affectation arrivée tard ne reprend pas le lit courant.
  perform pg_temp.assign_bed(1,3,5);
  assert (select bed_id from private.current_bed_occupancies where admission_id=a)=bed_a;
  -- Transfert : libération de l'ancien lit, historique conservé.
  perform pg_temp.assign_bed(1,3,30);
  perform pg_temp.assign_bed(3,1,40);
  set constraints all immediate;
  set constraints all deferred;
  assert (select count(*) from public.bed_assignments where admission_id=a)=3;
  begin
    perform pg_temp.assign_bed(1,2,50);
    set constraints all immediate;
    raise exception 'Transfert vers un lit occupé accepté';
  exception when unique_violation then null;
  end;
  assert (select bed_id from private.current_bed_occupancies where admission_id=a)=bed_c;
  -- Sortie, réoccupation, puis réouverture refusée.
  update public.admissions set discharged_at=now() where id=b;
  perform pg_temp.assign_bed(1,2,60);
  set constraints all immediate;
  set constraints all deferred;
  begin
    update public.admissions set discharged_at=null where id=b;
    set constraints all immediate;
    raise exception 'Réouverture en conflit acceptée';
  exception when unique_violation then null;
  end;
  -- Suppression logique : libération et restauration contrôlée.
  update public.admissions set deleted_at=now() where id=a;
  update public.admissions set discharged_at=null where id=b;
  set constraints all immediate;
  set constraints all deferred;
  begin
    update public.admissions set deleted_at=null where id=a;
    set constraints all immediate;
    raise exception 'Restauration en conflit acceptée';
  exception when unique_violation then null;
  end;
  update public.admissions set discharged_at=now() where id=b;
  update public.admissions set deleted_at=null where id=a;
  -- Échange de lits dans une transaction, sans conflit à l'état final.
  perform pg_temp.assign_bed(1,1,70);
  perform pg_temp.assign_bed(3,2,70);
  set constraints all immediate;
  set constraints all deferred;
  assert (select bed_id from private.current_bed_occupancies where admission_id=a)=bed_a;
  assert (select bed_id from private.current_bed_occupancies where admission_id=c)=bed_b;
  -- Une affectation close n'entre pas dans la projection.
  insert into public.bed_assignments(id,establishment_id,admission_id,bed_id,started_at,ended_at,assigned_by,updated_at)
    values(gen_random_uuid(),s.tenant,b,bed_a,now(),now(),s.account,'test');
  set constraints all immediate;
  set constraints all deferred;
  assert not exists(select 1 from private.current_bed_occupancies where admission_id=b);
  -- L'historique reste en ajout seul.
  begin
    update public.bed_assignments set ended_at=now() where admission_id=a;
    raise exception 'Historique modifiable';
  exception when check_violation then null;
  end;
  -- Un conflit de sync annule aussi les écritures précédentes du lot et
  -- n'enregistre ni journal, ni flux, ni version de champ partielle.
  select count(*) into before_ops from public.ops;
  select count(*) into before_feed from private.sync_feed;
  accepted:=pg_temp.bed_op('patients',(select patient from bed_fixture where position=1),
    'update','{"first_name":"Ne doit pas rester"}',100);
  op:=pg_temp.bed_op('bed_assignments',gen_random_uuid(),'insert',jsonb_build_object(
    'admission_id',c,'bed_id',bed_a,'started_at',extract(epoch from now())::bigint,
    'assigned_by',s.account,'created_by',s.account),101);
  begin
    perform public.sync_exchange(s.device,gen_random_uuid(),null,jsonb_build_array(accepted,op),100);
    set constraints all immediate;
    raise exception 'Lot conflictuel accepté';
  exception when unique_violation then null;
  end;
  assert (select count(*) from public.ops)=before_ops;
  assert (select count(*) from private.sync_feed)=before_feed;
  assert not exists(select 1 from public.patients where id=(accepted->>'row_id')::uuid and first_name is not null);
  assert not exists(select 1 from public.bed_assignments where id=(op->>'row_id')::uuid);
  assert not exists(select 1 from private.sync_field_versions where row_id=(op->>'row_id')::uuid);
end $$;
set constraints all immediate;
rollback;

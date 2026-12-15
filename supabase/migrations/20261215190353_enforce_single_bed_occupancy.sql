-- Projection privée : l'historique des affectations reste en ajout seul.
-- Le verrou empêche une écriture de passer entre la reprise et les triggers.
lock table public.admissions, public.bed_assignments in share row exclusive mode;

create table private.current_bed_occupancies (
  establishment_id uuid not null,
  admission_id uuid primary key,
  bed_id uuid not null,
  constraint one_active_admission_per_bed unique (establishment_id, bed_id)
    deferrable initially deferred,
  foreign key (establishment_id, admission_id)
    references public.admissions(establishment_id, id) deferrable initially deferred,
  foreign key (establishment_id, bed_id)
    references public.beds(establishment_id, id) deferrable initially deferred
);
alter table private.current_bed_occupancies enable row level security;
revoke all on private.current_bed_occupancies from public, anon, authenticated;

create index bed_assignments_current_admission_idx
  on public.bed_assignments (establishment_id, admission_id, started_at desc, id desc)
  where deleted_at is null and ended_at is null;

-- Même lecture que ClinicalReader : dernière affectation ouverte d'un séjour
-- non sorti et non supprimé. L'UUID départage les dates identiques.
insert into private.current_bed_occupancies(establishment_id, admission_id, bed_id)
  select distinct on (b.establishment_id, b.admission_id)
    b.establishment_id, b.admission_id, b.bed_id
  from public.bed_assignments b
  join public.admissions a on a.establishment_id=b.establishment_id and a.id=b.admission_id
  where b.deleted_at is null and b.ended_at is null
    and a.deleted_at is null and a.discharged_at is null
  order by b.establishment_id, b.admission_id, b.started_at desc, b.id desc;
-- Échec explicite si des doublons existent déjà : aucune décision clinique
-- ni correction silencieuse de l'historique lors du déploiement.
set constraints private.one_active_admission_per_bed immediate;
set constraints private.one_active_admission_per_bed deferred;

create function private.refresh_bed_occupancy(p_establishment uuid, p_admission uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
  -- Sérialise les changements d'un même séjour, même hors RPC de sync.
  perform 1 from public.admissions
    where establishment_id=p_establishment and id=p_admission for update;
  delete from private.current_bed_occupancies
    where establishment_id=p_establishment and admission_id=p_admission;
  insert into private.current_bed_occupancies(establishment_id, admission_id, bed_id)
    select a.establishment_id, a.id, b.bed_id
    from public.admissions a
    join lateral (
      select bed_id from public.bed_assignments
      where establishment_id=a.establishment_id and admission_id=a.id
        and deleted_at is null and ended_at is null
      order by started_at desc, id desc limit 1
    ) b on true
    where a.establishment_id=p_establishment and a.id=p_admission
      and a.deleted_at is null and a.discharged_at is null;
end $$;

create function private.track_bed_occupancy()
returns trigger language plpgsql security definer set search_path='' as $$
begin
  if tg_table_name='admissions' then
    if tg_op='UPDATE' then
      if (old.establishment_id, old.id) is distinct from (new.establishment_id, new.id) then
        delete from private.current_bed_occupancies
          where establishment_id=old.establishment_id and admission_id=old.id;
      end if;
    end if;
    perform private.refresh_bed_occupancy(new.establishment_id, new.id);
  else
    perform private.refresh_bed_occupancy(new.establishment_id, new.admission_id);
  end if;
  return new;
end $$;

create trigger track_admission_bed_occupancy after insert or update on public.admissions
  for each row execute function private.track_bed_occupancy();
create trigger track_assignment_bed_occupancy after insert on public.bed_assignments
  for each row execute function private.track_bed_occupancy();
revoke all on function private.refresh_bed_occupancy(uuid,uuid),
  private.track_bed_occupancy() from public, anon, authenticated;

-- Lecture seule, sans identité de patient : à exécuter avant la migration.
-- Chaque ligne doit être résolue par un transfert ou une sortie légitime.
with current_beds as (
  select distinct on (b.establishment_id,b.admission_id)
    b.establishment_id,b.admission_id,b.bed_id
  from public.bed_assignments b
  join public.admissions a on a.id=b.admission_id and a.establishment_id=b.establishment_id
  where b.deleted_at is null and b.ended_at is null
    and a.deleted_at is null and a.discharged_at is null
  order by b.establishment_id,b.admission_id,b.started_at desc,b.id desc
)
select c.establishment_id,c.bed_id,r.name as room_name,b.label as bed_label,
  count(*) as active_admissions
from current_beds c
join public.beds b on b.id=c.bed_id and b.establishment_id=c.establishment_id
join public.rooms r on r.id=b.room_id and r.establishment_id=b.establishment_id
group by c.establishment_id,c.bed_id,r.name,b.label
having count(*)>1
order by c.establishment_id,c.bed_id;

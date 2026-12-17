-- Examens libres et résultats sans laboratoire désigné. Validée et appliquée
-- en production le 17 décembre 2026. Sauvegarde préalable :
-- `supabase/sauvegardes/20261217_fonctions_sync_avant_examens_libres.sql`.
--
-- 1. Demande. Un médecin demande un examen en écrivant son nom. L'application crée alors
-- un type d'examen libre (`exam_types`, résultat en texte). Le serveur exigeait
-- `settings.manage` : il refusait l'examen, et tout le lot envoyé avec lui.
--
-- Après : le droit `lab.request` suffit pour créer un type libre, et seulement
-- cela. Le catalogue (codes, paramètres, normes, service) reste protégé.
-- 2. Résultat. Une demande sans laboratoire désigné (`performing_unit_id` vide)
-- est visible de tout le laboratoire, mais le serveur refusait le résultat.
-- Après : `lab.result.write` suffit pour répondre à une telle demande. Une
-- demande adressée à un service précis garde le contrôle actuel.
create or replace function private.sync_free_exam(p_op jsonb) returns boolean
language sql immutable set search_path = '' as $$
 select p_op->>'table' = 'exam_types' and p_op->>'action' = 'insert'
   and coalesce(p_op->'changes'->>'result_kind' = 'text', false)
   and coalesce(btrim(p_op->'changes'->>'name') <> '', false)
   and not exists(select 1 from jsonb_object_keys(p_op->'changes') k
     where k not in ('name','result_kind','created_at','created_by'));
$$;
revoke all on function private.sync_free_exam(jsonb) from public, anon, authenticated;

-- Les deux fonctions sont longues : seule la ligne concernée change. La
-- migration échoue si le texte attendu n'y est pas exactement une fois.
do $migration$
declare source text; anchor text; patched text;
begin
 source := pg_get_functiondef('private.sync_apply(uuid,jsonb)'::regprocedure);
 anchor := ' permission := policy.permission_code;';
 assert (length(source)-length(replace(source,anchor,'')))/length(anchor)=1, 'sync_apply inattendue';
 patched := replace(source,anchor,anchor||E'\n if private.sync_free_exam(p_op) then permission := ''lab.request''; end if;');
 execute patched;

 source := pg_get_functiondef((select p.oid from pg_proc p join pg_namespace n on n.oid=p.pronamespace
   where n.nspname='private' and p.proname='sync_exchange'));
 anchor := '   if not (op->>''id'')::uuid=any(fresh_ids) then continue; end if;';
 assert (length(source)-length(replace(source,anchor,'')))/length(anchor)=1, 'sync_exchange inattendue';
 -- Un type d'examen sert à tout l'établissement : pas de service à vérifier.
 patched := replace(source,anchor,anchor||E'\n   if private.sync_free_exam(op) then continue; end if;');
 execute patched;

 source := pg_get_functiondef((select p.oid from pg_proc p join pg_namespace n on n.oid=p.pronamespace
   where n.nspname='private' and p.proname='sync_covers'));
 anchor := ' if p_depth>4 then return false; end if;';
 assert (length(source)-length(replace(source,anchor,'')))/length(anchor)=1, 'sync_covers inattendue';
 patched := replace(source,anchor,anchor||E'\n if p_table=''exam_requests'' and p_permission=''lab.result.write'' and p_row->>''performing_unit_id'' is null then return true; end if;');
 execute patched;
end $migration$;

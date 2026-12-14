-- Le premier lot Android peut contenir l'enrôlement personnel avant
-- l'activation signée. Le compte en attente reste interdit pour toute
-- écriture métier ; seul cet enrôlement déjà lié à sa clé est permis.
do $$
declare definition text; previous text; replacement text;
begin
  definition := pg_get_functiondef('private.sync_apply(uuid,jsonb)'::regprocedure);
  previous := 'if actor.status<>''active'' and not self_activation then raise exception ''Inactive author'' using errcode=''42501''; end if;';
  replacement := 'if actor.status<>''active'' and not self_activation and not (self_enrollment and actor.status=''pending'') then raise exception ''Inactive author'' using errcode=''42501''; end if;';
  if position(previous in definition)=0 then
    raise exception 'Garde de statut sync_apply introuvable : migration interrompue';
  end if;
  -- CREATE OR REPLACE conserve les droits d'exécution existants.
  execute replace(definition,previous,replacement);
end $$;

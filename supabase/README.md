# Schéma serveur Lopitalo

La migration `migrations/20261212225656_initial_data_model.sql` crée les 42 tables serveur de `docs/modele-de-donnees.md`. Les six tables de la section 3.10 restent exclusivement sur les appareils. Aucune donnée initiale ni donnée de patient n'est ajoutée.

## Conventions de stockage

- Les UUID sont fournis par l'appareil, sans valeur générée côté serveur.
- `updated_at` et `ops.hlc` sont du texte : le format canonique et la comparaison des HLC restent à définir avec le moteur de synchronisation. Aucun trigger ne les remplace par l'heure du serveur.
- Les dates civiles sont des `date`, les instants des `timestamptz`, les valeurs structurées des `jsonb` et les mesures des `numeric`.
- `establishments.establishment_id` est égal à son propre `id`. Les deux tables de plateforme n'ont pas d'établissement.
- Les liens d'audit (`created_by`, `updated_by`, `device_id`) sont facultatifs pour permettre l'amorçage. Les liens entre établissements sont composés et différables jusqu'à la fin de la transaction, notamment pour les cycles établissement/propriétaire et visite/séjour.
- Les colonnes dont le caractère obligatoire n'est pas précisé restent facultatives, sauf les identités et liens indispensables. Les vocabulaires cliniques non spécifiés restent libres.
- Les suppressions physiques sont bloquées, ainsi que les modifications des tables marquées en ajout seul. Les corrections de ces dernières devront passer par de nouvelles lignes.

## Inscription d’un établissement

L’opération d’amorçage et sa correction sont décrites dans [l’inscription d’établissement](../docs/inscription-etablissement.md). Le point `create_establishment` est réservé à un utilisateur Auth avec e-mail confirmé. Il ne donne aucun accès direct aux tables. Les UUID des seules lignes d’amorçage sont attribués par le serveur ; les futures opérations de synchronisation gardent leurs UUID fournis par l’appareil.

Le test `tests/registration_checks.sql` vérifie cette création dans une transaction annulée.

## Accès direct fermé aux clients

RLS est activé sur les 42 tables. Les droits de `anon`, `authenticated` et `PUBLIC` sont retirés. Une politique restrictive sur chaque table d'établissement vérifie le claim signé de premier niveau `establishment_id` du jeton ; aucune politique permissive n'est installée. Les appels clients sont donc refusés, même avec ce claim.

La synchronisation passe par une fonction Edge qui vérifie les signatures Ed25519 des appareils, puis des RPC réservés au rôle serveur. Les accès directs restent fermés ; aucun droit général n'est ajouté pour les utilisateurs authentifiés. Le catalogue de plateforme reste géré côté serveur.

## Synchronisation du journal

La migration `20261213190610_backend_sync.sql` ajoute le flux paginé privé, la fusion champ par champ, les acquittements idempotents, les contrôles de droits et de services, l'enrôlement serveur des appareils et l'attribution atomique du numéro de dossier. La fonction Edge `functions/sync` vérifie chaque signature, sans exposer la clé de service au client. Les tables métier gardent leurs accès directs fermés. La procédure de déploiement et les limites sont dans [synchronisation-backend.md](../docs/synchronisation-backend.md).

`bed_assignments` reste en ajout seul : cette implémentation n'introduit aucune mise à jour de `ended_at`. Les champs personnalisés vérifient leur cible polymorphe et son établissement.

La protection d'un seul séjour actif par lit est préparée dans
`20261215190353_enforce_single_bed_occupancy.sql` et testée par
`tests/bed_occupancy_checks.sql`. **Non déployée** : deux lits sont déjà en
conflit côté serveur et nécessitent une correction des affectations.
Le contrôle `tests/bed_occupancy_preflight.sql` et les étapes de mise en service
sont décrits dans [synchronisation-backend.md](../docs/synchronisation-backend.md#un-seul-séjour-actif-par-lit).

## Vérifications

Les tests de `tests/schema_checks.sql` passent sur Supabase : 42 tables avec RLS, 40 gardes restrictives par établissement, refus des relations entre établissements, des doublons de numéro provisoire, des modifications en ajout seul et des suppressions physiques. Les données fictives sont annulées par `ROLLBACK`. Le contrôle du catalogue confirme 613 colonnes et 237 clés étrangères.

Après optimisation des politiques, l'audit de performance ne relève que des informations sur les index encore inutilisés dans cette base neuve. L'audit de sécurité signale les deux catalogues de plateforme sans politique (accès volontairement fermé), ainsi qu'une fonction préexistante `public.rls_auto_enable()` de type `SECURITY DEFINER`, exécutable par `anon` et `authenticated`. Cette fonction n'est pas créée ni modifiée par nos migrations ; ses droits sont à examiner séparément. Voir la [recommandation Supabase](https://supabase.com/docs/guides/database/database-linter?lint=0028_anon_security_definer_function_executable).

`dart format .` ne change aucun fichier. Les 92 tests Flutter passent. `flutter analyze` signale 18 informations dans les fichiers existants `lib/core/errors/failure.dart` et `lib/core/usecases/usecase.dart`, sans erreur ni avertissement. Aucun fichier Dart n'est modifié.

## Première connexion d’un propriétaire

`get_owner_bootstrap()` authentifie le propriétaire actif avec e-mail confirmé et vérifie que son établissement est actif. Le serveur déduit l’établissement de `auth.uid()` ; aucun identifiant d’établissement ni nom de table ne vient du client. La fonction privée utilise des droits contrôlés pour cette lecture, avec une façade publique `SECURITY INVOKER`. Les accès directs aux tables restent fermés.

La migration `20261213101108_owner_complete_business_bootstrap.sql` étend la copie à toutes les données métier de l'établissement, y compris les dossiers cliniques et les comptes du personnel expurgés de leurs secrets. Aucun mot de passe, code d'activation, clé ou jeton d'appareil n'est renvoyé. Le propriétaire actif avec e-mail confirmé reste l'unique identité autorisée à appeler ce point d'amorçage. Le client conserve les UUID, installe la copie localement dans une transaction et calcule son empreinte Argon2id pour son seul compte. Les tests `tests/owner_bootstrap_checks.sql` vérifient la présence des dossiers, l'exclusion des secrets et l'isolation entre établissements, avec des données fictives dans une transaction annulée. Le comportement et les limites sont détaillés dans [l'inscription](../docs/inscription-etablissement.md#première-connexion-du-propriétaire-sur-un-appareil-neuf).

## Première activation du personnel

Les migrations d’invitation ajoutent une publication contrôlée par le propriétaire, une prévisualisation du compte et une consommation atomique du code sur un appareil neuf. Les tables d’invitations restent privées et les tables métier gardent leurs accès fermés. Le protocole, ses limites et les vérifications sont décrits dans [activation-personnel.md](../docs/activation-personnel.md). Les tests `tests/staff_invitation_checks.sql` sont exécutés avec des données fictives dans une transaction annulée.

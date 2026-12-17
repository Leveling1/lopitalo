# Inscription d’un établissement

Les six étapes de l’assistant utilisent un brouillon local durable. Le nom et l’identité sont vides ; les services, rôles et priorités sont proposés par le modèle local, puis modifiables. La RDC et Kinshasa sont les valeurs initiales de localisation ; le fuseau découle de la ville. Les listes de pays et de villes fonctionnent hors ligne (voir [localisation et contrôles](localisation-inscription.md)). Le nom, le pays et la ville, puis au moins un service et une salle sont obligatoires pour avancer. Les éléments ajoutés peuvent être modifiés ou supprimés après confirmation. Les salles appartiennent au service sélectionné ; les lits sont générés depuis un préfixe et un nombre validé. Les droits saisis sont communs aux présentations téléphone, tablette et ordinateur.

Les saisies passent par `EstablishmentBloc` puis les use cases. Le traitement séquentiel évite qu’une sauvegarde lente écrase une saisie plus récente. Le mot de passe reste en mémoire, sans être sérialisé dans le brouillon ni inclus dans les événements journalisés.

## Connexion locale de développement

La configuration réelle est dans `config/local.json`, ignoré par Git. Elle définit `SUPABASE_URL` et `SUPABASE_PUBLISHABLE_KEY`. Aucune clé privilégiée n’est utilisée. Pour démarrer avec cette configuration :

```sh
./tool/run_local.sh
# Exemple pour le navigateur :
./tool/run_local.sh -d chrome
```

Dans VS Code, sélectionner « Lopitalo — configuration locale » dans Exécuter et déboguer. Le fichier `.vscode/launch.json` transmet la configuration locale sans contenir de clé. Après un lancement sans configuration, arrêter puis relancer complètement l’application avec ce profil ou le script ci-dessus : un hot reload ou un hot restart ne change pas les valeurs `--dart-define`. Le brouillon enregistré reste disponible.

Dans un autre environnement, fournir ces deux valeurs avec `--dart-define` ou `--dart-define-from-file`. Sans configuration, le brouillon reste utilisable ; la création distante retourne une erreur et conserve les saisies.

## Création et confirmation

Le parcours principal appelle `SubmitRegistration` puis `RegistrationStoreImpl.submit`, qui sauvegarde le brouillon et soumet le compte au datasource distant. Internet et la configuration Supabase sont nécessaires à cette étape. Si le serveur demande une confirmation d’e-mail, `VerifyRegistration` doit réussir avant de terminer. Une erreur réseau conserve le brouillon et ne crée pas de session.

Après succès distant, `_completeRegistration` appelle `RegisterEstablishment`. Le téléphone télécharge la copie que le serveur vient de créer (`get_owner_bootstrap`) et l’installe **avec les mêmes identifiants** (`OwnerCopyInstaller`). `EstablishmentContentWriter` complète ensuite ce que le serveur ne crée pas : plateaux techniques, portée et droits détaillés des rôles, rôle du propriétaire, catalogues cliniques. Ces compléments sont des opérations signées, envoyées à la première synchronisation. Un établissement déjà réglé n’est jamais écrasé par l’assistant. Si la copie ne peut pas être téléchargée, rien n’est installé et l’étape peut être relancée.

Avant le 17 décembre 2026, le téléphone recréait l’établissement avec ses propres identifiants : le serveur refusait alors toute synchronisation et toute invitation venant de ce téléphone. Un téléphone inscrit avec une ancienne version reste dans cet état ; il faut effacer les données de l’application puis reconnecter le propriétaire par e-mail. Ce qui n’existait que sur ce téléphone est perdu. Le mot de passe est validé localement et son dérivé Argon2id est stocké. Le brouillon sauvegardé ne crée jamais de session.

Les formulaires conservent les portées des rôles, leurs permissions détaillées et la distinction entre unités de soins et plateaux techniques. Le rôle du propriétaire conserve la gestion du personnel.

La décision historique de différer la vérification d’e-mail hors ligne décrit donc le service local, pas l’assistant actuellement raccordé au distant. Cette distinction doit être conservée tant que le parcours n’est pas modifié. La récupération d’un propriétaire existant sur un appareil vierge utilise aussi le serveur et exige un e-mail confirmé.

## Vérifications

- Tests Flutter : formulaire vide sur téléphone, tablette et ordinateur, grand texte, visibilité réelle du mot de passe, mutations, validation, sérialisation, traitement ordonné et confirmation.
- `supabase/tests/registration_checks.sql` : création avec le rôle `authenticated`, relations, idempotence, interdiction anonyme et refus d’une autre identité. Données fictives annulées par `ROLLBACK`.
- Le contrôle de sécurité Supabase ne signale aucune nouvelle alerte. Les alertes préexistantes de `public.rls_auto_enable()` restent hors de ce changement ; les deux catalogues sans politique restent fermés.

La livraison réelle d’e-mails dépend de la configuration Auth/SMTP du projet ; aucun e-mail réel n’est envoyé par les tests.

## Première connexion du propriétaire sur un appareil neuf

Après authentification et vérification du propriétaire actif, `get_owner_bootstrap`
renvoie l'ensemble des données métier de son établissement : organisation,
personnel et affectations, paramétrage clinique, patients, visites, séjours,
diagnostics, antécédents, allergies, soins, transmissions, examens, résultats,
constantes, rappels et historique de consultation des dossiers.
Le serveur déduit l'établissement de l'identité authentifiée ; le client ne
choisit jamais un établissement ni les tables à lire. Les accès directs aux tables
restent fermés. Les comptes sont expurgés des empreintes de mots de passe et des
codes d'activation. Les clés d'appareil et le journal technique de synchronisation
ne font pas partie de cette copie.

L'installation est transactionnelle dans la base locale chiffrée. Tous les UUID
sont conservés ; une ligne d'un autre établissement annule toute l'installation.
Seul le compte connecté reçoit le dérivé local du mot de passe saisi. Les autres
comptes ne reçoivent jamais ce dérivé. Les anciennes copies sans dossiers cliniques
restent compatibles, et le chemin d'activation du personnel reste distinct.
Une copie complète exige internet uniquement au premier accès ; les connexions
suivantes utilisent la base locale. Ce mécanisme ne recharge pas une base déjà
inscrite et ne remplace pas la synchronisation continue, encore distincte.

Un import conserve le texte original et ses incertitudes dans une note de
provenance. Un prénom absent reste vide ; aucune identité n'est découpée depuis
un nom complet. Un diagnostic sans certitude reste à vérifier ; si sa date manque,
la date de saisie est un repère technique, pas une date clinique déduite.
L'occupation des lits vient des affectations des séjours, indépendamment du
vocabulaire historique de leur état côté serveur.

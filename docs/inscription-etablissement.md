# Inscription d’un établissement

Les six étapes de l’assistant utilisent un brouillon local durable. Nom, identité, services, salles, lits, rôles et priorités sont initialement vides. La RDC et Kinshasa sont les valeurs initiales de localisation ; le fuseau découle de la ville. Les listes de pays et de villes fonctionnent hors ligne (voir [localisation et contrôles](localisation-inscription.md)). Le nom, le pays et la ville, puis au moins un service et une salle sont obligatoires pour avancer. Les éléments ajoutés peuvent être modifiés ou supprimés après confirmation. Les salles appartiennent au service sélectionné ; les lits sont générés depuis un préfixe et un nombre validé. Les droits saisis sont communs aux présentations téléphone, tablette et ordinateur.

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

La création initiale du compte et de l’établissement nécessite une connexion. Supabase Auth gère le mot de passe et la confirmation de l’e-mail. L’utilisateur peut ouvrir le lien de confirmation, revenir dans l’assistant et appuyer sur « J’ai confirmé mon e-mail ». Si le modèle d’e-mail Supabase contient `{{ .Token }}`, la saisie du code est également disponible. Un renvoi utilise les limites d’envoi du serveur.

Après confirmation, `public.create_establishment(jsonb)` appelle une fonction privée d’amorçage. Celle-ci vérifie l’identité Auth, l’e-mail réellement confirmé, le contenu et les limites des listes. Une transaction crée l’établissement, son compte propriétaire et uniquement l’organisation saisie. La reprise d’un appel interrompu renvoie le même établissement ; le verrou et l’unicité de l’identité empêchent les doublons. Le propriétaire est un compte système, sans rôle métier prérempli.

Cette fonction privée utilise `SECURITY DEFINER` pour l’amorçage contrôlé, avant qu’un compte applicatif existe. Le point public reste `SECURITY INVOKER`, l’accès anonyme est retiré, et les droits des tables et les politiques restrictives existantes ne sont pas ouverts. Aucune donnée d’autorisation ne vient de `user_metadata`.

Exception au protocole de synchronisation à venir : les UUID et la marque `bootstrap:` des lignes créées par cette opération initiale sont attribués par le serveur. Cette opération n’est pas une écriture du protocole de synchronisation. Le catalogue fixe des sept permissions est alimenté ; aucun service, salle, rôle ou niveau de priorité n’est imposé.

L’inscription ne met pas en œuvre la synchronisation générale des autres features. Les écrans métier qui utilisaient des fixtures restent à raccorder séparément au stockage local et au futur protocole. Les droits enregistrés ne constituent donc pas encore un moteur d’autorisation des données cliniques.

## Vérifications

- Tests Flutter : formulaire vide sur téléphone, tablette et ordinateur, grand texte, visibilité réelle du mot de passe, mutations, validation, sérialisation, traitement ordonné et confirmation.
- `supabase/tests/registration_checks.sql` : création avec le rôle `authenticated`, relations, idempotence, interdiction anonyme et refus d’une autre identité. Données fictives annulées par `ROLLBACK`.
- Le contrôle de sécurité Supabase ne signale aucune nouvelle alerte. Les alertes préexistantes de `public.rls_auto_enable()` restent hors de ce changement ; les deux catalogues sans politique restent fermés.

La livraison réelle d’e-mails dépend de la configuration Auth/SMTP du projet ; aucun e-mail réel n’est envoyé par les tests.

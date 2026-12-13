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

L’assistant principal crée l’établissement, son organisation et son propriétaire dans la base locale chiffrée. Il ouvre une session locale réelle et fonctionne sans réseau ni configuration Supabase. Le mot de passe est validé par la politique locale et seul son dérivé est stocké dans la base. Le brouillon sauvegardé ne crée jamais de session.

Les formulaires conservent les portées des rôles, leurs permissions détaillées et la distinction entre unités de soins et plateaux techniques. Le rôle du propriétaire conserve la gestion du personnel.

L’adaptateur distant et ses migrations restent disponibles pour le futur raccordement au serveur ; ils ne remplacent pas la création locale dans l’injection de dépendances. La vérification d’e-mail distante est différée, conformément au fonctionnement hors ligne de `main`.

## Vérifications

- Tests Flutter : formulaire vide sur téléphone, tablette et ordinateur, grand texte, visibilité réelle du mot de passe, mutations, validation, sérialisation, traitement ordonné et confirmation.
- `supabase/tests/registration_checks.sql` : création avec le rôle `authenticated`, relations, idempotence, interdiction anonyme et refus d’une autre identité. Données fictives annulées par `ROLLBACK`.
- Le contrôle de sécurité Supabase ne signale aucune nouvelle alerte. Les alertes préexistantes de `public.rls_auto_enable()` restent hors de ce changement ; les deux catalogues sans politique restent fermés.

La livraison réelle d’e-mails dépend de la configuration Auth/SMTP du projet ; aucun e-mail réel n’est envoyé par les tests.

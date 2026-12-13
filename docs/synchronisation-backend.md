# Synchronisation avec le backend

## Fonctionnement

SQLite reste la source de vérité de l'application. Une action métier et son opération signée sont enregistrées dans la même transaction par `LocalWriter`. Aucun repository clinique n'attend le réseau. Le journal est aussi la file d'envoi : il reste disponible pendant une coupure, après un arrêt de l'application et après un échange entre téléphones.

`RunBackendSync` appelle `BackendSyncRepository`, qui coordonne le stockage local et `SyncBackend`. Le contrat `SyncBackend` et les messages `BackendSyncRequest` / `BackendSyncPage` sont du Dart pur. `SyncRemoteDataSourceImpl` est le premier adaptateur, pour Supabase ; il est le seul à importer le SDK Supabase pour cette synchronisation. Un backend propriétaire pourra implémenter le même contrat et être choisi dans `sync_backend_factory.dart`, point de composition commun au premier plan et au worker natif.

Une tentative lit un lot d'au plus 100 opérations non acquittées, borne aussi le JSON du lot à 120 Kio, puis envoie ce lot et le curseur courant, puis applique la réponse dans une transaction locale. La réception vérifie les signatures, conserve le journal, fusionne les champs par HLC et enregistre les acquittements et le nouveau curseur ensemble. Une page invalide annule cette transaction. Une réussite actualise aussi `local_credentials.last_sync_at`, sans effacer la date de connexion ni les compteurs de sécurité. Une réponse réseau perdue provoque la réémission des mêmes UUID ; le serveur reconnaît les opérations déjà acceptées. Une opération reçue du serveur est également acquittée pour éviter de la renvoyer.

Les reçus sont propres au backend, identifié par `SYNC_BACKEND_ID` (défaut : `supabase`). Pour migrer vers une nouvelle installation de serveur, changer cette identité : le journal local redevient intégralement à envoyer. Ne pas réutiliser un ancien identifiant avec un serveur vide et un ancien curseur. Un changement de transport vers la même installation peut garder son identité.

## Exécution automatique

- Application ouverte : observation du journal, regroupement des changements pendant 500 ms, tentative périodique toutes les 30 secondes et au retour au premier plan. Après une erreur réseau, l'attente augmente jusqu'à 320 secondes ; un refus de protocole est affiché et réessayé après cinq minutes. Aucun échec réseau n'annule une saisie locale.
- Android : WorkManager maintient un travail périodique avec une fréquence demandée de 15 minutes et un travail ponctuel après écriture / passage en arrière-plan, sous contrainte réseau. Les erreurs réseau demandent une reprise avec attente exponentielle.
- iOS : BGAppRefresh et BGProcessing sont enregistrés dans `AppDelegate` et `Info.plist`. Le système choisit quand les exécuter. La disponibilité du réseau ne garantit pas une exécution immédiate.
- Web et ordinateur : la boucle automatique fonctionne tant que l'application tourne. Aucun service hors processus n'est installé.

Le worker natif ouvre la même base chiffrée et rétablit seulement l'identité de l'appareil, sans ouvrir de session utilisateur ni dépendre d'un widget. Il ne crée jamais une base ou une clé détruite. Chaque exécution native traite au plus un échange réseau ; si le bilan annonce une suite, un nouveau travail est demandé sans traiter cette réussite comme une erreur réseau. Une tentative en premier plan traite au plus huit échanges. Un bail SQLite de deux minutes empêche les deux isolates de synchroniser simultanément ; il expire après une interruption brutale.

Les tables locales `backend_sync_receipts` et `backend_sync_checkpoints` sont introduites par la migration SQLite 3. Elles ne circulent ni par Wi-Fi ni par QR. Le numéro de schéma local ne remplace pas la version du protocole : les opérations des schémas 1, 2 et 3 restent compatibles avec le protocole 1.

Les retours serveur avertissent les blocs cliniques de relire SQLite. Les changements de droits déclenchent aussi une relecture de la session et de ses permissions ; une suspension ferme la session. Au retour au premier plan, la session est relue pour tenir compte d'une réception effectuée par le worker natif.

## Protocole version 1

Une requête contient `protocol_version`, `establishment_id`, `device_id`, `account_id`, `cursor`, `limit` et `operations`. Le transport Supabase place le JSON exact de cette requête dans `payload`, avec un instant UTC, un UUID aléatoire et une signature Ed25519 de `[payload, timestamp, nonce]`. L'enveloppe expire après cinq minutes. Le serveur refuse le rejeu d'un nonce et borne le corps à 512 Kio et le lot à 100 opérations.

Chaque opération porte aussi `changes_json`, le JSON original des valeurs signées. Le réencoder avec un autre langage pourrait transformer `1.0` en `1` et invalider sa signature. Les deux représentations (`changes` et `changes_json`) doivent désigner les mêmes valeurs ; le client et le serveur refusent une divergence. Le JSON original est conservé dans le journal local et dans le flux serveur.

Une réponse contient les identités de la requête, `acknowledged_ids`, `operations`, `snapshots`, `devices`, `cursor`, `has_more` et `server_time`. Les acquittements doivent appartenir au lot envoyé. Le curseur est opaque pour l'application ; Supabase utilise une séquence PostgreSQL en texte, jamais le maximum des HLC des appareils. Une modification ancienne arrivée tard ne peut donc pas être sautée. Un verrou transactionnel par établissement est pris avant d'allouer cette séquence, pour empêcher qu'un lecteur dépasse une transaction non encore validée.

À la première synchronisation d'un établissement, le serveur inscrit une copie initiale de ses lignes dans ce flux, sans secrets de compte ni jetons d'appareil. Les copies initiales sont appliquées avant les opérations de la page et ne remplacent pas des champs locaux plus récents. Les créations déjà présentes dans une copie peuvent ensuite être rejouées dans le journal. Les copies ne produisent pas de nouvelles opérations locales. Le registre authentifié fournit les clés publiques nécessaires pour vérifier les auteurs historiques. Le serveur a déjà autorisé les opérations reçues : les droits actuels d'un auteur ne sont pas réappliqués à son historique local.

Le serveur attribue atomiquement un numéro de dossier définitif par établissement. Il le renvoie dans le flux, sans modifier l'opération signée du téléphone. Ces deux champs réservés sont reçus même si une autre donnée du patient a été modifiée localement entre-temps. Ils ne peuvent pas être fournis ou modifiés par un client. Le journal P2P ne relaie pas ces copies serveur : un appareil sans connexion au serveur conserve le numéro provisoire jusqu’à sa propre réception ou un nouvel amorçage.

## Authentification et contrôles serveur

La fonction Edge `sync` vérifie l'enveloppe et chaque opération avec WebCrypto Ed25519, puis appelle deux RPC réservés au rôle serveur. Les tables métier restent inaccessibles directement aux clients. `verify_jwt=false` est volontaire : les comptes du personnel n'ont pas de session Supabase Auth et s'authentifient par leur appareil enrôlé.

Un appareil propriétaire neuf est enregistré après vérification réelle de son utilisateur Supabase Auth, de son e-mail confirmé et de son compte propriétaire actif. Pour le personnel, la consommation de l'invitation lie son reçu à la clé publique du téléphone ; ce reçu est conservé dans le stockage sécurisé, sous une clé dépendant de la clé de signature locale. Un reçu lié à une autre clé ne permet pas un enrôlement. La création du compte et ses droits doivent d'abord avoir atteint le serveur depuis un appareil autorisé.

L'enrôlement déjà effectué par Wi-Fi peut aussi être présenté au serveur : son opération de création d'appareil est signée par un appareil connu et habilité. Le serveur contrôle cette habilitation avant d'enregistrer le nouvel appareil. Le compte cible doit déjà exister côté serveur ; une activation locale du personnel doit figurer dans le lot pour rendre ce compte actif avant toute réception de données.

Les RPC vérifient les comptes et appareils actifs, l'établissement, les tables et colonnes autorisées, le schéma et les HLC, les permissions de l'auteur et ses unités. Les liens entre établissements restent bloqués par les clés étrangères composées. Un déplacement de parent vérifie aussi le périmètre d'origine. Les champs polymorphes contrôlent leur cible. Les tables en ajout seul, identités d'appareil et identité du propriétaire sont protégées. Un lot refusé n'est ni journalisé ni acquitté.

Le journal partagé conserve les valeurs signées, y compris les empreintes utilisées par les comptes locaux lorsqu'une opération les contient ; ce n'est pas une API de consultation publique. La clé de service Supabase reste exclusivement dans l'environnement de l'Edge Function. Aucun secret ni contenu clinique n'est écrit dans les logs d'erreur.

## Mise en service

1. Appliquer `supabase/migrations/20261213190610_backend_sync.sql` après les migrations existantes.
2. Déployer `supabase/functions/sync` avec la configuration de `supabase/config.toml`. La fonction utilise les variables serveur `SUPABASE_URL` et `SUPABASE_SERVICE_ROLE_KEY` fournies par Supabase.
3. Construire l'application avec les paramètres existants `SUPABASE_URL` et `SUPABASE_PUBLISHABLE_KEY`, transmis hors du dépôt. `SYNC_BACKEND_ID` est facultatif. Aucun paramètre manquant ne bloque les actions locales.
4. Connecter une fois le propriétaire pour enrôler son appareil, puis laisser partir la création des comptes et des droits avant l'activation d'un appareil du personnel.

L'ancienne variante d'activation sans clé publique reste disponible pour compatibilité avec les anciens clients, mais ne fournit pas de reçu d'enrôlement serveur. Ces appareils peuvent être enrôlés par Wi-Fi avec un appareil habilité.

## Vérifications

- `flutter test` couvre la persistance, les coupures, réponses perdues, acquittements invalides, verrous et reprise, changement de backend, pagination, signatures historiques, copies initiales et numéros définitifs.
- `deno check supabase/functions/sync/index.ts` et `deno test supabase/functions/sync/handler_test.ts` vérifient le transport et les signatures réelles, les enveloppes modifiées / expirées, les auteurs inconnus et l'isolation des établissements.
- `supabase/tests/backend_sync_checks.sql` vérifie les RPC dans une transaction annulée : reprise sans doublon, pagination, arrivée tardive, fusion par champ, annulation de lot, protection des numéros, enrôlement local, révocation, droits et périmètre.

La validation locale ne remplace pas un essai sur deux téléphones avec coupure du réseau, arrêt forcé, reprise et restrictions d'économie d'énergie. Une opération individuelle dépassant la limite locale reste dans la file avec un message explicite. La cadence native reste imposée par Android / iOS.

## Déploiement du 13 décembre 2026

La migration `backend_sync` a été appliquée au projet Supabase **Lopitalo**, avec la version distante `20261213194922`. La fonction Edge `sync`, version 1, est active. L'authentification par signature de l'appareil est effectuée par son code ; le contrôle JWT de la passerelle reste désactivé conformément à la configuration prévue.

Les tests SQL de synchronisation et d'invitations ont été exécutés sur le projet distant dans des transactions annulées. Les contrôles confirment que les RPC serveur restent inaccessibles à `anon` / `authenticated`, que RLS est activé sur toutes les tables et qu'aucun établissement fictif du test n'est conservé. Les essais HTTP obtiennent 405 pour une méthode interdite, 400 pour un corps invalide et 403 pour une enveloppe correctement signée par un appareil inconnu. Le dernier essai traverse la vérification cryptographique et le contrôle d'identité en base.

L'audit Supabase après déploiement retrouve les mêmes avertissements qu'avant : droits de `anon` / `authenticated` sur la fonction préexistante `public.rls_auto_enable()` et protection des mots de passe compromis désactivée dans Auth. Ces paramètres n'ont pas été modifiés par ce déploiement. Aucun essai avec un appareil hospitalier réellement enrôlé n'a été effectué dans cette session.

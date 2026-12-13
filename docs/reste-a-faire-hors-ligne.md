# Mode hors ligne : ce qui reste à faire

Ce document sert à reprendre le travail sur le mode hors ligne. Il s'adresse à une personne ou à un agent qui n'a pas suivi les échanges précédents.

Ce qui demande Supabase (synchronisation avec le serveur, création du compte du propriétaire en ligne, e-mails, SMS) **ne fait pas partie de ce travail**. On fait d'abord tout marcher sans connexion.

À lire d'abord : [AGENTS.md](../AGENTS.md), [modele-de-donnees.md](modele-de-donnees.md), [securite.md](securite.md), [analyse-technique.md](analyse-technique.md).

---

## 1. Où en est le travail

Branche : `feature/offline-backend`, partie de `main`. Rien n'est poussé ni fusionné.

### Fait et committé

| Partie | Ce qui marche sans connexion |
|---|---|
| Fondations (`lib/core/database`, `lib/core/sync`) | Base SQLite chiffrée (drift + sqlite3, SQLite3MultipleCiphers, chacha20), les 48 tables, clé gardée dans la puce du téléphone. Chaque modification est écrite par `LocalWriter` dans le journal `ops` : horloge HLC, signature Ed25519 de l'appareil, `field_versions`, `establishment_id` ajouté à chaque ligne. |
| Établissement (`features/establishment`) | Création de l'établissement et du propriétaire sur le premier appareil, à partir d'un modèle (`general_hospital_template.dart`) : services, rôles, priorités, constantes, examens, règles d'alerte, réglages. |
| Connexion (`features/auth`) | Connexion par identifiant et mot de passe (Argon2id), activation d'un compte par code (SHA-256 salé, usage unique, valable 7 jours), déverrouillage par le verrou du téléphone (`local_auth`), verrouillage automatique. |
| Personnel (`features/users`) | Création des comptes, codes d'activation, suspension. |
| Réglages natifs | Android : `FLAG_SECURE`, sauvegardes coupées (`data_extraction_rules.xml`), `FlutterFragmentActivity`. iOS : `ScreenShield` dans `AppDelegate.swift`, phrase Face ID. |
| Patients (`features/patients`) | Admission, liste, fiche, « vu », sortie, numéro de dossier provisoire `P-<appareil>-NNNN`, trace d'ouverture du dossier (`record_access_logs`). |
| Constantes (`features/vitals`) | Saisie avec lecture immédiate des valeurs hors norme, tableau, courbes. |
| Plan des lits (`features/ward`) | Salles et lits, lit choisi, changement de lit, lit indisponible, nouvelle salle. |
| Laboratoire (`features/lab`) | Demande d'examens, file du labo, « Marquer reçu », saisie et lecture des résultats, évolution des paramètres. |
| Transmissions (`features/handover`) | Notes, tâches à heure fixe, coche, garde de jour ou de nuit, relève. |
| Alertes (`features/alerts`) | Alertes calculées (non vu, sortie dépassée, examen urgent, résultat, rappel), « vu », « reçu », « rappeler dans 10 min », nouveau rappel, règles activables. |
| Accueil (`features/home`) | Vues soignant, laboratoire et direction, lues dans la base. |

Les fichiers de données fictives (`*_fixtures.dart`) de toutes ces features ont été supprimés.

### À vérifier en premier

Le dernier commit (`b894991`) contient l'accueil. Ses tests passaient (`flutter test test/features/home`), mais **la suite complète n'a pas été relancée depuis**. Avant toute nouvelle modification, lancer :

```bash
dart format .
flutter analyze
flutter test
```

---

## 2. Ce qui reste à faire

### 2.1 Données cliniques : trois features encore sur des données fictives

Les fichiers de données fictives existent encore pour ces features : `audit_fixtures.dart`, `settings_fixtures.dart`, `sync_fixtures.dart`. `onboarding_fixtures.dart` peut rester : ce sont les textes fixes des écrans de présentation.

**a. Audit (`features/audit`)**

Écrans : `audit_screen.dart`, `audit_record_screen.dart`. Entités : `AuditEvent`, `AuditData`.

- Historique des modifications : lu dans la table `ops`. Pour chaque ligne, retrouver l'auteur (`account_id`), l'appareil, la table, l'action et les champs changés (`changes_json`), puis les traduire en phrases lisibles (« Admission de … », « Constantes saisies »…).
- Consultations du dossier : lues dans `record_access_logs`. Il faut la permission `audit.access.read`.
- Recherche par personne : « quels dossiers ce compte a-t-il ouverts ? ».
- Permissions : `audit.read` pour l'historique, `audit.access.read` pour les consultations. Voir [features/audit.md](features/audit.md) et [securite.md](securite.md) §11.

**b. Réglages (`features/settings`)**

Écrans : réglages, priorités, rôle, taille du texte. Entités : `SettingTopic`, `SettingEntry`, `SettingGroup`, `AlarmLevel`, `SettingsData`.

- **Priorités** : lire et modifier `priority_levels` (nom, couleur, délai « non vu »). Permission `settings.manage`.
- **Rôle** : lire et modifier `roles` et `role_permissions`. Permission `users.manage`.
- **Taille du texte** : c'est un réglage de l'appareil. Il ne doit pas être synchronisé : le garder dans une table locale ou dans `local_session`.
- **Heures de garde** : les réglages `care.day_shift_start_hour` (6 h) et `care.night_shift_start_hour` (18 h) existent dans `establishment_settings`. Il faut un écran pour les changer.
- **Réglages de sécurité** (`security.*` dans `establishment_settings`) : à montrer au MD.
- L'entrée **« Code PIN »** est encore affichée dans les réglages. Elle ne sert plus, puisque le verrou de l'application est celui du téléphone. Il faut la remplacer par « Verrou du téléphone », ou la retirer **après accord**.

**c. Synchronisation (`features/sync`)**

Écrans : `sync_screen`, `sync_share_screen`, `sync_scan_screen`, `sync_exchange_screen`, `sync_conflict_screen`. Cette feature dépend de la partie 2.2.

- État local : opérations du journal pas encore envoyées, date du dernier échange par appareil (`sync_state`, `sync_peers`), appareils connus (`devices`).
- Conflits : deux versions d'un même champ, d'après `field_versions`. L'écran de conflit montre les deux versions ; le choix fait est écrit comme une nouvelle modification.

### 2.2 Partage entre téléphones (étape 4 demandée par le propriétaire du projet)

**Mise à jour du 13 décembre 2026** : le moteur local et ses tests sont implémentés,
avec accord sur les quatre packages et la configuration native. Le téléphone est
lié au compte choisi par l’administrateur. Voir [partage-local.md](partage-local.md)
pour le protocole et ses limites ; les essais sur vrais téléphones restent à faire.
La liste ci-dessous conserve le périmètre initial.

Plan initial : **Avant de commencer, demander l'accord pour les packages**, comme le veut AGENTS.md. Packages envisagés :

- `bonsoir` : trouver les téléphones du même Wi-Fi ;
- `shelf` : petit serveur HTTP local sur le téléphone ;
- `mobile_scanner` : lire un QR code ;
- `qr_flutter` : afficher un QR code.

Ce qu'il faut construire :

1. **Enrôlement d'un téléphone par QR code.** Le MD montre un QR qui contient l'établissement, un jeton à usage unique et la clé publique de l'appareil. Le nouveau téléphone le lit, reçoit la clé de l'établissement et une copie des données, puis s'enregistre dans `devices`.
2. **Échange du journal sur le Wi-Fi local.**
   - Les deux téléphones comparent leurs vecteurs de versions (`sync_state`) et s'envoient les opérations manquantes.
   - Chaque opération reçue est vérifiée : signature de l'appareil d'origine, appareil non révoqué, même établissement.
   - Les opérations sont ensuite appliquées champ par champ : le plus grand HLC gagne (`field_versions`).
   - Les échanges sont chiffrés avec la clé de l'établissement.
3. **QR de secours**, quand il n'y a pas de Wi-Fi commun : un paquet d'opérations découpé en plusieurs QR.
4. **Le web ne fait pas d'échange local.** Un navigateur ne peut pas parler aux téléphones du réseau : sur le web, la synchronisation passera seulement par le serveur (hors de ce travail).
5. Le **numéro de dossier définitif** sera donné par le serveur. Le numéro provisoire reste affiché en attendant. Rien à faire hors ligne, sauf afficher le numéro provisoire comme tel.

Références : [analyse-technique.md](analyse-technique.md) (synchronisation), [securite.md](securite.md) §9 (données en transit), [features/sync.md](features/sync.md).

### 2.3 Mettre à jour la documentation

Ces décisions ont été prises pendant le code. Elles ne sont pas encore écrites dans `docs/` :

- **Chiffrement** : `securite.md` parle d'AES-256 ; le code utilise **chacha20** (SQLite3MultipleCiphers, `sqlite3` version 3). `sqlcipher_flutter_libs` a été abandonné.
- **Codes d'activation** : SHA-256 salé, à usage unique. Le code seul suffit avec l'identifiant.
- **Vérification de l'e-mail du propriétaire** : sautée hors ligne. Elle se fera avec le serveur.
- **Code PIN** : l'écran du code PIN est remplacé par le verrou du téléphone.
- **Table `field_versions`** : elle sert à fusionner champ par champ. À décrire dans `modele-de-donnees.md`.
- **Consultation d'un dossier** : elle est écrite comme une opération signée du journal (`LocalWriter.logAccess`).
- **`ClinicalContext`** et son flux de changements (`lib/core/clinical/clinical_context.dart`), décrits en partie 3 ci-dessous.
- **Alertes** : elles ne sont pas enregistrées, elles se calculent. Ce qui a été traité ou repoussé est gardé seulement sur le téléphone, dans la table locale `notifications` (types `alert_handled` et `alert_snoozed`).
- **Tâches répétées** : une tâche répétée, une fois cochée, crée la suivante (`lib/core/database/services/care_task_store.dart`).
- **Heures de garde** : réglages `care.day_shift_start_hour` et `care.night_shift_start_hour`.
- **Ordre des constantes par défaut** (modèle d'établissement) : température, pouls, tension, SpO2, fréquence respiratoire, glycémie, douleur, poids.
- **Fiches `docs/features/*.md`** : à relire. Plusieurs décrivent encore des données fictives.

### 2.4 Points techniques en suspens

- **Web** : la base ne peut pas s'ouvrir dans le navigateur tant que le fichier `sqlite3mc.wasm` n'est pas ajouté dans `web/`. **Le téléchargement demande l'accord du propriétaire du projet.**
- **iOS** : jamais compilé (le travail a été fait sous Windows). `ScreenShield` utilise une astuce non officielle : à vérifier sur un Mac, et après chaque nouvelle version d'iOS.
- **Android** : `cryptography_flutter` applique le plugin Kotlin Gradle d'une façon qu'une future version de Flutter refusera (avertissement au build). À suivre.
- **Android** : la dépendance `androidx.appcompat:appcompat:1.7.0` a été ajoutée dans `android/app/build.gradle.kts` pour `FlutterFragmentActivity`.
- [x] **Sons et vibrations des alertes** : les interrupteurs conservent maintenant des préférences locales à l’appareil, indépendantes du compte et jamais synchronisées. Voir [alerts.md](features/alerts.md). Les alarmes système restent à implémenter.
- **Alarmes du système** : la table `scheduled_notifications` existe, mais aucune alarme Android ou iOS n'est programmée. Les alertes ne se voient que dans l'application. Il faudra un package de notifications locales (**à demander**).
- [x] **Ordre des alertes** : tri par timestamp complet de déclenchement, après la priorité ; test couvrant le passage de minuit.
- [x] **Recherche dans le catalogue des examens** : filtre dans le bloc avec un debounce de 300 ms, choix conservés par identifiant et recherche réinitialisée à chaque ouverture.
- [x] **Nouveau rappel** : heure libre reliée au bloc (prochaine occurrence de l’heure) et patient choisi parmi les hospitalisés du service, sans modifier le dossier ouvert.
- [x] **Accueil du laboratoire** : après accord, la demande choisie passe par `ClinicalContext` et ouvre directement sa saisie. Une sélection périmée n’ouvre jamais un autre examen. Voir [contexte-clinique.md](contexte-clinique.md).
- **Fichier inutilisé** : `pin_pad.dart` ne sert plus. Le supprimer demande l'**accord** du propriétaire du projet.
- [x] **Navigation** : Accueil, Services, Personnel, Patients dans la barre du bas ; alertes dans la barre du haut. Un service ouvre son plan des lits et les actions existantes. Voir [navigation.md](navigation.md).

---

## 3. Comment c'est construit (pour continuer dans le même style)

### Une feature branchée sur la base

1. **Entités (`domain/entities`)** : les écrans gardent leurs entités d'affichage. On y ajoute seulement les identifiants utiles (`id`, `patientId`, `admissionId`…).
2. **Contrat (`domain/repositories`)** : une méthode de lecture qui renvoie toutes les données de l'écran, puis une méthode par action.
3. **Use cases (`domain/usecases/<feature>_usecases.dart`)** :
   - chacun commence par `_current.deniedUnless({Permissions.x, …})`, qui suffit si le compte a **une** des permissions ;
   - la validation métier se fait ici et renvoie un `ValidationFailure` avec un message en français.
4. **Datasource local (`data/data_sources/local_datasource`)** :
   - lecture avec drift (`_db.select(...)`) ;
   - écriture **uniquement** par `LocalWriter` (`insert`, `update`, `transaction`), pour que chaque modification soit signée et synchronisée ;
   - les tables en ajout seul (`AppDatabase.appendOnlyTables`) refusent `update` ;
   - après une écriture : `_context.notify(ClinicalChange.data)` ;
   - une erreur métier lève une exception propre à la feature (`XxxActionException`) ;
   - l'heure passe par `DateTime Function() now`, pour les tests.
5. **Repository (`data/repositories`)** : `_guard` transforme l'exception métier en `ValidationFailure`, et toute autre exception en `StorageFailure`.
6. **Bloc** :
   - il s'abonne à `WatchClinicalChanges` (`session`, `unit`, `patient`, `data`) et se recharge à chaque changement (`reset: true` sur `session`) ;
   - les actions passent par `_act`, qui gère `actionStatus` et `actionFailure` ;
   - un écran écoute `actionStatus` pour fermer la page ou afficher le message d'erreur.
7. **Injection** : enregistrer tout dans `lib/core/di/service_locator.dart`, avec `watch: sl()` pour le bloc.

### Services partagés (`lib/core`)

- `ClinicalContext` : service affiché (`unitId`), dossier ouvert (`patientId`, `admissionId`), lit proposé (`bedId`), et le flux `changes`. Une feature qui ouvre un patient appelle `openPatient(...)` ; les autres blocs suivent d'eux-mêmes.
- `ClinicalReader` :
  - services du compte, service actif, séjours ouverts d'un service (`OpenStay` : patient, lit, priorité, dernière visite) ;
  - dernier relevé, normes d'un paramètre, noms des comptes.
- `CareTaskStore` : cocher une tâche, en gérant les tâches répétées.
- `LocalSessionStore.intSetting(clé, valeur par défaut)` : lire un réglage de l'établissement.

### Tests

- `test/support/clinic_stack.dart` : `ClinicStack.create()` crée un établissement fictif complet dans une base en mémoire, avec un compte connecté.
- Chaque feature a son petit fichier d'aide (`test/features/<feature>/<feature>_test_stack.dart`), puis des tests du datasource, des use cases et du bloc.
- Dans le modèle d'établissement, le niveau de priorité `2` est « Prioritaire » (délai « non vu » de 2 h) et le niveau `0` est « Standard » (pas de délai).
- Données de test **fictives uniquement** (« Testeur Paul »…).

### Règles à ne pas oublier

- Les écrans reproduisent les maquettes validées (Version 3). Tout écart est **noté et signalé** au propriétaire du projet.
- Pas de logique métier dans `presentation/`. Pas de fichier de `presentation/` au-delà de 300 lignes.
- Ces actions se font seulement après accord : modifier un fichier existant de `lib/core`, ajouter un package, toucher à `android/` ou `ios/`, supprimer un fichier.
- Commits au format Conventional Commits, en français.

---

## 4. Écarts avec les maquettes, à faire valider

Ces changements ont été faits pour que les écrans marchent. Ils ne sont pas encore validés par le propriétaire du projet :

- Le pavé du code PIN est remplacé par la fenêtre de déverrouillage du téléphone. L'entrée « Code PIN » des réglages est encore là.
- Nouveaux écrans vides (« Aucune salle dans ce service », « Aucune demande en attente », « Ouvrez d'abord la fiche d'un patient »…).
- Admission : la puce « Date » est retirée, et le champ du médecin n'est plus modifiable.
- Lecture des constantes : les mots sont toujours au féminin (« Normale », y compris pour le pouls).
- Plan des lits : les puces de filtre ne filtrent pas encore.
- Services : l'icône de modification est devenue « Retirer ».
- Salles : affichage en puces sur téléphone.
- Invitation : « Renvoyer l'invitation » est retiré. Le bouton SMS de l'écran d'activation est désactivé (il faut le serveur).
- Laboratoire : un bouton **« Marquer reçu »** est ajouté à côté de « Valider le résultat », tant que l'échantillon n'est pas arrivé.
- Alertes : toucher une alerte « non vu » ouvre la fiche du patient. Avant, cela montrait l'alarme en haut de l'écran (`HeadsUpAlarm`), qui n'est plus utilisée.
- Transmissions et rappels : les textes ne sont plus pré-remplis (« Contrôler la température » devient un exemple grisé).

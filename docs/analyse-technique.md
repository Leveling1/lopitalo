# Lopitalo — Analyse technique (V1)

*Document initial du 9 décembre 2026, mis à jour le 13 décembre 2026. Ce document complète [analyse-initiale.md](analyse-initiale.md) avec les réponses du client et les décisions prises. Pour l'échéance, les rôles, le découpage et les questions, c'est ce document qui fait foi.*

> **Mise à jour 10 déc.** : l'application doit être **modulaire et paramétrable pour n'importe quel hôpital**. Les services, rôles, priorités, examens et délais ne sont plus écrits dans le code : ils viennent d'un **profil d'établissement** chargé à l'installation. Le tableau du §2 et les valeurs du §1 deviennent le **modèle** de ce premier hôpital. Voir [architecture-modulaire.md](architecture-modulaire.md), qui l'emporte en cas de contradiction.

---

## 1. Décisions prises

| Sujet | Décision |
|---|---|
| Échéance | Présentation au médecin directeur le **14 janvier 2027**. ⚠️ Le 14 janvier 2027 est un **jeudi**. Le lundi le plus proche est le **11**. → **À confirmer.** Il reste environ 5 semaines, fêtes comprises. |
| Front | **Flutter**, architecture **par feature** (générée avec `clean_structure`), **Bloc**, `get_it`, `go_router`, `dartz` |
| Backend | **Supabase** pour le prototype. **Objectif : un backend à nous.** L'application ne doit donc **jamais dépendre directement** de Supabase (voir §4). |
| Hors ligne | **Toutes** les fonctions doivent marcher sans internet. Le partage entre téléphones doit se faire **sans acheter de matériel** (voir §3). |
| Appareils | **Chaque personne a son propre téléphone.** Pas d'appareil partagé. |
| Comptes | Créés par le **Médecin Directeur (MD)** et le **Médecin Chef de Staff (MCS)** |
| Services | **4** : chirurgie, médecine interne, pédiatrie, gynéco-obstétrique. Le **laboratoire** sert tous les services. |
| Alarme « patient non vu » | Le délai est **choisi par l'utilisateur, patient par patient**, pour les niveaux *Prioritaire* et *À surveiller* |
| Examen urgent | Tant que le labo n'a pas saisi le résultat, **le labo** reçoit un rappel **toutes les 10 min** |
| Hors V1 | Aspects légaux et hébergement, reprise des données du POC, modèle commercial |

## 2. Rôles et permissions (proposition à valider)

| Action | MD | MCS | Superviseur | Médecin | Médecin interne | Infirmier | Laborantin |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Créer ou désactiver des comptes | ✅ | ✅ | | | | | |
| Gérer les salles et les lits | ✅ | ✅ | | | | | |
| Voir les patients | Tous services | Tous services | Tous services | Son service | Son service | Son service | Examens seulement |
| Admettre ou modifier un patient, faire sortir | ✅ | ✅ | ✅ | ✅ | ✅ | | |
| Saisir des signes vitaux ou une glycémie | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | |
| Conduite à tenir, transmissions | ✅ | ✅ | ✅ | ✅ | ✅ | Lecture + notes | |
| Demander un examen (et le marquer urgent) | ✅ | ✅ | ✅ | ✅ | ✅ | | |
| Saisir le résultat d'un examen | | | | | | | ✅ |
| Régler l'alarme d'un patient, sa date de sortie prévue | ✅ | ✅ | ✅ | ✅ | ✅ | | |
| Voir l'historique des modifications | ✅ | ✅ | ✅ | Son service | Son service | | |

On stocke les rôles et les permissions **comme des données** : une table `role_permissions`. Ils ne sont pas codés en dur dans l'application, et un même utilisateur peut être rattaché à plusieurs services.

## 3. Partager les données sans internet et sans matériel

### Le problème
Il faut que tout marche hors ligne, et en plus que les informations passent d'un téléphone à l'autre : un examen urgent doit arriver au labo, un résultat doit revenir au médecin, et une admission doit être visible par toute l'équipe. Le tout **avec seulement les téléphones**.

### La solution : chaque téléphone garde toutes les données et se synchronise avec ceux qui sont à côté
1. **Chaque téléphone a sa propre base SQLite**, qui contient les données de son établissement ; les lectures appliquent le périmètre du compte. L'application lit et écrit **uniquement dans cette base**. L'interface ne dépend donc jamais du réseau.
2. **Chaque modification est enregistrée dans un journal** (on n'efface jamais rien) : `{id, entité, champ, valeur, auteur, appareil, horodatage}`. L'horodatage est un **HLC** (Hybrid Logical Clock), une horloge qui reste fiable même si l'heure des téléphones est mal réglée.
3. **Deux appareils qui se rencontrent s'échangent ce qui manque à l'autre.** Chacun dit jusqu'où il en est pour chaque appareil connu (vecteur de versions), et l'autre lui envoie la suite.
4. **Pas de conflit grâce à des règles simples (CRDT)** :
   - **ajouts seuls** pour les relevés, résultats, notes et historique : deux personnes ne peuvent pas écrire au même endroit ;
   - **champ par champ** pour les valeurs modifiables (lit, priorité, conduite à tenir…) : la valeur la plus récente gagne, et l'ancienne reste dans le journal.
5. **Les informations circulent de proche en proche** : un téléphone qui reçoit des données les transmet aux suivants qu'il croise. Même si le labo et le médecin ne sont jamais connectés en même temps, l'info passe par un infirmier ou un collègue qui a croisé les deux.
6. **Échange serveur prévu** : le journal devra aussi être envoyé et reçu via le backend. Ce raccordement clinique n’est pas implémenté ; la connexion et les invitations distantes existantes sont distinctes du journal.

> Bonus : **le journal sert aussi d'historique des modifications** (« qui a modifié quoi »), sans rien développer en plus.

### Comment les téléphones se connectent entre eux (sans matériel)
| Moyen | Comment | + | − |
|---|---|---|---|
| **A. Réseau local Wi-Fi** *(recommandé en premier)* | Un téléphone active son **point d'accès** (pas besoin de forfait data), ou on utilise un Wi-Fi existant **même sans internet**. Les applis se trouvent automatiquement (**mDNS**, package `bonsoir`) et se synchronisent en HTTP (`shelf`). | Android **et** iOS. Rapide. Facile à tester. | Il faut qu'une personne active son point d'accès, ce qui vide sa batterie. |
| **B. Nearby Connections** (Android) | Bluetooth + Wi-Fi Direct, sans aucune configuration (package `nearby_connections`) | Totalement automatique | **Android seulement**. Plus délicat en arrière-plan. |
| **C. QR code** (secours) | Un téléphone affiche un QR code avec les dernières modifications, l'autre le scanne | Marche toujours | Manuel, peu de données à la fois |

**Recommandation** : V1 = **A** (le même code marche sur Android et iOS), **C** en secours pour les cas critiques (activer un compte, transmettre un résultat urgent). On ajoute **B** si un test sur place montre que personne ne pense à activer le point d'accès. Tous ces moyens passent par une même interface `PeerTransport`.

### Alertes calculées à la lecture (implémentation actuelle)
`AlertsLocalDataSource.readData` recalcule les alertes à partir de SQLite et de l'heure courante :

- **Patient non vu** : dernière visite « vu » ou dernier relevé (sinon admission), plus le délai du séjour ou de sa priorité.
- **Sortie dépassée** : date prévue atteinte, séjour encore ouvert.
- **Examen urgent non reçu** : demande urgente au statut `requested` ou `delivered`. Les soignants voient celles des patients du service ; un compte ayant `lab.result.write` peut voir toutes les demandes concernées. La réception retire cette alerte du centre.
- **Résultat disponible** : résultat saisi dans les dernières 24 h pour un patient du service.
- **Rappel** : ligne `reminders` arrivée à échéance, non terminée et visible pour son destinataire.

Les règles `alert_rules.enabled` activent les calculs correspondants. La liste est triée par urgence, puis par timestamp complet de déclenchement. Les mentions de destinataires décrivent l'alerte dans l'interface ; elles ne constituent pas un envoi réseau.

Les alertes calculées ne sont pas enregistrées. `notifications` garde seulement le traitement (`alert_handled`) ou le report (`alert_snoozed`, date de reprise dans `read_at`) par compte et par téléphone, ainsi que les préférences de son et de vibration de l'appareil (`device_alert_setting`). Ces écritures ne passent pas par `LocalWriter` et ne sont jamais synchronisées.

**Aucune notification système n'est encore programmée.** `scheduled_notifications` est prévue dans le schéma, mais aucun ordonnanceur de notifications locales n’est encore raccordé dans le code vérifié. Le rappel sonore périodique des examens urgents reste donc à réaliser. L'état « reçu par le labo » vient des écritures de réception de la demande ; il n'atteste pas simplement d'un échange réseau.

### Contexte clinique et rechargement des écrans

`ClinicalContext` (`lib/core/clinical/clinical_context.dart`) est un service partagé en mémoire : `unitId` (service), `patientId`, `admissionId` (dossier ouvert), `bedId` (lit proposé à l'admission) et `examRequestId` (demande choisie depuis l'accueil du labo).

Son flux broadcast `changes` émet `session`, `unit`, `patient`, `examRequest` ou `data`. Changer `unitId` ou appeler `openPatient` n'émet que si la sélection change ; `openExamRequest` signale la demande choisie. `clear()` efface toutes les sélections et émet `session`. Ce contexte n'est ni une table ni une donnée synchronisée.

Les blocs cliniques écoutent `WatchClinicalChanges` et relisent les données lors des changements utiles. Les datasources signalent `ClinicalChange.data` après une écriture validée. Les sélections interfeatures passent par les use cases et le contexte, sans importer un autre bloc ou écran. La navigation vers une saisie labo attend le succès du use case ; une demande périmée ne doit pas en ouvrir une autre. Voir [contexte-clinique.md](contexte-clinique.md).

### Tâches répétées : `CareTaskStore`

`CareTaskStore` (`lib/core/database/services/care_task_store.dart`), utilisé par l'accueil et les transmissions, coche ou décoche une ligne `reminders` via `LocalWriter`. Il écrit `done_at` et `done_by` dans une transaction. À la première coche d'une tâche répétée (`repeat_min > 0`), il crée automatiquement la suivante en conservant patient, séjour, titre, répétition et destinataires.

La prochaine échéance est calculée depuis l'échéance précédente, par pas de `repeat_min`, jusqu'à être **strictement après** l'heure de la coche : aucun rattrapage de toutes les occurrences manquées. Une tâche déjà faite ne recrée pas de suite si on la coche encore. Décocher efface les champs de réalisation sans supprimer la tâche suivante ; une nouvelle coche après décochage peut donc créer une autre occurrence. Ce n'est pas une génération autonome en arrière-plan. Chaque écriture produit sa propre opération signée dans la même transaction.

Les limites des gardes sont lues dans `care.day_shift_start_hour` / `care.night_shift_start_hour` (6 h / 18 h par défaut), modifiables dans les réglages.

### Limites à connaître
- **Si aucun téléphone ne se croise, rien ne circule.** Aucun système sans matériel ne règle ça. L'accusé de réception rend ce problème visible.
- **Échanges en arrière-plan** : le journal serveur utilise WorkManager sur Android et BGTaskScheduler sur iOS, sous réserve de la cadence et des restrictions du système. Le partage entre téléphones reste lié au processus actif. Voir [synchronisation-backend.md](synchronisation-backend.md) et [partage-local.md](partage-local.md).
- **Rappels système toutes les 10 min (à implémenter)** : il faudra l'autorisation d'alarmes exactes sur Android 12+ (`SCHEDULE_EXACT_ALARM`). Certaines marques (Tecno, Infinix, Xiaomi…) tuent les applis en arrière-plan : il faudra un guide de réglage.
- **Données par téléphone** : un service avec 62 lits, c'est quelques Mo par an. Ça tient sans problème.

### Connexion et sécurité hors ligne (minimum même en V1)
- **Création d’un compte hors ligne** : un compte ayant `users.manage` crée le personnel et son code d’activation. Après enrôlement local et réception des données, le membre active le compte avec son code et choisit son mot de passe. Sur un appareil vierge utilisant une invitation distante, Internet est requis ; voir [activation-personnel.md](activation-personnel.md).
- **Connexion hors ligne** : le mot de passe est vérifié contre une empreinte stockée en local (Argon2id). Ensuite, l'appli se déverrouille avec le **verrou du téléphone** (code, schéma, empreinte ou visage) : pas de PIN propre à l'appli. Voir [securite.md](securite.md) §4.4.
- **Base de données chiffrée** sur le téléphone (chacha20, SQLite3MultipleCiphers via `sqlite3` version 3, clé rangée dans `flutter_secure_storage`). Un téléphone perdu ne doit pas exposer de données de patients.
- **Échanges entre téléphones authentifiés** avec une **clé propre à l'établissement**, remise lors de l’enrôlement local autorisé. Un téléphone étranger branché sur le point d'accès ne peut rien lire.
- **Permissions vérifiées à la réception** : un téléphone refuse une modification qui ne respecte pas les rôles (par exemple un résultat d'examen saisi par quelqu'un qui n'est pas laborantin). Le serveur refait la même vérification.

## 4. Utiliser Supabase sans en dépendre

```
Présentation (Bloc)  →  Domain (entités, use cases, interfaces de repository)
                              ↑
Data : repositories  →  base locale (drift/SQLite)   ← seule source de vérité pour l'appli
                              ↑
Sync : LocalSyncEngine  →  journal + vecteurs de versions
         ├── PeerTransport   (réseau local) + QR de secours
         └── échange serveur du journal à raccorder
```

Règles :
1. **Les repositories cliniques utilisent SQLite.** Les appels Supabase d’inscription, de récupération du propriétaire et d’invitation sont isolés dans les datasources distants ; les couches domain et présentation ne dépendent pas du SDK. Aucun `SupabaseGateway` ou `AuthGateway` n’est défini dans le code actuel.
2. **Le journal clinique reste local et échangeable entre appareils.** Le serveur possède son schéma et des fonctions SQL pour l’inscription, l’amorçage du propriétaire et les invitations. Il applique leurs contrôles de droits et d’usage unique ; le transport du journal clinique vers le serveur reste à raccorder.
3. **Le format de synchro est à nous et il est versionné** (JSON). Ni PowerSync, ni ElectricSQL, ni Realtime : aucun ne gère la synchro entre téléphones, et ils nous lieraient au fournisseur.
4. **Les primitives HLC et les opérations** sont dans `lib/core/sync/`. Le moteur, les imports et les transports sont dans `lib/features/sync/data/`, leurs contrats dans `domain/`. Aucun package `packages/lopitalo_sync` n’existe actuellement ; une extraction reste une possibilité future.
5. **Migrations SQL en fichiers classiques** (Postgres standard). Les règles RLS servent de filet de sécurité, pas à porter la logique métier.

## 5. État du projet au 13 décembre 2026

L'application démarre avec injection, routeur et blocs. Les features cliniques, l'audit et les réglages lisent SQLite ; le partage local dispose d'un moteur, d'un enrôlement et de QR réels. Les anciens constats de démo compteur et de routeur non compilable ne décrivent plus le dépôt.

Les dépendances installées comprennent `drift`, `sqlite3` v3 (`source: sqlite3mc`), `flutter_secure_storage`, `local_auth`, `cryptography`, `cryptography_flutter`, `supabase_flutter`, `bonsoir`, `shelf`, `mobile_scanner` et `qr_flutter`. Un ajout de `flutter_local_notifications` et `timezone` est présent dans le fichier de dépendances de travail au moment de cette relecture, sans ordonnanceur raccordé dans le code vérifié. Les packages de service de premier plan et Nearby ne sont pas installés. Tout ajout suit AGENTS.md.

La base web attend encore `web/sqlite3mc.wasm`. Les essais de partage et de protection sur de vrais appareils restent nécessaires. Les noms historiques `constatns.dart`, `exeptions.dart`, `app_diemens.dart` restent conservés conformément à AGENTS.md.

## 6. Features présentes (`lib/features/`)

| Feature | Rôle |
|---|---|
| `auth` | Activation, connexion en ligne et hors ligne, déverrouillage par le verrou du téléphone, session |
| `users` | Comptes, rôles, rattachement aux services (MD/MCS) |
| `ward` | Services, salles, lits, plan des lits, indicateurs |
| `patients` | Admission, fiche, transmissions, priorité, sortie prévue, archives |
| `vitals` | Relevés de signes vitaux et de glycémie, courbes |
| `lab` | Demandes, urgence, file du labo, résultats |
| `alerts` | Alertes calculées, traitement et report locaux ; notifications système à réaliser |
| `audit` | Historique des modifications (lu dans le journal) |
| `sync` | Moteur et transports locaux, enrôlement, état et revue des versions ; primitives HLC et journal partagés dans `core/` |
| `settings` | Salles et lits, priorités, rôles, gardes, sécurité en lecture et taille du texte |
| `establishment` | Brouillon, inscription distante et installation locale de l’établissement |
| `home`, `handover`, `splash`, `onboarding` | Accueils, transmissions et tâches, démarrage et présentation |

## 7. Plan initial jusqu’au 14 janvier (historique)

| Semaine | Objectif |
|---|---|
| S1 (9-13 déc.) | Base du projet (corrections, DI, router, thème), schéma `drift`, **spike de synchro** : 2 téléphones Android sur un point d'accès, échange du journal |
| S2 (14-20 déc.) | `auth` + `users` (dont hors ligne), `ward`, `patients` (parité avec le POC) |
| S3 (21-27 déc.) | `vitals` + courbes, `alerts` (non vu, sortie dépassée), `audit` |
| S4 (28 déc.-3 janv.) | `lab` (urgent, rappel 10 min, résultat, accusé de réception), synchro Supabase |
| S5 (4-10 janv.) | Les 4 services, tests sur place avec plusieurs téléphones, correctifs, sécurité minimale, APK |
| 11-14 janv. | Marge, démo |

**Le plus gros risque est la synchro entre téléphones.** Il faut la valider **dès S1** sur de vrais téléphones, ceux que l'équipe utilise sur place.

## 8. Questions qui restent

1. **Date** : jeudi 14 janvier ou lundi 11 janvier ?
2. **« Médecins internes »** : est-ce la même chose que les « médecins stagiaires » (MS) du POC ?
3. **Alarme « patient non vu »** : qui la reçoit ? Le médecin responsable du patient, toute l'équipe de garde du service, ou les infirmiers ?
4. **Infirmiers et superviseurs** : la matrice du §2 est-elle correcte ?
5. **Résultats du labo** : texte libre, ou valeurs structurées (glycémie en chiffres pour alimenter la courbe) ?
6. **Parc de téléphones** : proportion d'iPhone ? Marques Android les plus courantes (Tecno, Infinix, Samsung…) ? Ça décide entre le moyen A et B, et les réglages de batterie.
7. **Wi-Fi sans internet** : y a-t-il déjà un routeur ou une box à l'hôpital, même sans abonnement ? Ce serait la meilleure solution pour le moyen A, sans aucun achat.
8. **Équipes de garde** : faut-il gérer les gardes (qui est de garde, pour savoir qui notifier) dès la V1 ?

## Synchronisation serveur indépendante du fournisseur

Le moteur serveur utilise le contrat Dart pur `SyncBackend` et le protocole Lopitalo version 1. Son adaptateur Supabase est confiné au datasource distant de `sync`. SQLite conserve les opérations, reçus par backend, curseurs et baux entre isolates ; seules les opérations acquittées quittent la file d'envoi. Le schéma local 3 ajoute deux tables exclusivement locales sans invalider les opérations des schémas précédents. Le flux serveur utilise une séquence de réception transactionnelle plutôt que les HLC pour sa pagination. Le protocole, les contrôles et les limites d'exécution native sont décrits dans [synchronisation-backend.md](synchronisation-backend.md).

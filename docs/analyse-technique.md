# Lopitalo — Analyse technique (V1)

*9 décembre 2026. Ce document complète [analyse-initiale.md](analyse-initiale.md) avec les réponses du client et les décisions prises. Pour l'échéance, les rôles, le découpage et les questions, c'est ce document qui fait foi.*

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
1. **Chaque téléphone a sa propre base SQLite**, qui contient toutes les données de son service. L'application lit et écrit **uniquement dans cette base**. L'interface ne dépend donc jamais du réseau.
2. **Chaque modification est enregistrée dans un journal** (on n'efface jamais rien) : `{id, entité, champ, valeur, auteur, appareil, horodatage}`. L'horodatage est un **HLC** (Hybrid Logical Clock), une horloge qui reste fiable même si l'heure des téléphones est mal réglée.
3. **Deux appareils qui se rencontrent s'échangent ce qui manque à l'autre.** Chacun dit jusqu'où il en est pour chaque appareil connu (vecteur de versions), et l'autre lui envoie la suite.
4. **Pas de conflit grâce à des règles simples (CRDT)** :
   - **ajouts seuls** pour les relevés, résultats, notes et historique : deux personnes ne peuvent pas écrire au même endroit ;
   - **champ par champ** pour les valeurs modifiables (lit, priorité, conduite à tenir…) : la valeur la plus récente gagne, et l'ancienne reste dans le journal.
5. **Les informations circulent de proche en proche** : un téléphone qui reçoit des données les transmet aux suivants qu'il croise. Même si le labo et le médecin ne sont jamais connectés en même temps, l'info passe par un infirmier ou un collègue qui a croisé les deux.
6. **Dès qu'un téléphone a internet**, il envoie et reçoit le journal avec le serveur (Supabase aujourd'hui, notre backend demain). **C'est exactement le même échange** qu'entre deux téléphones.

> Bonus : **le journal sert aussi d'historique des modifications** (« qui a modifié quoi »), sans rien développer en plus.

### Comment les téléphones se connectent entre eux (sans matériel)
| Moyen | Comment | + | − |
|---|---|---|---|
| **A. Réseau local Wi-Fi** *(recommandé en premier)* | Un téléphone active son **point d'accès** (pas besoin de forfait data), ou on utilise un Wi-Fi existant **même sans internet**. Les applis se trouvent automatiquement (**mDNS**, package `bonsoir`) et se synchronisent en HTTP (`shelf`). | Android **et** iOS. Rapide. Facile à tester. | Il faut qu'une personne active son point d'accès, ce qui vide sa batterie. |
| **B. Nearby Connections** (Android) | Bluetooth + Wi-Fi Direct, sans aucune configuration (package `nearby_connections`) | Totalement automatique | **Android seulement**. Plus délicat en arrière-plan. |
| **C. QR code** (secours) | Un téléphone affiche un QR code avec les dernières modifications, l'autre le scanne | Marche toujours | Manuel, peu de données à la fois |

**Recommandation** : V1 = **A** (le même code marche sur Android et iOS), **C** en secours pour les cas critiques (activer un compte, transmettre un résultat urgent). On ajoute **B** si un test sur place montre que personne ne pense à activer le point d'accès. Tous ces moyens passent par une même interface `PeerTransport`.

### Notifications : générées sur chaque téléphone
Toutes les alertes sont **programmées sur le téléphone** (`flutter_local_notifications`) à partir des données qu'il a en local. Elles **ne passent jamais par un serveur** :
- **Patient non vu** : un compte à rebours repart de zéro à chaque saisie de signes vitaux. Le délai est fixé patient par patient.
- **Date de sortie dépassée** : programmée à la date prévue.
- **Examen urgent** : quand le téléphone du labo **reçoit** la demande, il programme un rappel toutes les 10 min jusqu'à ce que le résultat soit saisi.
- **Résultat disponible** : quand le téléphone du médecin **reçoit** le résultat, il le notifie.
- **Accusé de réception** : le médecin voit « reçu par le labo » ou « pas encore reçu ». S'il n'est pas reçu, il sait qu'il faut se rapprocher du labo ou passer par un QR code.

### Limites à connaître
- **Si aucun téléphone ne se croise, rien ne circule.** Aucun système sans matériel ne règle ça. L'accusé de réception rend ce problème visible.
- **Android coupe les applis en arrière-plan.** Pour synchroniser écran éteint, il faut un *service de premier plan* (une notification « Lopitalo synchronise » reste affichée). **iOS ne permet pas** de synchroniser en arrière-plan : seulement quand l'appli est ouverte.
- **Rappels toutes les 10 min** : il faut l'autorisation d'alarmes exactes sur Android 12+ (`SCHEDULE_EXACT_ALARM`). Certaines marques (Tecno, Infinix, Xiaomi…) tuent les applis en arrière-plan : il faudra un guide de réglage.
- **Données par téléphone** : un service avec 62 lits, c'est quelques Mo par an. Ça tient sans problème.

### Connexion et sécurité hors ligne (minimum même en V1)
- **Création d'un compte hors ligne** : le MD ou le MCS crée le compte sur son téléphone. La création circule comme n'importe quelle donnée. Le nouvel utilisateur se synchronise une première fois (réseau local, QR ou internet), puis se connecte et **change son mot de passe**.
- **Connexion hors ligne** : le mot de passe est vérifié contre une empreinte stockée en local (Argon2/bcrypt). Ensuite, l'appli se déverrouille avec le **verrou du téléphone** (code, schéma, empreinte ou visage) : pas de PIN propre à l'appli. Voir [securite.md](securite.md) §4.4.
- **Base de données chiffrée** sur le téléphone (SQLite3MultipleCiphers via `sqlite3` version 3, clé rangée dans `flutter_secure_storage`). Un téléphone perdu ne doit pas exposer de données de patients.
- **Échanges entre téléphones authentifiés** avec une **clé propre à l'établissement**, remise à l'activation du compte. Un téléphone étranger branché sur le point d'accès ne peut rien lire.
- **Permissions vérifiées à la réception** : un téléphone refuse une modification qui ne respecte pas les rôles (par exemple un résultat d'examen saisi par quelqu'un qui n'est pas laborantin). Le serveur refait la même vérification.

## 4. Utiliser Supabase sans en dépendre

```
Présentation (Bloc)  →  Domain (entités, use cases, interfaces de repository)
                              ↑
Data : repositories  →  base locale (drift/SQLite)   ← seule source de vérité pour l'appli
                              ↑
Sync : SyncEngine  →  journal + vecteurs de versions
         ├── PeerTransport   (réseau local / Nearby / QR)
         └── RemoteGateway   (interface)
               ├── SupabaseGateway    ← prototype
               └── HttpGateway        ← notre backend plus tard
```

Règles :
1. **Les repositories ne parlent jamais à Supabase.** Ils parlent seulement à la base locale. Le package `supabase_flutter` n'est importé **que** dans `SupabaseGateway` (et dans l'authentification en ligne, derrière l'interface `AuthGateway`).
2. **Le serveur stocke le journal et ne contient aucune logique métier.** Supabase garde une table `ops` (le journal) et des vues lisibles des données. **Pas d'Edge Functions ni de logique dans des triggers.** Notre futur backend n'aura donc qu'à proposer `POST /sync` (envoyer et recevoir le journal).
3. **Le format de synchro est à nous et il est versionné** (JSON). Ni PowerSync, ni ElectricSQL, ni Realtime : aucun ne gère la synchro entre téléphones, et ils nous lieraient au fournisseur.
4. **Le code de synchro est en Dart pur**, dans un package séparé (`packages/lopitalo_sync`). Plus tard, le même code pourra tourner dans un backend Dart (`shelf` / `dart_frog` / Serverpod), et il tourne déjà sur les téléphones pour les échanges entre eux.
5. **Migrations SQL en fichiers classiques** (Postgres standard). Les règles RLS servent de filet de sécurité, pas à porter la logique métier.

## 5. État du projet Flutter initialisé

| Constat | Gravité | Détail |
|---|---|---|
| **Le projet ne compile pas** | 🔴 | `lib/core/routes/app_router.dart` : il manque `import 'package:flutter/material.dart';` (`GlobalKey` et `NavigatorState` sont inconnus) |
| `main.dart` et `test/widget_test.dart` | 🟡 | Ce sont encore la démo « compteur » de Flutter. Rien n'est branché : pas de `initDi`, pas de `AppRouter`, pas de `BlocScope`, pas de `MyBlocObserver`. |
| `package:bloc` importé sans être déclaré | 🟡 | `bloc_observer.dart` l'utilise, mais il n'est pas dans le `pubspec.yaml` : il n'arrive que par `flutter_bloc`. |
| 76 alertes `flutter analyze` | 🟢 | Viennent surtout de `AppDimens` : des constantes en MAJUSCULES qui ne servent pas à ce projet (`heightMarketStatisticsChart`, `modalHeightDetailRecruiter`…). À vider. |
| Fautes de frappe dans les noms générés | 🟢 | `constatns.dart`, `exeptions.dart`, `app_diemens.dart`, `UknownExeption`, `CasheFailure`, `Otpfailure`. À corriger **avant** que le reste du code les utilise. |
| Paramètre générique `Type` dans `UseCase<Type, Params>` | 🟢 | Il masque le type Dart `Type`. Le renommer `T`. |
| Conventions différentes de la doc de `clean_structure` | ℹ️ | Le projet utilise `screens/` et `data_sources/local_datasource/` au lieu de `pages/` et `datasources/`. **Il faut figer la convention dans AGENTS.md.** |
| Plateformes `linux/ macos/ windows/ web/` | ℹ️ | Ne servent pas à la V1. Garder `web/` seulement s'il y a un tableau de bord de la direction. |
| Identifiant de l'appli | ✅ | `com.youngsolver.lopitalo` sur Android et iOS |
| `dartz` | ℹ️ | N'est plus maintenu depuis 2022. Il marche, mais `fpdart` est l'équivalent maintenu. |

**Packages à ajouter quand on commencera à coder** : `drift` + `sqlite3` (version 3, chiffrement SQLite3MultipleCiphers ; `sqlcipher_flutter_libs` est abandonné), `flutter_secure_storage`, `local_auth`, `supabase_flutter` (dans le gateway seulement), `flutter_local_notifications`, `flutter_foreground_task`, `connectivity_plus`, `bonsoir`, `shelf`, `fl_chart`, `uuid`, `mobile_scanner` + `qr_flutter`.

## 6. Features prévues (`lib/features/`)

| Feature | Rôle |
|---|---|
| `auth` | Activation, connexion en ligne et hors ligne, déverrouillage par le verrou du téléphone, session |
| `users` | Comptes, rôles, rattachement aux services (MD/MCS) |
| `ward` | Services, salles, lits, plan des lits, indicateurs |
| `patients` | Admission, fiche, transmissions, priorité, sortie prévue, archives |
| `vitals` | Relevés de signes vitaux et de glycémie, courbes |
| `lab` | Demandes, urgence, file du labo, résultats |
| `alerts` | Règles d'alarme par patient, programmation des notifications locales |
| `audit` | Historique des modifications (lu dans le journal) |
| `sync` *(transverse, dans `core/` ou en package)* | Journal, HLC, moteur de synchro, transports pair à pair, gateway distant, écran d'état de la synchro |

## 7. Plan jusqu'au 14 janvier (environ 5 semaines)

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

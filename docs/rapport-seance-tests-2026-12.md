# Rapport de la séance de tests — 16 et 17 décembre 2026

Ce document résume la séance de reprise, de tests et de corrections menée avec
Claude Code. Il dit ce qui a été testé, ce qui a été corrigé, les fichiers
touchés, ce qui a changé sur le serveur, et ce qui reste à faire. Les détails
techniques de chaque décision sont dans les documents de `docs/` cités.

Toutes les données utilisées pendant les tests sont **fictives** (établissement
« Hospital Essai Deux », comptes « Testeur … », patients « Patient Unfictif »,
« Malade Horsligne », « Cas Nouveau »).

## 1. Déroulement

1. Lecture du code et de la documentation, vérification de l'accès au projet
   Supabase de production (en lecture).
2. Refonte de la connexion et des invitations, à la demande du propriétaire.
3. Ajout de la section « À propos » sur la sécurité.
4. Campagne de tests sur émulateur, rôle par rôle : chaque bug trouvé est
   corrigé, couvert par un test automatique, puis revérifié sur l'émulateur.
5. Test du travail hors ligne et du transfert entre deux téléphones sans
   internet.
6. Vérifications finales, documentation, nettoyage.
7. Application d'une règle serveur en production, après sauvegarde et accord.

## 2. Environnement de test

- **Serveur** : un Supabase local (« lopitalo-essai », dans Docker), avec les
  migrations du dépôt. Le serveur de production n'a reçu **aucune donnée de
  test**.
- **Téléphones** : deux émulateurs Android créés pour la séance
  (`lopitalo_essai`, `lopitalo_essai2`), supprimés à la fin. L'émulateur
  personnel du propriétaire n'a pas été utilisé pour les tests.
- **Application** : version « profile » compilée pour l'émulateur, pointant sur
  le serveur local.
- **Pilotage** : lecture de l'écran par l'arbre d'accessibilité Android
  (`uiautomator`), car les captures d'écran sont bloquées par l'application.
  Ce blocage a été volontairement conservé.

## 3. Ce qui a été testé sur l'émulateur

| Rôle | Parcours vérifiés |
|---|---|
| **Créatrice** (administratrice) | Connexion par e-mail sur un téléphone vierge (tout est récupéré), mauvais mot de passe refusé, session conservée (accueil du téléphone, fermeture par Android, arrêt forcé), déconnexion puis reconnexion hors ligne, personnel (suspension, réactivation, nouveau code publié en ligne), lit mis hors service puis remis, transfert d'un patient vers un lit libre, sortie d'un patient. |
| **Médecin** | Admission, admission avec un autre dossier ouvert (le bon dossier s'affiche), note, demande d'examen, constantes rattachées au bon patient (vérifié en base), changement de lit, sortie, archives, transmissions, modifications faites hors ligne puis envoyées. |
| **Infirmière** | Activation, pas de bouton d'admission, constantes et note hors ligne envoyées seules au retour du réseau, verrouillage et déverrouillage, session conservée, déconnexion et reconnexion hors ligne, réactivation sur un **nouveau téléphone** avec un nouveau code. |
| **Laboratoire** | Activation (message clair hors ligne), file d'attente, « échantillon reçu », saisie du résultat, résultat arrivé chez le médecin, session conservée. |
| **Direction** | Activation, dossiers en lecture seule, personnel, suspension, historique, rôles, page de synchronisation, session conservée. |

**Hors ligne et transfert entre téléphones** : serveur éteint, l'administratrice
change un patient de lit et l'infirmière saisit des constantes. Les deux
modifications passent d'un téléphone à l'autre par Wi-Fi, dans les deux sens,
puis par l'échange automatique toutes les 30 secondes.

**Non testé sur l'émulateur** : le scan d'un QR à la caméra (il faudrait des
captures d'écran). Le découpage et la lecture des QR sont couverts par les tests
automatiques.

## 4. Bugs trouvés et corrigés

### Graves

| Bug | Cause | Correction |
|---|---|---|
| **Constantes perdues pendant la saisie** | Une synchronisation, un échange local ou le retour dans l'application relisaient les données et vidaient la saisie en cours. L'écran montrait encore les chiffres ; l'enregistrement les perdait, ou était refusé. | `VitalsBloc` garde la saisie à la relecture et ne l'oublie qu'après l'enregistrement ou à la fermeture du formulaire (`VitalsEntryDiscarded`). |
| **Tout l'envoi bloqué par une seule modification refusée** | Le serveur refuse un lot entier dès qu'une opération est refusée. Un examen demandé avec un nom nouveau était refusé, et bloquait tout ce qui suivait. | Le lot refusé est coupé jusqu'à isoler l'opération refusée ; le reste part. Règle serveur ajoutée (section 6). |
| **Note ou examen dans le mauvais dossier** | Juste après une admission, l'écran pouvait encore viser le patient précédent. | Le bon dossier est relu avant toute écriture (patients : datasource, repository, use cases, bloc). |
| **Résultats du laboratoire refusés par le serveur** | Une demande sans laboratoire désigné était visible du laboratoire, mais le serveur refusait le résultat. | Laboratoire désigné automatiquement quand il n'y en a qu'un ; règle serveur pour les autres cas. |
| **Inscription d'un établissement inutilisable** | L'ancienne version recréait l'établissement sur le téléphone avec d'autres identifiants que le serveur : synchronisation et invitations refusées. | Le téléphone télécharge la copie du serveur avec les mêmes identifiants (`OwnerCopyInstaller`, `EstablishmentContentWriter`). |
| **Déconnexion au retour dans l'application** | Une lecture ratée du stockage sécurisé était prise pour une absence de session. | La session reste ouverte ; une erreur temporaire n'efface plus les clés. |
| **Démarrage bloqué par la base locale** | Ouverture de la base chiffrée fragile au démarrage. | `connection_native.dart`, `database_manager.dart`, avec test. |

### Moyens

| Bug | Correction |
|---|---|
| « Y transférer un patient » déplaçait le dernier dossier ouvert, parfois un patient sorti. | On choisit d'abord le patient (`TransferPatientSheet`). |
| Saisies encore possibles sur un patient sorti (constantes, examens, notes, tâches, changement de lit). | Refusées dans les datasources : « Ce patient n'est plus hospitalisé. » |
| Après une sortie, la fiche affichait un autre patient. | La fiche reste celle du patient sorti, en lecture. |
| Suspendre puis réactiver quelqu'un lui retirait l'accès. | La réactivation se fonde sur `activated_at`. |
| Valeurs de constantes impossibles acceptées. | Refusées (`VitalLimits`). |
| « Marquer reçu » visible sans le droit du laboratoire. | Affiché seulement avec `AppAction.enterLabResult`. |
| Deux téléphones activés par internet ne pouvaient pas échanger sans QR. | Accord sur la clé de partage entre téléphones connus (`KeyAgreement`). |
| Un refus dans un échange local bloquait tout le lot ; longs journaux. | Refus isolés, lots de 2 Mio (`journal_store.dart`, `local_sync_engine.dart`). |
| Attente jusqu'à 320 s avant un nouvel essai sans réseau. | Limitée à 60 s. |
| « Chercher à proximité » sur un téléphone neuf ne menait nulle part. | Choix retiré : sur un téléphone neuf, il faut le QR ou un code d'invitation. |

### Textes et affichage

Accords au féminin dans l'historique, pluriels (`counted`), compteur d'alertes de
la direction limité aux patients hospitalisés, « · 2 à traiter » avec un service
vide, fausse promesse sur plusieurs établissements, séparateur en trop, nom de
la plateforme des appareils (`device_platform.dart`).

## 5. Nouveautés demandées

- **Connexion en deux étapes** : code de l'établissement (5 caractères), puis
  `NOM POSTNOM PRENOM` et mot de passe ; le créateur se connecte par e-mail.
  Voir `docs/features/auth.md` et `docs/securite.md`.
- **Rester connecté** après avoir quitté l'application.
- **Section « À propos »** (Paramètres) : la sécurité expliquée simplement, avec
  animations. Voir `docs/features/settings.md`.

## 6. Serveur de production

- **Lecture seule** pendant la séance, sauf l'opération ci-dessous.
- **17 décembre 2026, avec l'accord du propriétaire** : migration
  `supabase/migrations/20261217055553_sync_free_exam_request.sql`.
  - Avant : sauvegarde exacte des trois fonctions touchées dans
    `supabase/sauvegardes/20261217_fonctions_sync_avant_examens_libres.sql`
    (vérifiée par empreinte MD5).
  - Effet : un nom d'examen libre peut être créé avec le droit de demander un
    examen ; tout le laboratoire peut répondre à une demande sans laboratoire
    désigné.
  - Contrôle après coup : en retirant la ligne ajoutée, chaque fonction est
    identique à la sauvegarde ; droits d'exécution inchangés ; aucune nouvelle
    alerte de sécurité. **Aucune table ni aucune donnée modifiée.**
- **Établissements inscrits avec l'ancienne version** : deux, créés le 14
  décembre, sans aucune donnée sur le serveur. Pour les débloquer : nouvelle
  version, effacer les données de l'application, reconnexion du créateur par
  e-mail. Ce qui n'existait que sur ces téléphones est perdu.

## 7. Fichiers touchés

### Fichiers existants de `lib/core/` (modifiés pour les corrections)

`database/connection/connection_native.dart`, `database/database_manager.dart`,
`di/service_locator.dart`, `routes/app_routes.dart`, `routes/main_routes.dart`,
`security/secret_store.dart`, `themes/app_diemens.dart`,
`widgets/buttons/add_link.dart`, `widgets/data/bed_chips.dart`,
`widgets/forms/app_input.dart`, `widgets/forms/otp_field.dart`.

### Nouveaux fichiers

- `lib/core/access/establishment_code.dart`, `lib/core/access/login_name.dart`
- `lib/core/clinical/counted.dart`, `lib/core/extensions/device_platform.dart`
- `lib/core/database/services/owner_copy_installer.dart`
- `lib/core/widgets/illustrations/ill_security.dart`
- `lib/features/auth/domain/usecases/check_establishment_code.dart`
- `lib/features/auth/presentation/widgets/login_staff_step.dart`
- `lib/features/auth/data/data_sources/local_datasource/owner_copy_installer_impl.dart`
- `lib/features/establishment/data/data_sources/local_datasource/establishment_content_writer.dart`
- `lib/features/settings/domain/entities/security_advice.dart`
- `lib/features/settings/presentation/screens/settings_about_screen.dart`,
  `widgets/about_content.dart`, `widgets/security_demo.dart`
- `lib/features/sync/data/local_engine/key_agreement.dart`
- `lib/features/vitals/domain/entities/vital_limits.dart`
- `lib/features/ward/presentation/widgets/transfer_patient_sheet.dart`
- `supabase/migrations/20261217055553_sync_free_exam_request.sql`
- `supabase/sauvegardes/20261217_fonctions_sync_avant_examens_libres.sql`
- `supabase/propositions/free_exam_request.sql` (proposition, désormais
  appliquée ; peut être supprimée)

### Features modifiées

`alerts`, `audit`, `auth`, `establishment`, `handover`, `home`, `lab`,
`patients`, `settings`, `sync`, `users`, `vitals`, `ward`. Le détail par fichier
se lit dans le commit `3162493` et les suivants.

### Non touchés

`pubspec.yaml` (aucune dépendance ajoutée), `android/`, `ios/`. Les fichiers
générés `pubspec.lock`, `windows/flutter/*` et
`macos/Flutter/GeneratedPluginRegistrant.swift` étaient déjà modifiés avant la
séance.

### Documentation mise à jour

`docs/features/{auth,lab,patients,settings,users,vitals,ward}.md`,
`docs/{activation-personnel,inscription-etablissement,partage-local,securite,synchronisation-backend}.md`.

## 8. Vérifications

- `dart format .` : appliqué.
- `flutter analyze` : aucune erreur ni avertissement (seulement des remarques
  d'information).
- `flutter test` : **752 tests passent**. Tests ajoutés ou complétés pour chaque
  correction (sync, journal local, accord de clé, laboratoire, patients,
  personnel, constantes, lits, historique, base de données, connexion).
- Aucun fichier de `presentation/` ne dépasse 300 lignes.

Remarque : le test `ward_service_search_screen_test.dart` attend la recherche
avec un vrai délai. Il a échoué une fois quand l'analyse tournait en même temps,
puis il est passé à chaque nouvel essai.

## 9. Reste à faire

1. **Signature de publication** : `android/app/build.gradle.kts` signe encore
   la version de publication avec la clé de débogage. Le Play Store la refuse.
2. **Numéro de version** : passer de `1.0.0+10` à `1.0.0+11`.
3. Essai de la version finale sur un **vrai téléphone**, branché sur le serveur
   de production, et scan d'un QR à la caméra.
4. Play Store : compte d'organisation exigé pour une application médicale, et
   test fermé avant la production.
5. Prévenir le créateur de l'établissement « Vanga » de la manipulation décrite
   en section 6.

### Points connus, non corrigés

- « Changer d'établissement » dans le menu du compte mène à un écran qui ne peut
  pas aboutir sur un téléphone déjà lié à un compte (choix d'interface).
- Un nouveau code d'activation ne révoque pas l'ancien téléphone de la personne.
- Les examens sont marqués urgents par défaut (choix volontaire actuel).
- Un examen demandé pour un patient sorti avant sa sortie reste dans la file du
  laboratoire.
- Seul le créateur peut publier une invitation en ligne.
- Quelques liens font moins de 48 dp de haut.
- Le serveur garde des alertes de sécurité déjà présentes : fonction
  `public.rls_auto_enable()` exécutable sans connexion, protection contre les
  mots de passe divulgués désactivée.
- Il manque au dépôt 9 droits que la production possède ; l'aperçu de
  l'invitation n'affiche pas le postnom (migration serveur nécessaire).

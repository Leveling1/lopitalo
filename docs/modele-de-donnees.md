# Lopitalo — Modèle de données

*Mis à jour le 13 décembre 2026. Ce document décrit toutes les tables de l'application : la base locale (SQLite sur chaque téléphone et chaque navigateur) et la base du serveur (Supabase aujourd'hui, notre backend demain). Il complète [analyse-technique.md](analyse-technique.md) et [architecture-modulaire.md](architecture-modulaire.md).*

> **Statut** : SQLite chiffré et partage local sont implémentés. `AppDatabase` utilise le schéma v2 et déclare 49 tables : 42 hors tables locales et 7 réservées à l’appareil. La synchronisation clinique serveur reste à raccorder. Les migrations serveur et leurs conventions sont décrites dans [supabase/README.md](../supabase/README.md), le protocole local dans [partage-local.md](partage-local.md).

---

## 1. Décisions

| Sujet | Décision |
|---|---|
| Patients | L'application suit **tous les patients**, hospitalisés ou non. Le **patient** est au centre : l'hospitalisation n'est qu'un épisode de son dossier. |
| Données de santé | Signes vitaux, maladies, antécédents, allergies, examens… sont rattachés au **patient**. Le lien vers une visite (`visit_id`) ou un séjour (`admission_id`) est **facultatif**. On retrace ainsi toute la santé du patient. |
| Comptes | Seul le **propriétaire** (celui qui enregistre l'établissement) s'inscrit avec un e-mail et un mot de passe. Il crée ensuite les comptes du personnel. Ces comptes **appartiennent à l'établissement** et ne sont liés ni à un e-mail ni à un numéro de téléphone. La personne active son compte avec le code reçu (le code seul retrouve le compte) (valable 7 jours, à usage unique), puis choisit son mot de passe. Une personne qui travaille dans deux établissements a **deux comptes séparés**. |
| Identifiant de connexion | Personnel : identifiant attribué, préfixé par le code de l’établissement. Propriétaire : adresse e-mail, sans distinction de casse, avec compatibilité des anciens identifiants générés. La garantie globale vient du serveur ; la connexion hors ligne utilise les comptes présents localement. |
| N° de dossier | Un patient créé sur un appareil reçoit un **numéro provisoire**. Le **numéro définitif** est attribué à la synchronisation avec le serveur. |
| Visibilité d'un patient | Le personnel des **unités où le patient a eu une visite ou un séjour**, plus les rôles dont le périmètre est **tout l'établissement**. Le laboratoire ne voit que les examens. |
| Postnom | Champ `middle_name`, courant en RDC. |
| Web | Le code prévoit une base chiffrée, mais `web/sqlite3mc.wasm` manque encore. Le partage local n’est pas disponible ; l’échange serveur du journal reste à raccorder. Un navigateur est représenté comme un appareil dans le modèle. |
| Un appareil, un établissement | Un téléphone ou un navigateur enrôlé appartient à **un seul établissement**. |
| Verrou de l'application | **Le verrou du téléphone** (code, schéma, empreinte ou visage). L'application n'a pas de PIN à elle. Voir [securite.md](securite.md). |
| Données sur l'appareil | Base **chiffrée en entier**, clé gardée dans la puce de sécurité du téléphone, rien ne sort de l'application. Voir [securite.md](securite.md). |

## 2. Règles communes

### Colonnes de toutes les tables synchronisées
Elles ne sont pas répétées dans les tableaux plus bas.

| Colonne | Rôle |
|---|---|
| `id` | UUID créé sur l'appareil. Jamais de compteur auto-incrémenté : deux appareils hors ligne créeraient le même numéro. |
| `establishment_id` | Établissement propriétaire de la ligne |
| `created_at`, `created_by` | Création : quand, par quel compte |
| `updated_at` | Horloge HLC de la dernière modification |
| `updated_by` | Compte de la dernière modification |
| `device_id` | Appareil d'origine de la dernière modification |
| `deleted_at` | Suppression logique. On n'efface jamais vraiment une ligne. |

### Ne jamais mélanger deux établissements
- **Serveur : clés étrangères composées** `(establishment_id, xxx_id)` ; SQLite garde ses clés étrangères désactivées pour tolérer l’arrivée d’enfants avant leurs parents. Les imports et écritures vérifient l’établissement.
- **Contraintes d'unicité avec `establishment_id`** : par exemple, le n° de dossier est unique par établissement.
- **Serveur** : règles RLS par établissement. L'établissement vient du **jeton de l'appareil**, jamais de la requête.
- **Entre téléphones** : échanges authentifiés par une clé propre à l'établissement.
- **Configuration** : la suppression d'une unité, d'une salle ou d'un lit qui a servi est interdite. On l'**archive** (`archived_at`).

### Légende
🔒 = **ajout seul** : on ajoute des lignes, on ne les modifie jamais. Aucun conflit possible entre deux appareils.
Les tables modifiables se fusionnent **champ par champ** via `field_versions` : la valeur la plus récente gagne, les opérations précédentes restent dans le journal. Les marqueurs 🔒 décrivent l’intention du modèle serveur ; côté SQLite, `AppDatabase.appendOnlyTables` contient exactement `bed_assignments`, `vital_readings`, `vital_values`, `care_plans`, `clinical_notes`, `exam_request_events`, `exam_result_values`. `ops` et `record_access_logs` ont leurs chemins d’écriture dédiés.

---

## 3. Les tables

### 3.1 Plateforme (sans `establishment_id`, gérée par Young Solver)
| Table | Contenu | Colonnes principales |
|---|---|---|
| `permissions` | Catalogue des permissions, fixé par le code | `code` (`patient.admit`, `lab.result.write`…), `module`, `label` |
| `establishment_templates` | Modèles d'établissement (`modele-hgr-4-services`…) | `code`, `name`, `version`, `content_json` |

### 3.2 Établissement
| Table | Contenu | Colonnes principales |
|---|---|---|
| `establishments` | L'établissement | `code` (unique sur toute la plateforme, préfixe des identifiants), `name`, `type`, `country`, `city`, `address`, `timezone`, `locale`, `logo_path`, `template_id`, `status`, `owner_account_id` |
| `establishment_settings` | Réglages | `key`, `value_json` (unités, vocabulaire, délais par défaut, réglages de sécurité, voir [securite.md](securite.md) §12) |
| `establishment_modules` | Modules activés | `module_code`, `enabled`, `settings_json` |

Les réglages de garde sont des lignes de `establishment_settings` :

| Clé | Valeur initiale | Rôle |
|---|---:|---|
| `care.day_shift_start_hour` | 6 | Début de la garde de jour |
| `care.night_shift_start_hour` | 18 | Début de la garde de nuit |

Les valeurs JSON sont des heures entières entre 0 et 23, distinctes. `SaveShiftHours` les valide ; les transmissions et l'accueil les lisent via `LocalSessionStore.intSetting`, avec repli à 6 h / 18 h. Ces réglages sont synchronisés via `LocalWriter`.

### 3.3 Organisation
| Table | Contenu | Colonnes principales |
|---|---|---|
| `units` | Arbre des unités : pôle, service, labo, administration | `parent_id`, `kind` (`pole`, `care`, `technical`, `admin`), `name`, `short_name`, `sort_order`, `archived_at` |
| `rooms` | Salles | `unit_id`, `name`, `prefix`, `sort_order`, `archived_at` |
| `beds` | Lits | `room_id`, `label`, `status` (en service / hors service), `sort_order`, `archived_at` |

L'occupation d'un lit n'est pas stockée dans `beds` : elle se lit dans `bed_assignments`.

### 3.4 Accès
| Table | Contenu | Colonnes principales |
|---|---|---|
| `accounts` | Comptes : le propriétaire et le personnel créé par lui | `username` (unique sur toute la plateforme, ex. `HGR-kmbala`), `last_name`, `middle_name` (postnom), `first_name`, `job_title`, `contact_phone` (facultatif, identifiant de connexion proposé en priorité avec le mot de passe ; `username` reste accepté), `email` et `auth_provider_id` (**propriétaire seulement**), `is_owner`, `password_hash`, `activation_code_hash`, `activation_expires_at`, `activation_attempts`, `status` (`pending`, `active`, `disabled`), `activated_at`, `disabled_at` |
| `roles` | Rôles | `name`, `description`, `scope` (`own_units`, `selected_units`, `establishment`), `is_system`, `sort_order` |
| `role_permissions` | Permissions d'un rôle | `role_id`, `permission_code` |
| `account_roles` | Rôles d'un compte | `account_id`, `role_id` |
| `account_units` | Unités de rattachement d'un compte (plusieurs possibles) | `account_id`, `unit_id` |
| `devices` | Téléphones et navigateurs enrôlés | `account_id`, `platform` (`android`, `ios`, `web`), `label`, `public_key`, `token_hash`, `enrolled_at`, `enrolled_by`, `last_sync_at`, `revoked_at` |

`password_hash` est synchronisé dans l'établissement pour permettre la connexion hors ligne sur un nouvel appareil. Au quotidien, l'application se déverrouille avec le **verrou du téléphone** (voir [securite.md](securite.md) §4.4) : aucun PIN n'est stocké.

### 3.5 Paramétrage clinique (diffère d'un établissement à l'autre)
| Table | Contenu | Colonnes principales |
|---|---|---|
| `priority_levels` | Niveaux de priorité | `name`, `tone`, `sort_order`, `default_unseen_delay_min`, `is_default` |
| `admission_statuses` | Statuts d'un séjour (Hospitalisé, Sorti, Transféré, Décédé…) | `label`, `base_state` (`active`, `ended`), `sort_order` |
| `visit_types` | Types de passage (consultation, urgence, contrôle…) | `name`, `sort_order` |
| `vital_parameters` | Paramètres surveillés (TA, pouls, T°, SpO₂, glycémie…) | `code`, `name`, `short_name`, `unit`, `value_type` (`number`, `pair` pour la TA, `scale`, `text`), `decimals`, `show_chart`, `sort_order`, `archived_at` |
| `vital_normal_ranges` | Valeurs normales par âge et par sexe | `parameter_id`, `sex`, `age_min_days`, `age_max_days`, `normal_low`, `normal_high`, `critical_low`, `critical_high` |
| `exam_types` | Catalogue des examens | `name`, `code`, `performing_unit_id`, `result_kind` (`text`, `numeric`, `choice`, `panel`), `urgent_reminder_min`, `sort_order`, `archived_at` |
| `exam_parameters` | Lignes d'un examen (ex. les valeurs d'une NFS) | `exam_type_id`, `name`, `unit`, `value_type`, `choices_json`, `normal_low`, `normal_high`, `vital_parameter_id` (une glycémie du labo alimente la même courbe que celle du service), `sort_order` |
| `alert_rules` | Réglage de chaque type d'alerte | `alert_type`, `enabled`, `delay_min`, `repeat_min`, `recipient_kind` (`responsible`, `unit_team`, `role`), `recipient_role_id` |
| `custom_fields` | Champs en plus du dossier | `unit_id` (vide = tout l'établissement), `target` (`patient`, `visit`, `admission`), `key`, `label`, `field_type`, `required`, `options_json`, `sort_order` |

Le modèle `ClinicalDefaults.vitals` initialise `sort_order` dans cet ordre : **température, pouls, tension, SpO₂, fréquence respiratoire, glycémie, douleur, poids, diurèse**. Les paramètres numériques et la tension ont `show_chart: true` ; la douleur a `false`. La diurèse est exprimée en mL/h, sans plage normale prédéfinie. Les catalogues existants sont complétés à l’ouverture des constantes si ce code n’existe pas ; les paramètres archivés ou supprimés restent désactivés. Un paramètre numérique mesuré reste consultable en courbe et dans l’historique même si son ancien réglage `show_chart` vaut `false`. C'est un catalogue de départ, pas une liste imposée à tous les établissements.

### 3.6 Patients et santé
Toutes les données de santé sont rattachées au **patient**. `visit_id` et `admission_id` sont **facultatifs** : ils disent dans quel cadre la donnée a été prise.

| Table | Contenu | Colonnes principales |
|---|---|---|
| `patients` | Identité, avec ou sans hospitalisation | `provisional_number`, `file_number`, `file_number_assigned_at`, `last_name`, `middle_name`, `first_name`, `sex`, `birth_date`, `birth_date_estimated`, `phone`, `address`, `contact_name`, `contact_phone`, `contact_relation`, `blood_group`, `status` (`active`, `deceased`, `archived`), `deceased_at`, `merged_into_id` (doublons fusionnés) |
| `visits` | Passage sans hospitalisation (consultation, urgence, suivi) | `patient_id`, `unit_id`, `visit_type_id`, `reason`, `complaints`, `examination_notes`, `seen_by`, `started_at`, `ended_at`, `outcome` (retour à domicile, hospitalisé, référé), `admission_id` |
| `admissions` | Séjour hospitalier | `patient_id`, `unit_id`, `visit_id`, `admitted_at`, `admitted_by`, `responsible_account_id`, `reason`, `complaints`, `intervention`, `priority_level_id`, `unseen_delay_min`, `planned_discharge_at`, `status_id`, `discharged_at`, `discharged_by`, `discharge_summary` |
| `bed_assignments` 🔒 | Historique des lits d'un séjour (transferts compris) | `admission_id`, `bed_id`, `started_at`, `ended_at`, `assigned_by` |
| `diagnoses` | Maladies détectées | `patient_id`, `visit_id`, `admission_id`, `label`, `icd10_code`, `certainty` (`suspected`, `confirmed`), `is_primary`, `status` (`active`, `resolved`, `chronic`), `diagnosed_at`, `diagnosed_by`, `resolved_at`, `notes` |
| `medical_history` | Antécédents | `patient_id`, `category` (médical, chirurgical, obstétrical, familial, mode de vie), `label`, `details`, `since_year` |
| `allergies` | Allergies | `patient_id`, `substance`, `reaction`, `severity` |
| `vital_readings` 🔒 | Un relevé : qui, quand | `patient_id`, `visit_id`, `admission_id`, `taken_at`, `taken_by`, `note` |
| `vital_values` 🔒 | Les valeurs d'un relevé | `reading_id`, `parameter_id`, `value_num`, `value_num2` (diastolique), `value_text`, `flag` (`normal`, `low`, `high`, `critical`) |
| `care_plans` 🔒 | Conduite à tenir et surveillance. La dernière ligne est la version en vigueur, les précédentes restent visibles. | `patient_id`, `admission_id`, `visit_id`, `kind` (`care_plan`, `monitoring`), `content`, `written_at` |
| `clinical_notes` 🔒 | Transmissions, notes infirmières, observations | `patient_id`, `admission_id`, `unit_id`, `kind`, `content`, `written_at` |
| `custom_field_values` | Valeurs des champs en plus | `field_id`, `target_id`, `value` |

#### N° de dossier provisoire
1. À la création, l'appareil donne un `provisional_number` unique : il contient un code court de l'appareil et un compteur local (ex. `P-A3-0042`). `file_number` reste vide.
2. À la synchronisation, le **serveur** attribue le `file_number` définitif (séquence par établissement) et remplit `file_number_assigned_at`. Cette attribution circule ensuite comme n'importe quelle modification.
3. Tant que le numéro définitif n'est pas attribué, l'application affiche le numéro provisoire, marqué comme tel. Le numéro provisoire reste enregistré et permet toujours de retrouver le patient.
4. Contraintes : `(establishment_id, provisional_number)` unique ; `(establishment_id, file_number)` unique quand il est rempli.

> C'est la seule règle que le serveur applique lui-même. Notre futur backend devra faire la même chose dans `POST /sync`.

### 3.7 Laboratoire
| Table | Contenu | Colonnes principales |
|---|---|---|
| `exam_requests` | Demande d'examen | `patient_id`, `visit_id`, `admission_id`, `exam_type_id`, `requesting_unit_id`, `performing_unit_id`, `requested_by`, `requested_at`, `is_urgent`, `clinical_info`, `current_status` (copie pour une lecture rapide, déduite des étapes) |
| `exam_request_events` 🔒 | Étapes : demandé, **reçu sur un appareil du labo** (accusé de réception), pris en charge, prélevé, résultat saisi, annulé | `request_id`, `event`, `at`, `by_account_id`, `device_id`, `note` |
| `exam_results` | Résultat | `request_id`, `patient_id`, `entered_by`, `entered_at`, `conclusion`, `is_abnormal` |
| `exam_result_values` 🔒 | Valeurs du résultat | `result_id`, `exam_parameter_id`, `value_num`, `value_text`, `flag` |

### 3.8 Alertes
| Table | Contenu | Colonnes principales |
|---|---|---|
| `reminders` | Alarmes programmées à la main sur un patient | `patient_id`, `admission_id`, `title`, `due_at`, `repeat_min`, `recipient_kind`, `recipient_account_id`, `recipient_role_id`, `done_at`, `done_by` |

Les autres alertes se calculent à partir des données, sans table à elles :

| Alerte | Calculée à partir de |
|---|---|
| Patient non vu | Délai du séjour ou de sa priorité ; dernière visite « vu » ou dernier relevé, sinon date d’admission |
| Sortie dépassée | `admissions.planned_discharge_at` |
| Examen urgent | `exam_requests.is_urgent`, statut `requested` ou `delivered` : le centre affiche les demandes urgentes non reçues |
| Résultat disponible | `exam_results.entered_at` dans les dernières 24 h, pour les patients du service |

### 3.9 Synchronisation et historique
| Table | Contenu | Colonnes principales |
|---|---|---|
| `ops` 🔒 | Journal de toutes les modifications. Sert aussi d'**historique** (« qui a modifié quoi, et quand »). | `id`, `establishment_id`, `hlc`, `device_id`, `account_id`, `table_name`, `row_id`, `action` (`insert`, `update`, `delete`), `changes_json`, `schema_version`, `signature` (signature de l'appareil), `server_received_at` |
| `record_access_logs` 🔒 | Ouvertures de dossier : **qui a ouvert quel dossier**, quand, depuis quel appareil. Voir [securite.md](securite.md) §11.2. | `patient_id`, `visit_id`, `admission_id`, `account_id`, `device_id`, `opened_at`, `context` (`file`, `vitals`, `lab_results`, `notes`, `history`, `export`, `print`), `signature` |

### 3.10 Sur l'appareil seulement (jamais synchronisées)
| Table | Contenu |
|---|---|
| `local_session` | Compte connecté, établissement, appareil, fin du déverrouillage, `text_size` (préférence de taille du texte propre à cet appareil) |
| `local_credentials` | Erreurs de mot de passe à la suite, date de la dernière connexion complète (mot de passe), date de la dernière synchro réussie. La clé de la base n'est **pas** ici : elle est dans la puce de sécurité (voir [securite.md](securite.md) §7.2). |
| `sync_state` | Vecteur de versions : jusqu'où on en est pour chaque appareil d'origine |
| `sync_peers` | Appareils croisés, date du dernier échange, moyen utilisé |
| `scheduled_notifications` | Structure prévue pour les alarmes système ; aucun ordonnanceur Android/iOS n’est encore raccordé |
| `field_versions` | Version HLC gagnante de chaque champ : `table_name`, `row_id`, `field`, `hlc` ; clé primaire composée des trois premiers champs |
| `notifications` | État local des alertes et préférences de l’appareil : `id`, `account_id`, `type`, `patient_id`, `ref_table`, `ref_id`, `title`, `body`, `created_at`, `read_at` |

`field_versions` n’est pas échangée comme une table métier ; la copie initiale d’enrôlement transmet toutefois les versions avec les données et le journal. `LocalWriter` met à jour les HLC en même temps que la ligne et l'opération signée ; le moteur compare les HLC à la réception pour ne remplacer que les champs plus récents. Les opérations rejetées ne font pas avancer ces versions. La revue de synchronisation y conserve aussi des références locales `__sync_review__:<champ>` ; elles ne sont ni des colonnes métier ni des opérations à transmettre.

Les alertes calculées n'ont pas de table persistante propre. `notifications` conserve seulement :

- `alert_handled` : alerte traitée par ce compte sur ce téléphone ; `ref_id` identifie l'alerte calculée et `read_at` date le traitement ;
- `alert_snoozed` : alerte masquée jusqu'à la date de reprise conservée dans `read_at` ;
- `device_alert_setting` : préférences `vibrate` et `sound_in_silent` de l'appareil, indépendantes du compte, activées par défaut, valeur booléenne textuelle dans `body`.

Ces lignes sont écrites directement en local, sans opération dans `ops`, et ne se synchronisent jamais. Les rappels métier, eux, sont stockés dans `reminders` et synchronisés. `CareTaskStore` crée leur prochaine occurrence à la coche (voir [analyse-technique.md](analyse-technique.md)).

## 4. Sécurité

Toute la sécurité (comptes, rôles, appareils, chiffrement de la base, captures d'écran, échanges, serveur, traçabilité) est décrite dans [securite.md](securite.md).

Ce qu'elle ajoute au modèle de données :
- les réglages `security.*` de `establishment_settings` (§12 de securite.md) ;
- `local_credentials` sur l'appareil ;
- `devices.public_key`, `devices.token_hash` et `devices.revoked_at` ;
- la signature de chaque modification du journal `ops` par l'appareil qui l'a faite ;
- la table `record_access_logs` (qui a ouvert quel dossier).

## 5. Récapitulatif

| Groupe | Tables |
|---|---:|
| Plateforme | 2 |
| Établissement | 3 |
| Organisation | 3 |
| Accès | 6 |
| Paramétrage clinique | 9 |
| Patients et santé | 12 |
| Laboratoire | 4 |
| Alertes | 1 |
| Synchronisation et historique | 2 |
| **Synchronisées** | **42** |
| Sur l’appareil seulement | 7 |
| **Total** | **49** |

Les tables de plateforme, `ops` et `record_access_logs` n'utilisent pas toutes les colonnes communes du §2. En local, les clés étrangères ne sont pas imposées, car un enfant peut arriver avant son parent ; `LocalWriter` et les contrôles d'import assurent l'isolation. Les contraintes composées décrites dans ce document concernent le serveur.

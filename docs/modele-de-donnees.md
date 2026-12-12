# Lopitalo — Modèle de données

*12 décembre 2026. Ce document décrit toutes les tables de l'application : la base locale (SQLite sur chaque téléphone et chaque navigateur) et la base du serveur (Supabase aujourd'hui, notre backend demain). Il complète [analyse-technique.md](analyse-technique.md) et [architecture-modulaire.md](architecture-modulaire.md).*

> **Statut** : à valider. Rien n'est encore implémenté.

---

## 1. Décisions

| Sujet | Décision |
|---|---|
| Patients | L'application suit **tous les patients**, hospitalisés ou non. Le **patient** est au centre : l'hospitalisation n'est qu'un épisode de son dossier. |
| Données de santé | Signes vitaux, maladies, antécédents, allergies, examens… sont rattachés au **patient**. Le lien vers une visite (`visit_id`) ou un séjour (`admission_id`) est **facultatif**. On retrace ainsi toute la santé du patient. |
| Comptes | Seul le **propriétaire** (celui qui enregistre l'établissement) s'inscrit avec un e-mail et un mot de passe. Il crée ensuite les comptes du personnel. Ces comptes **appartiennent à l'établissement** et ne sont liés ni à un e-mail ni à un numéro de téléphone. La personne se connecte avec l'identifiant et le mot de passe provisoire reçus, puis change son mot de passe. Une personne qui travaille dans deux établissements a **deux comptes séparés**. |
| Identifiant de connexion | Unique sur toute la plateforme, préfixé par le code de l'établissement (ex. `HGR-kmbala`). Un seul champ à remplir, et l'application sait tout de suite de quel établissement il s'agit. |
| N° de dossier | Un patient créé sur un appareil reçoit un **numéro provisoire**. Le **numéro définitif** est attribué à la synchronisation avec le serveur. |
| Visibilité d'un patient | Le personnel des **unités où le patient a eu une visite ou un séjour**, plus les rôles dont le périmètre est **tout l'établissement**. Le laboratoire ne voit que les examens. |
| Postnom | Champ `middle_name`, courant en RDC. |
| Web | L'application marche aussi dans un navigateur, avec sa propre base locale. Un navigateur ne peut pas échanger avec les téléphones du réseau local : **sur le web, la synchronisation passe uniquement par le serveur**. Pour le journal, un navigateur est un appareil comme un autre. |
| Un appareil, un établissement | Un téléphone ou un navigateur enrôlé appartient à **un seul établissement**. |
| Verrou de l'application | **Le verrou du téléphone** (code, schéma, empreinte ou visage). L'application n'a pas de PIN à elle. Voir le §4. |
| Données sur l'appareil | Base **chiffrée en entier**, clé gardée dans la puce de sécurité du téléphone, rien ne sort de l'application. Voir le §4. |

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
- **Clés étrangères composées** `(establishment_id, xxx_id)` : un patient de l'hôpital A ne peut pas être lié à un lit de l'hôpital B.
- **Contraintes d'unicité avec `establishment_id`** : par exemple, le n° de dossier est unique par établissement.
- **Serveur** : règles RLS par établissement. L'établissement vient du **jeton de l'appareil**, jamais de la requête.
- **Entre téléphones** : échanges authentifiés par une clé propre à l'établissement.
- **Configuration** : la suppression d'une unité, d'une salle ou d'un lit qui a servi est interdite. On l'**archive** (`archived_at`).

### Légende
🔒 = **ajout seul** : on ajoute des lignes, on ne les modifie jamais. Aucun conflit possible entre deux appareils.
Les autres tables se fusionnent **champ par champ** : la valeur la plus récente gagne, l'ancienne reste dans le journal.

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
| `establishment_settings` | Réglages | `key`, `value_json` (unités, vocabulaire, délais par défaut, réglages de sécurité du §4.6) |
| `establishment_modules` | Modules activés | `module_code`, `enabled`, `settings_json` |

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
| `accounts` | Comptes : le propriétaire et le personnel créé par lui | `username` (unique sur toute la plateforme, ex. `HGR-kmbala`), `last_name`, `middle_name` (postnom), `first_name`, `job_title`, `contact_phone` (facultatif, ne sert pas à se connecter), `email` et `auth_provider_id` (**propriétaire seulement**), `is_owner`, `password_hash`, `must_change_password`, `status` (`pending`, `active`, `disabled`), `activated_at`, `disabled_at` |
| `roles` | Rôles | `name`, `description`, `scope` (`own_units`, `selected_units`, `establishment`), `is_system`, `sort_order` |
| `role_permissions` | Permissions d'un rôle | `role_id`, `permission_code` |
| `account_roles` | Rôles d'un compte | `account_id`, `role_id` |
| `account_units` | Unités de rattachement d'un compte (plusieurs possibles) | `account_id`, `unit_id` |
| `devices` | Téléphones et navigateurs enrôlés | `account_id`, `platform` (`android`, `ios`, `web`), `label`, `public_key`, `token_hash`, `enrolled_at`, `enrolled_by`, `last_sync_at`, `revoked_at` |

`password_hash` est synchronisé dans l'établissement pour permettre la connexion hors ligne sur un nouvel appareil. Au quotidien, l'application se déverrouille avec le **verrou du téléphone** (voir §4.3) : aucun PIN n'est stocké.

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
| Patient non vu | `admissions.unseen_delay_min` (sinon le délai du niveau de priorité) et le dernier `vital_readings` |
| Sortie dépassée | `admissions.planned_discharge_at` |
| Examen urgent | `exam_requests.is_urgent`, sans `exam_results`, et `exam_types.urgent_reminder_min` |
| Résultat disponible | `exam_results` |

### 3.9 Synchronisation et historique
| Table | Contenu | Colonnes principales |
|---|---|---|
| `ops` 🔒 | Journal de toutes les modifications. Sert aussi d'**historique** (« qui a modifié quoi, et quand »). | `id`, `establishment_id`, `hlc`, `device_id`, `account_id`, `table_name`, `row_id`, `action` (`insert`, `update`, `delete`), `changes_json`, `schema_version`, `server_received_at` |

### 3.10 Sur l'appareil seulement (jamais synchronisées)
| Table | Contenu |
|---|---|
| `local_session` | Compte connecté, établissement, appareil, fin du déverrouillage |
| `local_credentials` | Erreurs de mot de passe à la suite, date de la dernière connexion complète (mot de passe), date de la dernière synchro réussie. La clé de la base n'est **pas** ici : elle est dans la puce de sécurité (§4.2). |
| `sync_state` | Vecteur de versions : jusqu'où on en est pour chaque appareil d'origine |
| `sync_peers` | Appareils croisés, date du dernier échange, moyen utilisé |
| `scheduled_notifications` | Alarmes programmées dans le système (Android, iOS) |
| `notifications` | Boîte de notifications du compte : `type`, `patient_id`, `ref_table`, `ref_id`, `title`, `body`, `created_at`, `read_at` |

## 4. Sécurité des données sur l'appareil

**But** : un téléphone volé ou une base copiée ne donne **aucune donnée lisible**, et l'application elle-même ne laisse rien fuir.
Rien n'est impossible à 100 % sur un téléphone piraté (rooté ou jailbreaké) : on rend l'attaque inutile dans tous les cas courants.

### 4.1 Toute la base est chiffrée
- La base locale est chiffrée en entier (AES-256) avec **SQLite3MultipleCiphers**, fourni par `sqlite3` (version 3) et utilisé par `drift`. Copier le fichier ne donne que du bruit.
- `sqlcipher_flutter_libs`, prévu au départ, est **abandonné** par son auteur : `sqlite3` version 3 le remplace.
- La clé est **tirée au hasard (256 bits) à l'enrôlement** de l'appareil. Elle n'est jamais calculée à partir d'un mot de passe ou d'un identifiant.

### 4.2 La clé reste dans la puce de sécurité
- Rangée dans le **Keystore d'Android** (puce StrongBox quand elle existe) ou le **Keychain d'iOS**, avec `flutter_secure_storage`. Elle ne peut pas être extraite du téléphone.
- Réglage « **cet appareil seulement** » : la clé ne part dans aucune sauvegarde et ne passe pas sur un autre téléphone.
- Elle est utilisable **dès que le téléphone a été déverrouillé une fois** après son démarrage. Sans ça, la synchronisation en arrière-plan et les rappels du labo toutes les 10 min ne pourraient pas lire la base.
- **Effacement immédiat** : détruire la clé rend la base illisible sur-le-champ, sans avoir à effacer les fichiers.

### 4.3 Le verrou de l'application est celui du téléphone
- **Première connexion sur un appareil** : identifiant et mot de passe.
- **Ensuite** : l'application se déverrouille avec le **verrou du téléphone** (code, schéma, empreinte ou visage), avec `local_auth`. L'application n'a pas de PIN à elle : rien à retenir de plus, rien à stocker.
- **Téléphone sans verrou d'écran** : l'application refuse d'ouvrir les données et demande d'en régler un. Sans verrou, n'importe qui pourrait ouvrir le téléphone.
- L'application se **verrouille à nouveau** après quelques minutes sans activité, et dès qu'elle passe en arrière-plan.
- Les erreurs de code du téléphone sont gérées par le téléphone lui-même. L'application compte les **erreurs de mot de passe** : au-delà de la limite, la clé est détruite.

### 4.4 Perte, vol, départ
- **Appareil révoqué** (`devices.revoked_at`) : le MD révoque un téléphone perdu. Le téléphone détruit sa clé dès qu'il croise un autre appareil ou le serveur.
- **Compte désactivé** : même chose sur les appareils de ce compte.
- **Trop longtemps sans synchronisation** : le mot de passe complet est redemandé. Ça limite le temps pendant lequel un téléphone révoqué mais isolé reste utilisable.

### 4.5 Rien ne sort de l'application
| Fuite possible | Parade |
|---|---|
| Sauvegarde Android ou iCloud | Sauvegardes **désactivées** pour l'application |
| Captures d'écran, aperçu dans les applis récentes | **Bloqués** sur Android (`FLAG_SECURE`). Sur iOS, écran masqué dans le sélecteur d'applis |
| Notifications sur l'écran verrouillé | **Aucun nom ni diagnostic** : « Un patient prioritaire n'a pas été vu ». Le détail s'affiche dans l'application, après déverrouillage |
| Exports et PDF | Dans le dossier privé de l'application, partagés par le menu de partage, puis effacés. Jamais dans « Téléchargements » |
| Presse-papiers | Pas de copie des données de santé |
| Clavier qui apprend les mots | Apprentissage désactivé sur les champs médicaux |
| Journaux et rapports de plantage | Aucune donnée de patient dedans |
| Échanges entre téléphones | Chiffrés avec la clé de l'établissement et celle de chaque appareil |
| Échanges avec le serveur | HTTPS |

### 4.6 Le téléphone ne garde que le nécessaire
- Uniquement les données de **son établissement**.
- **Durée de conservation locale** : un dossier sans activité depuis un certain temps est retiré du téléphone. Il reste sur le serveur et revient à la demande.

Réglages dans `establishment_settings` :

| Clé | Rôle | Valeur de départ proposée |
|---|---|---|
| `security.lock_after_min` | Verrouillage après inactivité | 5 min |
| `security.max_password_errors` | Erreurs de mot de passe avant destruction de la clé | 5 |
| `security.max_days_without_sync` | Jours sans synchronisation avant de redemander le mot de passe | 30 |
| `security.local_retention_days` | Jours sans activité avant de retirer un dossier du téléphone | 180 |

### 4.7 Le web, point faible
Un navigateur n'a ni puce de sécurité ni verrou de téléphone. Sa base locale est moins bien protégée.
- Le web sert d'abord à la **direction, sur des ordinateurs de confiance**.
- **Mot de passe à chaque ouverture**, et déconnexion automatique.
- **Mode « poste partagé »** : rien n'est gardé dans le navigateur après la déconnexion.
- Chiffrement de la base dans le navigateur : `sqlite3` propose une version web chiffrée (`sqlite3mc.wasm`), mais sa documentation ne la montre qu'avec une base **en mémoire**. **À vérifier par un essai** avant de garder des données dans le navigateur.

### 4.8 Packages
Accord donné le 12 décembre 2026 pour les ajouter au moment de coder la base locale :

| Package | Rôle |
|---|---|
| `drift` + `sqlite3` (version 3, avec SQLite3MultipleCiphers) | Base locale chiffrée |
| `flutter_secure_storage` | Clé de la base dans le Keystore ou le Keychain |
| `local_auth` | Déverrouillage par le verrou du téléphone |

Les réglages de `android/` et `ios/` (sauvegardes, captures d'écran) demanderont un accord à part.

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
| Synchronisation | 1 |
| **Synchronisées** | **41** |
| Sur l'appareil seulement | 6 |
| **Total** | **47** |

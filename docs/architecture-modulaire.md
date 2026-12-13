# Lopitalo — Une application modulaire et paramétrable

*Principes du 10 décembre 2026, état d’implémentation relu le 13 décembre 2026. Ce document fixe la cible de modularité ; les propositions non réalisées sont signalées ci-dessous. Pour le code actuel, voir [analyse-technique.md](analyse-technique.md) et les [fiches des features](features/README.md).*

## 1. Le principe

> **Le code ne connaît aucun hôpital.** Il fournit un **moteur** générique.
> Chaque hôpital est décrit par sa **configuration** : ses services, ses lits, ses rôles, ses examens… Ce sont des **données**, saisies le jour de l'installation dans le centre.

Pour savoir où ranger une information, on se pose une question :
- **« Un autre hôpital ferait-il autrement ? »** Si oui, c'est de la configuration.
- Si non, c'est du code.

Les services, rôles, priorités, catalogues et délais viennent des tables de configuration. `GeneralHospitalTemplate` fournit dans le code un modèle de départ ajustable à l’installation : quatre services de soins et un laboratoire, cinq rôles (Administrateur, Médecin, Infirmier, Laborantin, Direction), trois priorités. Le rappel labo vaut initialement 10 minutes. Ce modèle ne représente pas des dossiers patients fictifs et ne remplace pas les données propres à chaque établissement.

## 2. Ce qui est paramétrable

| Domaine | Ce qu'on configure | Ce qui reste dans le code |
|---|---|---|
| **Établissement** | Nom, logo, fuseau horaire, langue, unités (glycémie en mg/dL ou mmol/L), mots utilisés (« MS », « interne », « résident ») | La gestion des fuseaux, des langues et des unités |
| **Organisation** | **Arbre d'unités de profondeur libre** : Établissement → (Pôle) → Service → Salle → Lit. Chaque unité a un **type** : unité de soins, plateau technique (laboratoire, radiologie…), administration. | Les types d'unité et leur comportement (un lit n'existe que dans une unité de soins) |
| **Rôles** | Liste des rôles, leur nom, leurs **permissions** et leur **périmètre** (son unité, certaines unités, tout l'établissement) | Le **catalogue des permissions** (`patient.admit`, `vitals.write`, `lab.result.write`, `users.manage`…) |
| **Priorités** | Niveaux (nom, couleur, ordre), **délai « non vu » par défaut** et possibilité de le changer patient par patient | La règle « non vu » elle-même |
| **Statuts d'un séjour** | Libellés (Hospitalisé, Sorti, Transféré, Décédé, Sorti contre avis…) | Les états de base (actif / terminé) |
| **Dossier patient** | **Champs en plus** par établissement ou par service (terme de grossesse en gynéco, poids et âge en mois en pédiatrie…) : type, obligatoire ou non, ordre | Les champs de base : identité, lit, dates, priorité, statut, diagnostic |
| **Paramètres de surveillance** | Liste (TA, pouls, T°, SpO₂, glycémie, diurèse, douleur, poids, APGAR…) : unité, **valeurs normales par tranche d'âge** (la pédiatrie a ses propres normes), affiché en courbe ou non | La saisie, les courbes, la détection des valeurs anormales |
| **Examens** | Catalogue : nom, **unité qui le réalise** (labo, radio…), type de résultat (texte, nombre + unité, choix), **intervalle de rappel en urgence** (10 min ici) | Le circuit demande → réception → résultat → notification |
| **Alertes** | Pour chaque type : actif ou non, délais, **qui reçoit** (le responsable du patient, l'équipe de l'unité, un rôle) | Les types d'alertes et leur moteur |
| **Modules** | Activés ou non par établissement (labo, courbes, historique, transmissions, partage entre téléphones, export…) | Les modules |

## 3. Modularité du code

### Descripteurs de modules (cible non implémentée)
Le contrat `AppModule` ci-dessous est une proposition, pas une classe présente dans le dépôt. L’injection et les routes actuelles sont enregistrées explicitement dans `service_locator.dart` et `app_router.dart`. `establishment_modules` est stockée mais ne monte pas dynamiquement les features.

Dans cette cible, chaque feature (générée avec `clean_structure`) fournit un **descripteur de module**. Le reste de l'application n'a besoin de rien savoir d'autre :

```dart
abstract class AppModule {
  String get id;                          // 'lab'
  List<String> get dependsOn;             // ['patients']
  List<PermissionDef> get permissions;    // permissions qu'il ajoute au catalogue
  void registerDependencies(GetIt sl);    // DI du module
  List<RouteBase> routes();               // routes go_router
  List<MenuEntry> menu(UserContext ctx);  // entrées de menu filtrées par permission
  List<SyncEntity> get syncEntities;      // tables qu'il synchronise
  List<AlertProvider> get alertProviders; // alertes qu'il produit
}
```

Dans la cible, le démarrage lira la configuration et montera les modules activés dans l’ordre de leurs dépendances. Le code actuel ne construit pas automatiquement les routes et menus à partir de descripteurs.

### Modules prévus
| Toujours présents | Optionnels |
|---|---|
| `core` (thème, erreurs, DI, router) | `lab` (examens et plateaux techniques) |
| `sync` (journal, synchro) | `vitals` (paramètres et courbes) |
| `auth` | `alerts` (alarmes) |
| `organization` (unités, salles, lits) | `handover` (transmissions, surveillance) |
| `access` (personnel, rôles, permissions) | `audit` (historique des modifications) |
| `settings` (configuration, installation) | `reports` (export, impression) |
| `patients` (séjours, dossier, archives) | *plus tard : `pharmacy`, `imaging`, `consultations`, `dashboard`…* |

### Règles entre features
1. **Un module n'importe jamais le code interne d'un autre module.** Il passe soit par une **interface publique** du module (son dossier `domain/`), soit par des **événements** (`ExamResultAvailable`, `VitalsRecorded`, `PatientDischarged`…).
   Actuellement, `ClinicalContext.changes` et `WatchClinicalChanges` propagent des événements génériques (`session`, `unit`, `patient`, `examRequest`, `data`). Les alertes sont recalculées en lisant la base, sans événement `VitalsRecorded` dédié.
2. **Cible : un module optionnel désactivé ne doit rien casser.** Le montage conditionnel et les fournisseurs de badges ne sont pas encore réalisés ; le plan lit aujourd’hui les demandes locales.
3. Le contrôle automatique des imports entre modules reste une cible ; la séparation doit être vérifiée lors des revues.
4. On commence avec **une seule application**, des dossiers bien séparés et ces règles. On sortira les modules dans des **packages** (monorepo `melos`) seulement si un besoin réel apparaît, par exemple une version web pour la direction.

## 4. Initialisation dans un centre

### Ce qu'on installe : un « profil d'établissement »
C'est un document versionné (JSON) qui décrit tout le §2. On ne part jamais de zéro : on part d'un **modèle**.
- `modele-hgr-4-services` : modèle actuel `GeneralHospitalTemplate` (quatre services de soins, laboratoire, cinq rôles et trois priorités)
- `modele-centre-de-sante` : modèle envisagé, non fourni actuellement
- Ensuite, chaque nouvel hôpital peut devenir un modèle à son tour.

### Installation et enrôlement actuels
1. **Premier téléphone** : l’assistant soumet le propriétaire au serveur (confirmation d’e-mail si requise), puis crée l’établissement et le premier administrateur en local. La primitive `RegisterEstablishment` peut fonctionner séparément hors ligne ; ce n’est pas le parcours injecté actuel. Voir [inscription-etablissement.md](inscription-etablissement.md).
2. **Choix d'un modèle**, puis ajustement : services, salles, lits (on peut générer « CH1 à CH12 » d'un coup), rôles, catalogues, modules actifs.
3. **Création des comptes** du personnel (par le MD ou le MCS, ou par un rôle qui a la permission `users.manage`).
4. **Enrôlement des autres téléphones** : l’administrateur choisit le compte et présente un QR avec établissement, adresse locale, clé publique et jeton à usage unique de trois minutes. La clé de partage est remise dans la réponse chiffrée, jamais dans le QR. Voir [partage-local.md](partage-local.md).
5. Ensuite, **la configuration se synchronise comme n'importe quelle donnée** (journal, de téléphone en téléphone). Ajouter un lit sur un téléphone le fait apparaître sur tous les autres.

### Garde-fous
- **La configuration est versionnée.** Supprimer un service ou un lit qui a des patients est **interdit**. On l'**archive**.
- **Chaque ligne porte un `establishment_id`, partout.** En local et sur le serveur : Supabase aujourd'hui (RLS par établissement), notre backend demain. Un serveur peut donc héberger **plusieurs hôpitaux** sans jamais mélanger leurs données.
- **On distingue deux niveaux d'administration** : celui de l'établissement (MD, MCS) et celui de la plateforme (**Young Solver** : modèles, assistance, mises à jour).

## 5. Ce que ça change

| Sujet | Avant | Maintenant |
|---|---|---|
| Liste des fonctionnalités | 13 modules | **+ `settings`** (paramétrage et assistant d'installation) et **+ `access`** (rôles dynamiques). Les noms présents restent `ward` et `users` ; `organization` et `access` sont des regroupements conceptuels, pas des renommages réalisés. |
| Rôles (7) et services (4) | Prévus en dur | Un **modèle** chargé à l'installation |
| Rappel labo 10 min, délais « non vu » | Valeurs fixes | **Paramètres** |
| Planning | 5 semaines | Plus de travail au départ, surtout la configuration et les champs de dossier en plus. Voir le §6. |

## 6. Périmètre cible initial pour le 14 janvier (planification)

| Dans la V1 | Peut attendre la V1.1 |
|---|---|
| Arbre d'unités, rôles et permissions dynamiques, priorités, catalogues (paramètres de surveillance, examens), paramètres d'alertes, modules activables, `establishment_id` partout | **Écrans** de paramétrage complets : en V1, la configuration peut être **importée depuis le fichier modèle** et ajustée avec quelques écrans simples (lits, comptes) |
| Assistant d'installation minimal : établissement, MD, modèle, comptes, QR d'enrôlement | **Champs en plus dans le dossier patient** (formulaires dynamiques) : prévoir la structure en V1 et l'interface en V1.1 |
| Modèle `modele-hgr-4-services` | Second modèle, éditeur de modèles, administration de la plateforme |

**Ce qui coûte cher plus tard, c'est ce qu'il faut prévoir dès le départ** : la configuration rangée comme des données, le catalogue de permissions, le système de modules, et l'`establishment_id` partout. Les écrans de paramétrage, eux, peuvent arriver progressivement.

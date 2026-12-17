# Feature `ward`

*Code : `lib/features/ward/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : décrire la structure de l'hôpital (services, salles, lits) et afficher le **plan des lits**, l'écran principal du personnel soignant (accessible depuis `home`).

**Ce qu'elle fait**
- **Gérer la structure** :
  - ajouter et renommer les salles du service, générer ou ajuster leur série de lits ;
  - conserver les identifiants et affectations des lits existants ;
  - réduire une série seulement si les lits retirés sont vides, et supprimer logiquement une salle seulement si elle est vide ;
  - choisir un service parmi ceux accessibles. La création des services se fait à l’installation, pas dans les use cases du plan.
- **Plan des lits** du service, regroupé par salle. Chaque lit affiche :
  - libre ou occupé ;
  - le nom du patient, son diagnostic, son médecin responsable ;
  - sa **priorité** (couleur) ;
  - le nombre de jours d'hospitalisation (J+n) ;
  - la **date de sortie prévue**, avec un marqueur si elle est dépassée ;
  - un badge « examen en attente ».
- **Indicateurs** en haut de l'écran : patients hospitalisés / nombre de lits, lits libres, opérés du jour, cas prioritaires.
- **Recherche de services** accessible au compte.
- **Filtres du plan** : « Tous », « Prioritaires », « À surveiller », « Libres », avec leur nombre de lits. Le use case `FilterWardBeds` garde les lits correspondants et retire les salles sans lit correspondant ; le filtre choisi reste appliqué quand le plan est relu. Si aucun lit ne correspond, l'écran l'indique.
- Toucher un lit libre ouvre l'admission (`patients`). Toucher un lit occupé ouvre la fiche du patient.
- **Changer de service**, pour les rôles qui voient tous les services.

**Écrans** : plan des lits, gestion des salles et des lits.

**Données** : `WardPlan`, `WardService`, `WardRoom`, `WardBed`, `BedDetail` ; données locales de `units`, `rooms`, `beds` et des séjours ouverts.

**Use cases présents** : `GetWardPlan`, `SelectWardBed`, `MarkBedSeen`, `ChangeBed`, `SetBedAvailable`, `AddWardRoom`, `SelectWardService`, `SearchWardServices`, `FilterWardBeds`, `UpdateWardRoom`, `DeleteWardRoom`.

**Qui peut s’en servir** : comptes autorisés à lire les patients dans le périmètre concerné ; les actions de structure exigent `organization.manage`.

**Dépend de** : `patients` (occupation des lits), `lab` (badge examen en attente).

Le plan lit `rooms`, `beds` et les séjours ouverts en SQLite. Les actions permettent sélection du lit, changement de lit, indisponibilité, ajout et gestion des salles, par `LocalWriter`. Les salles sont affichées en puces sur téléphone ; l’action de service anciennement représentée par une icône de modification est libellée « Retirer ». Les écrans sans salle affichent un état vide. Ces écarts aux maquettes restent consignés dans le suivi ; la présente mise à jour ne vaut pas validation visuelle.

## Transférer un patient vers un lit libre

« Y transférer un patient », depuis un lit libre, demande d'abord quel patient du
service y va (`TransferPatientSheet`), puis ouvre « Changer de lit » pour lui.
Auparavant, l'écran déplaçait le dernier dossier ouvert, parfois un patient déjà
sorti. Sans patient choisi, le bouton reste inactif. `changeBed` refuse aussi un
séjour terminé.

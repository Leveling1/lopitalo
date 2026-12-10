# Feature `ward`

*Code : `lib/features/ward/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : décrire la structure de l'hôpital (services, salles, lits) et afficher le **plan des lits**, l'écran principal du personnel soignant (accessible depuis `home`).

**Ce qu'elle fait**
- **Gérer la structure** :
  - créer et renommer les services (chirurgie, pédiatrie…) et les salles ;
  - ajouter des lits, un par un ou en série (« CH1 à CH12 ») ;
  - retirer un lit ou une salle uniquement s'il est vide, sinon on l'archive.
- **Plan des lits** du service, regroupé par salle. Chaque lit affiche :
  - libre ou occupé ;
  - le nom du patient, son diagnostic, son médecin responsable ;
  - sa **priorité** (couleur) ;
  - le nombre de jours d'hospitalisation (J+n) ;
  - la **date de sortie prévue**, avec un marqueur si elle est dépassée ;
  - un badge « examen en attente ».
- **Indicateurs** en haut de l'écran : patients hospitalisés / nombre de lits, lits libres, opérés du jour, cas prioritaires.
- **Recherche** (patient, médecin, diagnostic) et **filtre** par salle.
- Toucher un lit libre ouvre l'admission (`patients`). Toucher un lit occupé ouvre la fiche du patient.
- **Changer de service**, pour les rôles qui voient tous les services.

**Écrans** : plan des lits, gestion des salles et des lits.

**Données** : `Service` (nom, type : soins ou laboratoire), `Room` (nom, service), `Bed` (code, salle, actif), `WardStats` (indicateurs calculés).

**Use cases** : `GetWardMap`, `GetWardStats`, `CreateService`, `CreateRoom`, `AddBeds`, `ArchiveBed`.

**Qui peut s'en servir** : tout le personnel des services de soins voit le plan des lits. **MD** et **MCS** gèrent la structure.

**Dépend de** : `patients` (occupation des lits), `lab` (badge examen en attente).

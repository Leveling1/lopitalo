# Feature `home`

*Code : `lib/features/home/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : premier écran après la connexion. C'est le point d'entrée de l'application : il montre ce qui demande de l'attention maintenant et mène vers les autres features.

**Ce qu'elle fait**
- **Tableau de bord « à faire maintenant »**, adapté à la personne connectée :
  - patients **Prioritaires** et **À surveiller** de son service ;
  - alertes non traitées : patient non vu, sortie dépassée, résultat disponible ;
  - examens en attente ou urgents ;
  - pour un **laborantin** : demandes urgentes et nombre de demandes en file.
- **Navigation principale** (barre de navigation). Les entrées dépendent des permissions de la personne :
  - soignants : plan des lits (`ward`), transmissions (`handover`), alertes (`alerts`) ;
  - laborantins : file du labo (`lab`), alertes (`alerts`) ;
  - MD et MCS : en plus, gestion du personnel (`users`) et de la structure (`ward`).
- **Service affiché** en en-tête. Changement de service pour les rôles qui voient tous les services (MD, MCS, Superviseur).
- **Indicateur de synchro** toujours visible : hors ligne, synchronisé, ou modifications en attente. Toucher l'indicateur ouvre l'écran de `sync`.
- **Menu du compte** : nom et rôle de la personne connectée, verrouiller, se déconnecter (`auth`).

**Écrans** : accueil (tableau de bord + navigation principale).

**Données** : `HomeSummary` (compteurs et listes courtes à afficher). Il est **calculé** à partir des autres features, et rien n'est enregistré par `home`.

**Use cases** : `GetHomeSummary`, `GetNavigationEntries`, `SwitchService`.

**Qui peut s'en servir** : tout le personnel. Le contenu change selon le rôle et le service.

**Dépend de** : `auth` (personne connectée), `users` (permissions), `ward`, `patients`, `lab`, `alerts` (contenu du tableau de bord), `sync` (indicateur de synchro).

> Le tableau de bord ne montre que des **résumés courts**. Le détail reste dans chaque feature : le plan des lits complet est dans `ward`, la liste des examens dans `lab`.

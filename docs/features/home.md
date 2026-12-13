# Feature `home`

*Code : `lib/features/home/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : premier écran après la connexion. C'est le point d'entrée de l'application : il montre ce qui demande de l'attention maintenant et mène vers les autres features.

**Ce qu'elle fait**
- **Tableau de bord « à faire maintenant »**, adapté à la personne connectée :
  - patients **Prioritaires** et **À surveiller** de son service ;
  - alertes non traitées : patient non vu, sortie dépassée, résultat disponible ;
  - examens en attente ou urgents ;
  - pour un **laborantin** : demandes urgentes et nombre de demandes en file.
- **Navigation principale** : Accueil, Services, Personnel, Patients dans la barre du bas ou le rail ; les alertes s'ouvrent par la cloche de la barre du haut. Les accès aux actions sont contrôlés par permissions. Voir [navigation.md](../navigation.md).
- **Service affiché** en en-tête. Changement de service pour les rôles qui voient tous les services (MD, MCS, Superviseur).
- **Accès à la synchronisation** et indication locale d’état ; le journal serveur reste non raccordé. Les compteurs et acquittements réels sont décrits dans [sync.md](sync.md).
- **Menu du compte** : nom et rôle de la personne connectée, verrouiller, se déconnecter (`auth`).

**Écrans** : accueil (tableau de bord + navigation principale).

**Données** : `HomeOverview` (compteurs et listes courtes à afficher). Il est **calculé** à partir des autres features, et rien n'est enregistré par `home`.

**Use cases présents** : `GetHomeOverview`, `OpenHomePatient`, `CompleteHomeTask`, `OpenHomeExam`.

**Qui peut s'en servir** : tout le personnel. Le contenu change selon le rôle et le service.

**Dépend de** : `auth` (personne connectée), `users` (permissions), `ward`, `patients`, `lab`, `alerts` (contenu du tableau de bord), `sync` (indicateur de synchro).

> Le tableau de bord ne montre que des **résumés courts**. Le détail reste dans chaque feature : le plan des lits complet est dans `ward`, la liste des examens dans `lab`.

Les vues soignant, laboratoire et direction sont construites dans `HomeLocalDataSource`, à partir des séjours, lits, demandes, résultats, priorités et rappels locaux. La coche d’une tâche passe par `CareTaskStore`. L’ouverture d’un dossier ou d’une demande labo passe par `ClinicalContext`, après contrôle du use case. Le tableau de bord ne recopie pas le traitement local du centre des alertes : ses compteurs sont calculés sur les données cliniques.

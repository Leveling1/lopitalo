# Feature `alerts`

*Code : `lib/features/alerts/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : **prévenir la bonne personne au bon moment**, même sans internet.

**Ce qu'elle fait** : les alertes sont calculées dans l'application à partir des données locales. Les sorties prévues disposent aussi de notifications locales Android/iOS, programmées hors ligne. Les résultats d’examens disposent d’une notification système au demandeur pendant que l’application fonctionne. Les patients non vus disposent de rappels système périodiques sur Android et iPhone. Les alarmes système des examens urgents et rappels personnalisés restent à implémenter.

| Alerte | Quand | Qui la reçoit |
|---|---|---|
| **Patient non vu** | Dernier suivi clinique ou relevé depuis l’admission, sinon admission, plus le délai du séjour ou de la priorité | Visible pour le service, libellé « Équipe de garde » |
| **Sortie prévue** | Dès le jour prévu, puis « Sortie prévue dépassée » les jours suivants, tant que le séjour est ouvert | Les comptes ayant accès aux patients du service |
| **Examen urgent non reçu** | Demande urgente au statut `requested` ou `delivered` | Le laboratoire et le service concerné ; pas d’alarme système périodique |
| **Résultat disponible** | Résultat des dernières 24 h pour un patient du service | Visible dans le centre du service |
| **Rappel personnalisé** | Rappel non terminé arrivé à échéance | Compte, rôle ou équipe suivant ses destinataires |

- **Centre de notifications** dans l'appli : liste des alertes, ouvrir le patient concerné, marquer comme traitée.
- **Créer un rappel personnalisé** sur un patient.

**Écrans** : centre de notifications, création d'un rappel.

**Données** : `AlertsData`, `AlertItem`, `ExamReminder`, `AlertSetting` et `ReminderPatient` sont calculés à la lecture. Les rappels métier sont des lignes `reminders`.

**Use cases présents** : `GetAlertsData`, `MarkAlertSeen`, `OpenAlert`, `ReceiveUrgentExam`, `SnoozeAlert`, `CreateReminder`, `SetAlertRule`, `ResolveReminderTime`.

**Dépend de** : `patients`, `vitals`, `lab`.

> **Limite** : une alerte ne peut sonner que sur un téléphone qui a reçu l'information. Si le labo n'a pas encore reçu la demande urgente (pas de Wi-Fi, pas de QR), son téléphone ne peut pas sonner. Le médecin voit alors « pas encore reçu par le labo » (`lab`).

## Préférences de cet appareil

Les interrupteurs « Vibrer » et « Son même en mode silencieux » passent par
`AlertsBloc` et `SetAlertRule`. Leurs valeurs sont conservées dans la table locale
`notifications`, avec le type `device_alert_setting`, les clés `vibrate` et
`sound_in_silent`, et un identifiant indépendant du compte. Les deux valeurs
sont activées par défaut. Elles survivent aux changements de session.

Ces écritures ne passent pas par `LocalWriter`, ne créent aucune opération
`ops` et ne sont jamais synchronisées. Les interrupteurs enregistrent ces
préférences ; les rappels de sortie utilisent actuellement le canal système
standard et respectent le mode silencieux et les réglages du téléphone.

## Notifications système des sorties

`DischargeNotificationsCubit` tourne dès le démarrage et réconcilie les
programmations à la connexion, après une modification clinique et chaque minute.
Il passe par un use case et un repository ; les widgets ne programment rien.
Les séjours sont limités à l'établissement et aux services du compte connecté,
avec la permission `patient.read`. Une date prévisionnelle ne ferme jamais
un séjour et aucune date n'est inventée si elle manque.

Un rappel groupé par jour est programmé à 8 h dans le fuseau de l'établissement.
Une connexion après 8 h affiche le rappel du jour une seule fois sur l'appareil.
Le centre d'alertes signale les sorties du jour dès minuit, même si une heure
plus tardive figure dans la prévision. Les retards restent visibles dans ce centre.
Les notifications système affichent seulement un nombre de sorties, sans nom,
diagnostic ni identifiant de patient, et ouvrent normalement l'application.

La programmation est conservée dans `scheduled_notifications` et les accusés
locaux dans `notifications`. Un changement de date, une sortie effective,
une règle désactivée ou une déconnexion retire les programmations concernées.
Le simple verrouillage conserve ces rappels génériques. Le système les garde
appli fermée et les restaure après redémarrage Android.

L'autorisation Android/iOS est demandée à la première prévision à programmer.
Un refus n'empêche pas la consultation des alertes dans l'application. Android
utilise une alarme inexacte compatible avec la veille : l'heure effective peut
être décalée par le système. Les 60 journées futures les plus proches sont
programmées pour respecter la limite iOS. Toute actualisation dépend des données
déjà reçues sur le téléphone ; ce service n'est pas une synchronisation serveur.

## Traitement local et écarts aux maquettes

`notifications` garde `alert_handled` (traitement) et `alert_snoozed` (report jusqu'à `read_at`), par compte et par appareil, sans journal ni synchronisation. La liste est triée par urgence puis par timestamp de déclenchement. Un nouveau suivi clinique ou relevé donne une nouvelle identité à l’alerte non vu. Le marquage manuel « vu » n’est plus proposé et ses anciennes notes sont ignorées.

Toucher une alerte non vu ouvre le dossier via `ClinicalContext` ; l'ancien `HeadsUpAlarm` n'est plus utilisé pour cette action. Le formulaire propose les patients hospitalisés du service et résout une heure libre vers sa prochaine occurrence sans changer le dossier ouvert. Les textes sont des exemples grisés, sans saisie préremplie.

## Notifications système des résultats d’examens

Une fois le résultat enregistré sur le serveur, le destinataire est le compte
qui a demandé l’examen. Il doit toujours avoir le droit `lab.request` et
accès au service demandeur. Les appareils révoqués, les comptes suspendus
et les autres établissements sont exclus. Un même demandeur peut avoir
plusieurs appareils autorisés.

Sur Android et iOS, Firebase Cloud Messaging peut réveiller Lopitalo pour
synchroniser les données. Le signal contient uniquement `kind=sync_v1`.
La notification visible est produite localement après lecture du résultat
et vérification de la session, même si la mise à jour vient du Wi-Fi local.
Le premier plan et le traitement en arrière-plan se réservent le résultat
dans SQLite pour éviter un double affichage. Un refus de permission laisse
le résultat disponible pour une nouvelle tentative. L’application ne demande
jamais la permission depuis une tâche sans écran.

**Les envois distants sont désactivés par défaut.** La synchronisation
périodique et les notifications locales continuent de fonctionner.
Voir [Autorisations et notifications](../autorisations-et-notifications.md)
pour les modes iOS, le ciblage et les limites de livraison.

Les autres alarmes système (examen urgent, rappel personnalisé)
restent à implémenter. Sur Android, vérifier aussi l’autorisation de Lopitalo
et les canaux « Résultats d’examens » et « Sorties prévues » dans les réglages
système ; un canal désactivé par l’utilisateur peut empêcher l’affichage.


## Rappels de visite sur Android et iPhone

`UnseenNotificationsCubit` est actif dès le démarrage, écoute les changements
cliniques, de session et de droits, et réconcilie aussi chaque minute via
`ReconcileUnseenNotifications`. Chaque séjour ouvert des services autorisés,
avec `patient.read`, prend le délai spécifique du séjour s'il existe, sinon
celui de sa priorité actuelle. Un délai absent ou nul désactive son rappel.

La première échéance est le dernier suivi clinique ou relevé depuis l'admission,
sinon l'admission, plus ce délai. La même durée sert de cadence de répétition.
Une modification du délai dans les paramètres remplace les alarmes concernées.
Un changement de statut clinique utilise la nouvelle priorité et ce nouveau
suivi comme point de départ. Un nouveau relevé ou suivi décale l'échéance ;
une sortie, une priorité supprimée, une règle `unseen` désactivée ou une perte
de périmètre annule les alarmes. Un seuil déjà dépassé donne un rappel prochain,
sans rejouer toutes les échéances passées.

Les programmations sont conservées dans `scheduled_notifications` sous
`unseen_patient`, dans une plage d'identifiants distincte des sorties et résultats.
La réouverture ne décale pas les rappels déjà programmés. Le verrouillage les
conserve et la déconnexion les annule. Les notifications sont génériques,
sans nom, diagnostic ou identifiant clinique.

Android répète les alarmes avec son receiver système, même lorsque le processus
Flutter est arrêté, et les restaure après redémarrage. La synchronisation en
arrière-plan réconcilie aussi les priorités reçues avant de fermer sa base,
sans demander d'autorisation depuis cet isolate. Sans synchronisation, seules
les données déjà présentes sur l'appareil peuvent être prises en compte.

L'adaptateur est lié au protocole Android de `flutter_local_notifications`
23.0.4, version verrouillée du projet : `calledAt` porte la première échéance
clinique car l'API publique impose l'heure de l'appel. Son test vérifie cette
ancre, l'intervalle et le mode `exactAllowWhileIdle` lorsque l'autorisation
« Alarmes et rappels » est accordée. Lopitalo demande cette autorisation au
premier rappel depuis l'application ; une tâche en arrière-plan ne la demande
jamais. Un refus conserve le mode `inexactAllowWhileIdle`, dont les rappels
peuvent être retardés par Android. La réconciliation remplace les anciennes
alarmes et celles dont le mode change après une autorisation ou une révocation.
Elle restaure aussi une programmation absente du système. Revoir cet adaptateur
avant toute mise à jour du plugin. Même avec les alarmes exactes, la veille
profonde Android peut espacer les rappels répétés : une cadence d'une minute
n'est pas garantie dans cet état. Une fermeture normale conserve les alarmes,
mais un arrêt forcé dans les réglages Android suspend leur exécution jusqu'à
la prochaine ouverture.

Sur iPhone, iOS répète une notification locale par séjour avec
`UNTimeIntervalNotificationTrigger`. Si le suivi est enregistré à 10 h et
le délai vaut 10 minutes, les rappels sont prévus à 10 h 10, 10 h 20, etc.
Ils fonctionnent hors ligne, même quand l’application est fermée. Le mode
Concentration et les réglages de notifications peuvent différer l’affichage.

Si une synchronisation apporte ce suivi à 10 h 04, une alarme ponctuelle
conserve la première échéance à 10 h 10. iOS compte la répétition à partir
de la programmation, donc à 10 h 14, 10 h 24, etc. Le premier écart peut
ainsi être plus court. Si l’échéance est déjà passée, un seul rappel
immédiat précède la répétition.

Les identifiants de 30 000 000 à 39 999 999 servent aux répétitions et ceux
de 40 000 000 à 49 999 999 aux premières échéances ponctuelles. Lopitalo
vérifie les alarmes en attente avant chaque programmation. Le budget de 64
demandes iOS inclut les sorties. Si la place manque, les nouveaux rappels
restent à programmer lors d’une prochaine vérification. Une alarme répétitive
absente est restaurée dès que possible.

## Appui sur une notification (Android et iPhone)

| Notification | Écran ouvert |
| --- | --- |
| Suivi patient à effectuer | Fiche du patient |
| Résultat d’examen disponible | Fiche du patient |
| Sorties prévues aujourd’hui | Liste des patients |

Chaque notification porte une destination (`NotificationTarget`) faite
d’identifiants techniques : compte, patient, séjour. Le téléphone garde ce
contenu hors de la base chiffrée : jamais de nom, de motif ni de résultat.

`NotificationTapsCubit` retient l’appui jusqu’à ce qu’une session soit ouverte,
y compris quand la notification a lancé l’application ou que la personne doit
d’abord se connecter. `NotificationTapListener` affiche alors l’accueil, puis
l’écran. Passer par l’accueil ferme la saisie en cours : elle ne doit pas rester
ouverte sous le dossier d’un autre patient. Une saisie non enregistrée est donc
perdue.

`OpenNotificationTarget` vérifie le compte destinataire, le droit de lecture et
le service du séjour. Si l’un manque, l’application reste sur l’accueil.

Tous les adaptateurs initialisent le plugin par `LocalNotifications`
(`lib/core/notifications/local_notifications.dart`). Un `initialize` direct
effacerait l’écoute de l’appui.

Les rappels programmés par une ancienne version sont recréés à la première
ouverture de session. Une notification déjà affichée avant la mise à jour ouvre
seulement l’application.

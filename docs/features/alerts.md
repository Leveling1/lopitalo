# Feature `alerts`

*Code : `lib/features/alerts/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : **prévenir la bonne personne au bon moment**, même sans internet.

**Ce qu'elle fait** : les alertes sont calculées dans l'application à partir des données locales. Les sorties prévues disposent aussi de notifications locales Android/iOS, programmées hors ligne. Les autres types d'alertes restent dans l'application ; leurs alarmes système restent à implémenter.

| Alerte | Quand | Qui la reçoit |
|---|---|---|
| **Patient non vu** | Dernier « vu » ou relevé, sinon admission, plus le délai du séjour ou de la priorité | Visible pour le service, libellé « Équipe de garde » |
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

`notifications` garde `alert_handled` (traitement) et `alert_snoozed` (report jusqu'à `read_at`), par compte et par appareil, sans journal ni synchronisation. La liste est triée par urgence puis par timestamp de déclenchement. Un nouvel événement « vu » donne une nouvelle identité à l'alerte non vu.

Toucher une alerte non vu ouvre le dossier via `ClinicalContext` ; l'ancien `HeadsUpAlarm` n'est plus utilisé pour cette action. Le formulaire propose les patients hospitalisés du service et résout une heure libre vers sa prochaine occurrence sans changer le dossier ouvert. Les textes sont des exemples grisés, sans saisie préremplie.

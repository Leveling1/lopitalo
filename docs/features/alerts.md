# Feature `alerts`

*Code : `lib/features/alerts/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : **prévenir la bonne personne au bon moment**, même sans internet.

**Ce qu'elle fait** : les alertes sont calculées dans l'application à partir des données locales. Les alarmes Android/iOS restent à implémenter ; aucun son ni aucune vibration système n'est encore déclenché.

| Alerte | Quand | Qui la reçoit |
|---|---|---|
| **Patient non vu** | Dernier « vu » ou relevé, sinon admission, plus le délai du séjour ou de la priorité | Visible pour le service, libellé « Équipe de garde » |
| **Sortie dépassée** | La date de sortie prévue est passée et le patient est toujours hospitalisé | Le médecin responsable |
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
`ops` et ne sont jamais synchronisées. Elles serviront à la future intégration
des notifications système ; les interrupteurs enregistrent aujourd'hui les
préférences uniquement.

## Traitement local et écarts aux maquettes

`notifications` garde `alert_handled` (traitement) et `alert_snoozed` (report jusqu'à `read_at`), par compte et par appareil, sans journal ni synchronisation. La liste est triée par urgence puis par timestamp de déclenchement. Un nouvel événement « vu » donne une nouvelle identité à l'alerte non vu.

Toucher une alerte non vu ouvre le dossier via `ClinicalContext` ; l'ancien `HeadsUpAlarm` n'est plus utilisé pour cette action. Le formulaire propose les patients hospitalisés du service et résout une heure libre vers sa prochaine occurrence sans changer le dossier ouvert. Les textes sont des exemples grisés, sans saisie préremplie.

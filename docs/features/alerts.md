# Feature `alerts`

*Code : `lib/features/alerts/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : **prévenir la bonne personne au bon moment**, même sans internet.

**Ce qu'elle fait** : les alertes sont calculées dans l'application à partir des données locales. Les alarmes Android/iOS restent à implémenter ; aucun son ni aucune vibration système n'est encore déclenché.

| Alerte | Quand | Qui la reçoit |
|---|---|---|
| **Patient non vu** | Un patient Prioritaire ou À surveiller n'a pas eu de relevé depuis le délai choisi pour lui | *À préciser* : le médecin responsable, l'équipe du service ou les infirmiers |
| **Sortie dépassée** | La date de sortie prévue est passée et le patient est toujours hospitalisé | Le médecin responsable |
| **Examen urgent sans résultat** | Toutes les 10 min tant que le résultat n'est pas saisi | Le laboratoire |
| **Résultat disponible** | Le labo a saisi le résultat | Les médecins du patient |
| **Rappel personnalisé** | À la date et l'heure choisies (par ex. « contrôler l'Hb à 14 h ») | La personne qui l'a créé, ou l'équipe du service |

- **Centre de notifications** dans l'appli : liste des alertes, ouvrir le patient concerné, marquer comme traitée.
- **Créer un rappel personnalisé** sur un patient.

**Écrans** : centre de notifications, création d'un rappel.

**Données** : `Alert` (type, séjour, échéance, destinataire, état), `Reminder` (séjour, texte, date et heure, auteur).

**Use cases** : `ScheduleAlerts`, `RescheduleOnVitalsRecorded`, `CreateReminder`, `GetNotifications`, `MarkAlertHandled`.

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

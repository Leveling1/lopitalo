# Feature `alerts`

*Code : `lib/features/alerts/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : **prévenir la bonne personne au bon moment**, même sans internet.

**Ce qu'elle fait** : toutes les alertes sont **programmées sur le téléphone** à partir des données locales. Elles ne passent pas par un serveur.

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

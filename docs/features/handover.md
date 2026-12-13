# Feature `handover`

*Code : `lib/features/handover/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : préparer la **relève de garde** : ce qu'il faut savoir et ce qu'il reste à faire, patient par patient.

**Ce qu'elle fait**
- **Transmissions** : pour chaque patient du service, sur une seule liste :
  - plaintes, conduite à tenir, surveillance ;
  - dernier relevé de signes vitaux ;
  - examens demandés et leurs résultats.
- **Surveillance et priorités** : la liste des soins, surveillances et examens à faire, **triée par urgence**. Filtres : par priorité, par type (soin, surveillance, examen), par salle.
- **Notes de transmission** : ajouter une note datée à un patient. Les infirmiers peuvent aussi en ajouter.
- **Relève** du service et tâches à heure fixe, avec coche et décoche. L’export PDF et l’impression ne sont pas implémentés.

**Écrans** : transmissions, surveillance et priorités.

**Données** : `HandoverNote` (séjour, texte, auteur, date). Le reste est **lu** dans `patients`, `vitals` et `lab`.

**Use cases présents** : `GetHandoverData`, `AddHandover`, `SetTaskDone`, `OpenTaskPatient`.

**Qui peut s'en servir** : tout le personnel soignant du service.

**Dépend de** : `patients`, `vitals`, `lab`.

## Stockage et gardes

`HandoverLocalDataSource` lit les séjours, dernières constantes et notes en SQLite. `AddHandover` ajoute une note dans `clinical_notes` et peut créer une tâche dans `reminders` ; le texte n'est pas prérempli. `SetTaskDone` délègue à `CareTaskStore` : la première coche d'une tâche répétée crée la prochaine échéance strictement après maintenant, avec les mêmes destinataires. Décocher ne retire pas l'occurrence suivante.

Les gardes utilisent `care.day_shift_start_hour` / `care.night_shift_start_hour` (6 h / 18 h par défaut). Le bloc suit les changements du contexte clinique pour relire les notes et tâches du service ou du dossier sélectionné.

Le champ **À faire à** propose aussi une date et une heure personnalisées, en
complément des raccourcis existants. Annuler le choix conserve l'échéance
précédente ; sélectionner un raccourci remplace la date personnalisée. L'échéance
est enregistrée localement en UTC comme les autres tâches.

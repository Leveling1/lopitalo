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
- **Exporter et imprimer** les transmissions (PDF).

**Écrans** : transmissions, surveillance et priorités.

**Données** : `HandoverNote` (séjour, texte, auteur, date). Le reste est **lu** dans `patients`, `vitals` et `lab`.

**Use cases** : `GetHandoverList`, `GetPriorityTasks`, `AddHandoverNote`, `ExportHandoverPdf`.

**Qui peut s'en servir** : tout le personnel soignant du service.

**Dépend de** : `patients`, `vitals`, `lab`.

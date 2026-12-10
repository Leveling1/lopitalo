# Feature `patients`

*Code : `lib/features/patients/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : gérer le **séjour** de chaque patient hospitalisé, de l'admission à la sortie.

**Ce qu'elle fait**
- **Admission** dans un lit libre :
  - code patient ou n° de dossier, nom, âge, sexe ;
  - médecin responsable ;
  - date d'admission, date d'intervention ;
  - plaintes, diagnostic, intervention réalisée ;
  - conduite à tenir, surveillance, notes de transmission ;
  - **priorité** : Standard, À surveiller ou Prioritaire ;
  - **délai d'alarme « non vu »** pour un patient Prioritaire ou À surveiller, choisi par l'utilisateur ;
  - **date de sortie prévue**.
- **Fiche patient** : toutes les informations du séjour, avec des onglets vers les signes vitaux (`vitals`), les examens (`lab`) et l'historique (`audit`).
- **Modifier** la fiche, **changer de lit** ou de service.
- **Faire sortir** le patient : le lit se libère et le séjour passe dans les **archives**.
- **Archives** : séjours terminés, avec recherche.
- **Contrôles** :
  - champs obligatoires (au minimum nom, lit et diagnostic) ;
  - un patient ne peut pas occuper deux lits ;
  - un lit ne peut pas avoir deux patients.

**Écrans** : formulaire d'admission et de modification, fiche patient, archives.

**Données** : `Stay` (le séjour, avec tous les champs ci-dessus, le statut hospitalisé ou sorti, la date de sortie réelle), `Patient` (identité).

**Use cases** : `AdmitPatient`, `UpdateStay`, `ChangeBed`, `SetPriority`, `SetExpectedDischargeDate`, `DischargePatient`, `GetStay`, `GetArchivedStays`, `SearchStays`.

**Qui peut s'en servir** : MD, MCS, Superviseur, Médecin, Médecin interne pour créer et modifier. Infirmier en lecture.

**Dépend de** : `ward` (lits), `users` (médecin responsable). **Utilisée par** : `vitals`, `handover`, `lab`, `alerts`.

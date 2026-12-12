# Feature `audit`

*Code : `lib/features/audit/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : savoir **qui a modifié quoi, et quand**, et **qui a ouvert quel dossier**.

**Ce qu'elle fait**
- **Historique d'une fiche patient** : chaque modification avec son auteur, sa date, l'ancienne et la nouvelle valeur.
- **Historique général**, filtrable par personne, par patient et par période.
- **Consultations d'un dossier** : qui l'a ouvert, quand, quel onglet, depuis quel appareil ; exports et impressions compris. Recherche par personne : quels dossiers un compte a ouverts. Voir [securite.md](../securite.md) §11.2.
- **Enregistre chaque ouverture** de dossier (`record_access_logs`), sans doublon pour une même personne pendant 30 min.
- Aucune autre saisie : les modifications sont **lues dans le journal** de `sync`.

**Écrans** : historique d'une fiche (onglet de la fiche patient, avec « Consultations du dossier »), historique général, consultations par personne.

**Données** : `AuditEntry` (élément modifié, champ, ancienne valeur, nouvelle valeur, auteur, date), construit à partir des `Operation` de `sync`. `RecordAccess` (patient, compte, appareil, date, onglet ou export).

**Use cases** : `GetStayHistory`, `GetAuditLog`, `LogRecordAccess`, `GetRecordAccesses`, `GetAccessesByAccount`.

**Qui peut s'en servir** : MD, MCS, Superviseur pour tout l'établissement. Médecin et Médecin interne pour leur service. Les **consultations de dossier** : MD et MCS par défaut (permission `audit.access.read`).

**Dépend de** : `sync`, `users` (noms des auteurs).

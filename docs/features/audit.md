# Feature `audit`

*Code : `lib/features/audit/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : savoir **qui a modifié quoi, et quand**.

**Ce qu'elle fait**
- **Historique d'une fiche patient** : chaque modification avec son auteur, sa date, l'ancienne et la nouvelle valeur.
- **Historique général**, filtrable par personne, par patient et par période.
- Aucune saisie : tout est **lu dans le journal** de `sync`.

**Écrans** : historique d'une fiche (onglet de la fiche patient), historique général.

**Données** : `AuditEntry` (élément modifié, champ, ancienne valeur, nouvelle valeur, auteur, date), construit à partir des `Operation` de `sync`.

**Use cases** : `GetStayHistory`, `GetAuditLog`.

**Qui peut s'en servir** : MD, MCS, Superviseur pour tout l'établissement. Médecin et Médecin interne pour leur service.

**Dépend de** : `sync`, `users` (noms des auteurs).

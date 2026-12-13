# Feature `audit`

*Code : `lib/features/audit/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : savoir **qui a modifié quoi, et quand**, et **qui a ouvert quel dossier**.

**Ce qu'elle fait**
- **Historique d'une fiche patient** : chaque modification avec son auteur, sa date, l'ancienne et la nouvelle valeur.
- **Historique général**, filtrable par personne, par patient et par période.
- **Consultations d’un dossier** : compte, date, contexte enregistré et appareil, avec recherche par personne. Les contextes d’onglets, d’export et d’impression sont prévus dans la table mais leurs actions ne sont pas encore instrumentées. Voir [securite.md](../securite.md) §11.2.
- **Lit les ouvertures enregistrées** dans `record_access_logs`. La création de la trace passe par `PatientsLocalDataSource.openFile` puis `LocalWriter.logAccess`, avec fusion des ouvertures `file` du même compte et patient pendant 30 min.
- Aucune autre saisie : les modifications sont **lues dans le journal** de `sync`.

**Écrans** : historique d'une fiche (onglet de la fiche patient, avec « Consultations du dossier »), historique général, consultations par personne.

**Données** : `AuditData`, `AuditEvent` et `AuditFilter`, construits à partir de `ops` et `record_access_logs`.

**Use cases présents** : `GetAuditData`, `GetAuditLog`, `GetStayHistory`, `GetRecordAccesses`, `GetAccessesByAccount`.

**Qui peut s'en servir** : MD, MCS, Superviseur pour tout l'établissement. Médecin et Médecin interne pour leur service. Les **consultations de dossier** : MD et MCS par défaut (permission `audit.access.read`).

**Dépend de** : `sync`, `users` (noms des auteurs).

## Branchement local

Les écrans lisent SQLite : `ops` pour les modifications, `record_access_logs`
pour les consultations. Les opérations de synchronisation de cette dernière
sont exclues du journal des modifications. Chaque lecture applique le périmètre
des services du compte et les filtres par compte, patient, séjour ou période.
Les use cases contrôlent séparément `audit.read` et `audit.access.read`.

Les phrases françaises sont produites à partir de la table et de l’action.
Les anciennes valeurs sont reconstruites en rejouant les opérations antérieures
de la ligne ; une valeur antérieure absente du journal local n’est pas inventée.
Seuls les champs explicitement affichables sont présentés (aucun secret de compte).
L’auteur et l’appareil restent identifiables par leur identifiant si leur fiche
n’est pas encore disponible localement. La date HLC de l’action et la date de
réception par le serveur sont distinctes.

Le bloc écoute `WatchClinicalChanges`, relit après une saisie et efface les
données précédentes lors d’un changement de session ou de dossier. Les filtres
proposent les consultations et la recherche par compte ; l’ouverture des dossiers
continue d’être tracée par les points d’entrée cliniques et `LocalWriter.logAccess`.

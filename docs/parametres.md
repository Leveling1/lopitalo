# Paramètres et actualisation locale

Les réglages de l’établissement sont écrits dans SQLite par `LocalWriter`,
puis annoncés aux blocs par `ClinicalContext`. Ils sont utilisables sans réseau,
avant leur synchronisation.

- `ClinicalChange.data` recharge les données déjà affichées, y compris les
  rôles et services proposés dans Personnel et les priorités des dossiers,
  admissions, plans des lits et alertes.
- Une modification des rôles ou services annonce aussi `ClinicalChange.access`.
  `SessionCubit` relit alors la session locale : droits, nom du rôle et services
  accessibles. Le rechargement de session actualise la navigation et les blocs.
- Les objets `Equatable` doivent inclure les couleurs et détails d’alarme
  affichés. Sans ces champs, une lecture à jour peut être considérée identique
  et ne pas reconstruire l’interface.

Dans Paramètres, **Services** permet de créer un service de soins ou un plateau
technique, puis de modifier son nom et son nom court. Son identifiant reste
stable ; son type reste inchangé après création. Ces actions exigent
`organization.manage`, dans les règles d’accès de l’interface et le use case.
Les créations et modifications passent par le journal local existant.

**Salles et lits** conserve son écran de gestion et propose un sélecteur du
service de soins. Les salles et lits restent attachés aux identifiants des
services. L’entrée « Réglages de sécurité » est retirée ; le verrou du téléphone
reste disponible dans « Mon compte ».

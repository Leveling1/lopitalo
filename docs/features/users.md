# Feature `users`

*Code : `lib/features/users/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : gérer le personnel de l'établissement et ce que chacun a le droit de faire.

**Ce qu'elle fait**
- **Créer un compte** : nom, postnom (facultatif), prénom, rôle, service(s). Nom, postnom et prénom forment l’identifiant de connexion. L'application donne un **code d'activation** (valable 7 jours, à usage unique) : la personne choisit ensuite son propre mot de passe. Voir [securite.md](../securite.md) §4.2.
- **Suspendre ou réactiver** un compte, générer un nouveau code pour l’activation ou la réinitialisation. La suspension demande une confirmation dans une feuille du bas ; la réactivation est immédiate.
- **Changer le rôle ou les services** d’un compte existant (`UpdateStaffAssignment`) : le formulaire est prérempli avec le rôle et les services actuels. Un compte a un seul rôle ; aucun service choisi donne accès à tous les services. On ne change ni son propre rôle ni celui du propriétaire. Les liens retirés sont supprimés logiquement et un lien déjà connu est réactivé, avec des opérations signées.
- **Liste du personnel**, filtrable par service et par rôle.
- **Rôles et droits** : chaque rôle a une liste de permissions et un périmètre (son service seulement, ou tous les services).

**Écrans** : liste du personnel, fiche d'un membre du personnel (création et modification).

**Données** : `StaffData`, `StaffMember`, `NewStaff` et `IssuedCode` ; comptes, rôles et rattachements lus dans SQLite.

**Use cases présents** : `GetStaffData`, `CreateStaffAccount`, `IssueActivationCode`, `PublishStaffInvitation`, `SetAccountSuspended`, `UpdateStaffAssignment`, `FilterStaff`.

**Qui peut s’en servir** : comptes ayant `users.manage`, selon leur périmètre ; les intitulés MD/MCS du tableau sont une proposition historique.

**Droits de l'hôpital pilote**
| Action | MD | MCS | Superviseur | Médecin | Médecin interne | Infirmier | Laborantin |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| Gérer les comptes | ✅ | ✅ | | | | | |
| Voir les patients | tous services | tous services | tous services | son service | son service | son service | examens seulement |
| Admettre, modifier, faire sortir | ✅ | ✅ | ✅ | ✅ | ✅ | | |
| Saisir des signes vitaux | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | |
| Demander un examen | ✅ | ✅ | ✅ | ✅ | ✅ | | |
| Saisir un résultat d'examen | | | | | | | ✅ |

> À valider avec le client.

Le personnel, les rôles et services viennent de SQLite. Le code de six caractères n’est montré en clair qu’à sa génération ; seule son empreinte SHA-256 salée est stockée localement. L’écran propose la publication d’une invitation distante et affiche ses erreurs ; le nouveau téléphone sans base nécessite Internet pour ce parcours. L’enrôlement Wi-Fi conserve un protocole distinct et hors ligne. « Partager l’invitation » ouvre la fenêtre de partage du téléphone (`share_plus`) : WhatsApp, e-mail, SMS ou toute autre app installée. Le message, préparé par `IssuedCode.shareMessage`, contient le prénom, le code d’invitation, sa validité, le code de l’établissement et l’identifiant, sans donnée de patient ; le code passe donc par l’app choisie, ce qui est accepté car il est à usage unique et expire. « Renvoyer l’invitation » n’est pas proposé ; un nouveau code ou une republication passe par les actions du bloc. Voir [activation-personnel.md](../activation-personnel.md).

## Réactivation

Une personne suspendue puis réactivée garde son accès : la réactivation se fonde
sur `activated_at`, et non plus sur la présence d'un mot de passe local. Un nouveau
code met `activated_at` à vide ; la personne active alors un nouveau téléphone
avec ce code. L'ancien appareil n'est pas révoqué automatiquement.

# Feature `users`

*Code : `lib/features/users/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : gérer le personnel de l'établissement et ce que chacun a le droit de faire.

**Ce qu'elle fait**
- **Créer un compte** : nom, prénom, rôle, service(s). L'application donne un **code d'activation** (valable 7 jours, à usage unique) : la personne choisit ensuite son propre mot de passe. Voir [securite.md](../securite.md) §4.2.
- **Modifier** le rôle ou les services, **désactiver** un compte (on ne le supprime jamais, pour garder l'historique), **réinitialiser** un mot de passe.
- **Liste du personnel**, filtrable par service et par rôle.
- **Rôles et droits** : chaque rôle a une liste de permissions et un périmètre (son service seulement, ou tous les services).

**Écrans** : liste du personnel, fiche d'un membre du personnel (création et modification).

**Données** : `User` (id, nom, prénom, rôle, services, actif), `Role` (nom, permissions, périmètre).

**Use cases** : `CreateUser`, `UpdateUser`, `DeactivateUser`, `ResetPassword`, `GetUsers`, `GetRoles`, `HasPermission`.

**Qui peut s'en servir** : **MD** et **MCS** uniquement.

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

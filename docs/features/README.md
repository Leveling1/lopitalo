# Lopitalo — Les features

Chaque feature de `lib/features/` a son propre fichier dans ce dossier, qui décrit ce qu'elle doit faire : ses écrans, ses données, ses use cases, et qui peut s'en servir.

Les règles de code (architecture, UI, performance) sont dans [AGENTS.md](../../AGENTS.md). Le contexte et les décisions sont dans [analyse-technique.md](../analyse-technique.md).

---

## Vue d'ensemble

| Feature | En une phrase |
|---|---|
| [`splash`](splash.md) | Afficher le logo au démarrage et décider où aller ensuite |
| [`sync`](sync.md) | Faire fonctionner l'appli sans internet et partager les données entre téléphones et avec le serveur |
| [`auth`](auth.md) | Se connecter, même hors ligne, et déverrouiller l'appli |
| [`home`](home.md) | Accueil après connexion : ce qui demande de l'attention maintenant, et navigation vers les autres features |
| [`users`](users.md) | Gérer les comptes du personnel et leurs rôles |
| [`ward`](ward.md) | Gérer les services, salles et lits, et afficher le plan des lits |
| [`patients`](patients.md) | Admettre, suivre et faire sortir les patients hospitalisés |
| [`vitals`](vitals.md) | Saisir les signes vitaux et la glycémie, et afficher les courbes |
| [`handover`](handover.md) | Préparer la relève de garde : transmissions, surveillance et priorités |
| [`lab`](lab.md) | Demander des examens, gérer les urgences, saisir et transmettre les résultats |
| [`alerts`](alerts.md) | Prévenir le personnel au bon moment (alarmes et rappels) |
| [`audit`](audit.md) | Montrer qui a modifié quoi, et quand |

**Règles communes à toutes les features**
- **Tout marche sans internet.** Chaque feature lit et écrit dans la base locale du téléphone. C'est `sync` qui partage ensuite les données.
- **Chaque modification enregistre son auteur et sa date** (utilisé par `audit`).
- **Rien n'est propre à un hôpital dans le code.** Les services, salles, lits et rôles sont des **données**, créées lors de l'installation dans le centre.
- Les droits indiqués dans chaque fichier sont ceux de l'**hôpital pilote** (tableau complet dans [users.md](users.md)). Rôles : Médecin Directeur (**MD**), Médecin Chef de Staff (**MCS**), **Superviseur**, **Médecin**, **Médecin interne**, **Infirmier**, **Laborantin**.

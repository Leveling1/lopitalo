# Lopitalo — Les features

Chaque feature de `lib/features/` a son propre fichier dans ce dossier, qui décrit son fonctionnement actuel et ses limites : ses écrans, ses données, ses use cases, et qui peut s'en servir.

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
| [`audit`](audit.md) | Montrer les modifications et consultations de dossier |
| [`settings`](settings.md) | Régler salles, priorités, rôles, gardes et taille du texte |

**Règles communes à toutes les features**
- **Tout marche sans internet.** Chaque feature lit et écrit dans la base locale du téléphone. C'est `sync` qui partage ensuite les données.
- **Chaque modification enregistre son auteur et sa date** (utilisé par `audit`).
- **Rien n'est propre à un hôpital dans le code.** Les services, salles, lits et rôles sont des **données**, créées lors de l'installation dans le centre.
- Les droits sont contrôlés par permissions et périmètres, jamais par nom de métier. Les tableaux MD/MCS conservés dans les fiches sont des propositions métier historiques, pas les rôles automatiquement installés. Le modèle actuel propose Administrateur, Médecin, Infirmier, Laborantin et Direction.

Les features cliniques, audit, settings et sync utilisent les données locales réelles. Les fichiers de contenu encore nommés `onboarding_fixtures.dart` et `establishment_fixtures.dart` fournissent des textes ou un brouillon initial ; ils ne représentent pas des dossiers patients de démonstration. Les dépendances entre features indiquées ici sont fonctionnelles ; le partage technique passe par `domain/` ou les services de `core/`.

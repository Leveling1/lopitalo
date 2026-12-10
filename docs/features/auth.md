# Feature `auth`

*Code : `lib/features/auth/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : identifier la personne qui utilise le téléphone, même sans internet.

**Ce qu'elle fait**
- **Activation d'un compte sur un téléphone.** Le compte a été créé par le MD ou le MCS (`users`). Le téléphone récupère le compte (par le Wi-Fi local, un QR code ou internet), puis la personne **choisit son propre mot de passe**.
- **Connexion hors ligne** : le mot de passe est vérifié sur le téléphone, sans serveur.
- **Code PIN ou empreinte** pour rouvrir l'appli rapidement. **Verrouillage automatique** après quelques minutes sans activité.
- **Déconnexion.**
- Fournit à toute l'appli **qui est connecté** : son rôle et son ou ses services.

**Écrans** : activation, connexion, création et saisie du code PIN.

**Données** : `Session` (utilisateur connecté, rôle, services, téléphone), identifiants stockés en local de façon sécurisée (jamais le mot de passe en clair).

**Use cases** : `ActivateAccount`, `Login`, `SetPin`, `UnlockWithPin`, `UnlockWithBiometrics`, `Logout`, `GetCurrentSession`.

**Dépend de** : `users` (les comptes), `sync` (récupérer le compte sur un nouveau téléphone).

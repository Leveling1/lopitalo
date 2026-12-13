# Feature `auth`

*Code : `lib/features/auth/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : identifier la personne qui utilise le téléphone, même sans internet.

**Inscription du propriétaire** : la préparation du formulaire reste locale. La création du compte exige internet et passe par le serveur ; si la confirmation d’e-mail est activée, le code reçu doit être validé avant de terminer. L’établissement et la session sont ensuite installés sur le téléphone pour permettre l’utilisation hors ligne. Une erreur réseau conserve le brouillon sans annoncer une inscription réussie. Le serveur doit être configuré au lancement avec `SUPABASE_URL` et `SUPABASE_PUBLISHABLE_KEY` via les paramètres `--dart-define` (valeurs jamais committées).

**Ce qu'elle fait**
- **Activation d'un compte sur un téléphone.** Le compte a été créé par le MD ou le MCS (`users`). Le téléphone récupère le compte (par le Wi-Fi local, un QR code ou internet), puis la personne **choisit son propre mot de passe**.
- **Connexion hors ligne** : le mot de passe est vérifié sur le téléphone, sans serveur.
- **Déverrouillage par le verrou du téléphone** (code, schéma, empreinte ou visage) pour rouvrir l'appli. Pas de PIN propre à l'appli. Un téléphone sans verrou d'écran ne peut pas ouvrir les données. **Verrouillage automatique** après quelques minutes sans activité et dès que l'appli passe en arrière-plan. Détail : [securite.md](../securite.md) §4.4.
- **Déconnexion.**
- Fournit à toute l'appli **qui est connecté** : son rôle et son ou ses services.

**Écrans** : activation, connexion, déverrouillage (fenêtre du système du téléphone).

**Données** : `Session` (utilisateur connecté, rôle, services, téléphone), identifiants stockés en local de façon sécurisée (jamais le mot de passe en clair).

**Use cases** : `ActivateAccount`, `Login`, `UnlockWithDeviceLock`, `Logout`, `GetCurrentSession`.

**Dépend de** : `users` (les comptes), `sync` (récupérer le compte sur un nouveau téléphone).

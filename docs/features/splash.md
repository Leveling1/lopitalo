# Feature `splash`

*Code : `lib/features/splash/` · Index : [README.md](README.md) · Règles de code : [AGENTS.md](../../AGENTS.md)*

**Rôle** : premier écran affiché au lancement.

**Ce qu'elle fait**
- Affiche le logo Lopitalo animé (déjà fait).
- Pendant l'animation, prépare l'appli : ouverture de la base locale, lecture de la session.
- Envoie ensuite vers le bon écran :
  - appareil non rattaché → bienvenue, inscription ou rejoindre un établissement ;
  - appareil rattaché sans session utilisable → connexion (`auth`) ;
  - compte activé mais appli verrouillée → déverrouillage par le verrou du téléphone (`auth`) ;
  - session valide → accueil (`home`).

**Dépend de** : `auth` (état de la session). **Mène vers** : `auth`, `home`.

La destination est fournie par `GetStartPoint` (`welcome`, `signIn`, `unlock`, `home`). Le splash affiche l’animation ; les décisions de session et d’ouverture de base appartiennent aux services d’authentification.

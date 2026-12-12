---
version: alpha
name: Lopitalo
description: Identité visuelle de Lopitalo, application de suivi des patients hospitalisés pour le personnel soignant. Bleu ciel, blanc, orange ; lisibilité maximale.
colors:
  primary: "#2BA3E3"
  secondary: "#FF7A1A"
  surface: "#FFFFFF"
  on-surface: "#0B2E4F"
  on-surface-variant: "#46607A"
  link: "#0A6FB0"
  surface-container: "#E6F5FD"
  secondary-container: "#FFF1E6"
  outline: "#CFE6F5"
  priority-standard: "#5A6475"
  priority-watch: "#F5B700"
  priority-urgent: "#C8211F"
  error-container: "#FCE9E8"
typography:
  display-sm:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 42px
    fontWeight: 800
    lineHeight: 1.1
  headline-md:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 30px
    fontWeight: 800
    lineHeight: 1.2
  headline-sm:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 24px
    fontWeight: 800
    lineHeight: 1.25
  title-lg:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 21px
    fontWeight: 700
    lineHeight: 1.3
  title-md:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 17px
    fontWeight: 600
    lineHeight: 1.4
  body-lg:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 17px
    fontWeight: 400
    lineHeight: 1.55
  body-md:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 16px
    fontWeight: 400
    lineHeight: 1.5
  body-sm:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 15px
    fontWeight: 400
    lineHeight: 1.45
  label-lg:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 17px
    fontWeight: 600
    lineHeight: 1.2
  label-md:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 15px
    fontWeight: 700
    lineHeight: 1.3
  label-sm:
    fontFamily: Atkinson Hyperlegible Next
    fontSize: 14px
    fontWeight: 600
    lineHeight: 1.3
  vitals-md:
    fontFamily: Atkinson Hyperlegible Mono
    fontSize: 17px
    fontWeight: 500
    lineHeight: 1.3
rounded:
  sm: 8px
  md: 12px
  lg: 16px
  full: 999px
spacing:
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
motion:
  standard:
    duration: 200ms
    timingFunction: ease-out
  alarm-pulse:
    duration: 1200ms
    timingFunction: ease-in-out
components:
  app-bar:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-surface}"
    typography: "{typography.title-lg}"
    height: 56px
  button-primary:
    backgroundColor: "{colors.secondary}"
    textColor: "{colors.on-surface}"
    typography: "{typography.label-lg}"
    rounded: "{rounded.md}"
    height: 48px
    padding: 16px
  button-secondary:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.on-surface}"
    typography: "{typography.label-lg}"
    rounded: "{rounded.md}"
    height: 48px
    padding: 16px
  link:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.link}"
    typography: "{typography.label-lg}"
  card:
    backgroundColor: "{colors.surface-container}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.md}"
    padding: 16px
  caption:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.on-surface-variant}"
    typography: "{typography.body-sm}"
  highlight:
    backgroundColor: "{colors.secondary-container}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.md}"
  divider:
    backgroundColor: "{colors.outline}"
    height: 1px
  chip-priority-standard:
    backgroundColor: "{colors.priority-standard}"
    textColor: "{colors.surface}"
    typography: "{typography.label-md}"
    rounded: "{rounded.sm}"
  chip-priority-watch:
    backgroundColor: "{colors.priority-watch}"
    textColor: "{colors.on-surface}"
    typography: "{typography.label-md}"
    rounded: "{rounded.sm}"
  chip-priority-urgent:
    backgroundColor: "{colors.priority-urgent}"
    textColor: "{colors.surface}"
    typography: "{typography.label-md}"
    rounded: "{rounded.sm}"
  badge:
    backgroundColor: "{colors.secondary}"
    textColor: "{colors.on-surface}"
    typography: "{typography.label-sm}"
    rounded: "{rounded.full}"
  alarm-banner:
    backgroundColor: "{colors.on-surface}"
    textColor: "{colors.surface}"
    typography: "{typography.body-md}"
    rounded: "{rounded.md}"
  alarm-soft:
    backgroundColor: "{colors.error-container}"
    textColor: "{colors.on-surface}"
    rounded: "{rounded.md}"
  vitals:
    backgroundColor: "{colors.surface-container}"
    textColor: "{colors.on-surface}"
    typography: "{typography.vitals-md}"
---

# Lopitalo — système de design

Ce fichier décrit l'identité visuelle de Lopitalo pour les personnes et les agents qui écrivent l'interface. Les valeurs exactes sont dans l'en-tête YAML ; le texte explique quand et pourquoi les utiliser. L'implémentation Flutter est dans `lib/core/themes/` (voir la dernière section). Les planches de travail sont sur la [toile de design](https://claude.ai/artifact/Ri1dQcEMdYFDvhQt74qc22) (direction E).

## Overview

Lopitalo sert au personnel soignant (médecins, internes, infirmiers, laborantins, direction) à suivre les patients hospitalisés, souvent sans réseau, sur des téléphones d'entrée de gamme, parfois en plein soleil ou de nuit pendant les gardes.

Le design poursuit un seul objectif : **qu'on ne lise jamais mal une information**. Une dose, un numéro de lit ou une constante mal lus peuvent mettre un patient en danger. D'où :

- une police conçue pour distinguer chaque caractère ;
- des contrastes forts (4,5:1 minimum pour tout texte) ;
- des couleurs de priorité qui diffèrent aussi par la clarté, pas seulement par la teinte ;
- des écrans calmes : peu d'effets, peu de couleurs à la fois, l'orange réservé à ce qui demande une action.

Ton : rassurant, moderne, sobre. Ni « startup » ni administration.

**Logo** : le monogramme « Lo ». Un L blanc et un rond orange sur un carré bleu ciel aux coins arrondis (rayon 26/120). Lu autrement : un patient allongé dans son lit. Sur fond sombre, le L devient bleu ciel. Le nom s'écrit **« Lopitalo »** et reprend le logo : le « L » est exactement le L du logo (aussi haut que le « l » de la police), « opital » est en Atkinson Hyperlegible Next 800, et le « o » final est le rond orange du logo, à la taille d'un « o » (rayon 0,267 de la taille de police). Ne jamais l'écrire en simple texte : utiliser le widget `LopitaloName` (`lib/core/widgets/lopitalo_name.dart`), qui partage sa mise en page avec l'écran de démarrage. Sur bleu ciel, le nom est blanc : c'est un logotype, exempté des règles de contraste du texte (ne jamais écrire de texte courant en blanc sur bleu ciel). Géométrie (carré de 120) : L = `M30 24 H52 V68 H96 V90 H48 A18 18 0 0 1 30 72 Z`, rond orange centré en (76, 44), rayon 16.

| Fichier | Usage |
|---|---|
| `assets/logo/lopitalo-icon.svg` | icône complète, sur fond clair |
| `assets/logo/lopitalo-mark-on-sky.svg` | glyphe seul, L blanc, sur bleu ciel |
| `assets/logo/lopitalo-mark-on-dark.svg` | glyphe seul, L bleu ciel, sur bleu marine |
| `assets/logo/app_icon.png` | source 1024 px des icônes d'app (fond bord à bord, la plateforme arrondit) |
| `assets/logo/app_icon_foreground.png` | premier plan de l'icône adaptative Android (glyphe dans la zone sûre) |

Les icônes Android, iOS, web, Windows et macOS sont générées depuis ces sources par `dart run flutter_launcher_icons` (réglages dans `flutter_launcher_icons.yaml`). Dans l'app, le logo est dessiné en vectoriel par `LopitaloLogo` et `LopitaloWordmark` (`lib/core/widgets/lopitalo_logo.dart`). Zone de protection autour du logo : au moins un quart de sa taille. Ne pas déformer, recolorer, ni changer la place du rond.

## Colors

- **Bleu ciel** (`primary`) : couleur de marque. Icône, barre d'application, grands aplats. Le texte posé dessus est toujours **bleu marine** : le blanc n'atteint que 2,8:1.
- **Orange** (`secondary`) : l'action principale de l'écran (un seul bouton orange par écran), badges, rond du logo. Texte dessus : bleu marine (5,3:1). Ne jamais l'utiliser pour signaler un danger : c'est le rôle du rouge.
- **Blanc** (`surface`) : fond de l'application.
- **Bleu marine** (`on-surface`) : tout le texte principal, les icônes, le fond des bandeaux d'alarme et le mode sombre.
- **Texte secondaire** (`on-surface-variant`) : légendes, métadonnées (6,5:1 sur blanc).
- **Bleu lien** (`link`) : liens et texte bleu sur fond blanc (5,4:1). Le bleu ciel n'est jamais utilisé pour du texte.
- **Ciel clair** (`surface-container`) : cartes, listes, zones sélectionnées.
- **Orange clair** (`secondary-container`) : mise en avant douce, indicateur de navigation.
- **Contour** (`outline`) : bordures et séparateurs.

### Priorités et alarmes

| Niveau | Jeton | Texte dessus | Usage |
|---|---|---|---|
| Standard | `priority-standard` | blanc | patient stable |
| À surveiller | `priority-watch` | bleu marine | surveillance rapprochée |
| Prioritaire | `priority-urgent` | blanc | patient prioritaire, alarmes, erreurs |

Ces trois couleurs sont des **valeurs par défaut**. Les niveaux de priorité (nom, couleur, ordre) viennent du profil de chaque établissement (voir `docs/architecture-modulaire.md`). Une couleur fournie par un établissement doit respecter les mêmes contrastes. La couleur n'est jamais le seul signal : le nom du niveau est toujours écrit dans la pastille.

## Typography

Une seule famille, **Atkinson Hyperlegible Next**, dessinée par le Braille Institute pour les lecteurs malvoyants : I, l et 1, ou O et 0, ont des formes nettement différentes. Les constantes vitales, doses et numéros utilisent **Atkinson Hyperlegible Mono**, dont les chiffres ont tous la même largeur et s'alignent en colonnes.

Pourquoi pas Lexend : ses gains de vitesse de lecture viennent d'un seul essai de sa créatrice, sans réplication indépendante, et elle vise la lecture de paragraphes. Lopitalo affiche surtout des valeurs courtes. Comme la meilleure police varie d'un lecteur à l'autre (Wallace et al., ACM TOCHI 2022), l'app pourra proposer un réglage de taille de texte, et Lexend en option.

| Jeton | Taille / interligne | Graisse | Usage |
|---|---|---|---|
| `display-sm` | 42 / 1,1 | 800 | grands chiffres d'un tableau de bord |
| `headline-md` | 30 / 1,2 | 800 | titre d'écran |
| `headline-sm` | 24 / 1,25 | 800 | titre de section |
| `title-lg` | 21 / 1,3 | 700 | barre d'app, titre d'une feuille |
| `title-md` | 17 / 1,4 | 600 | titre d'une ligne ou d'une carte (nom du patient) |
| `body-lg` | 17 / 1,55 | 400 | texte courant par défaut |
| `body-md` | 16 / 1,5 | 400 | texte dense (listes) |
| `body-sm` | 15 / 1,45 | 400 | légendes, métadonnées |
| `label-lg` | 17 / 1,2 | 600 | boutons |
| `label-md` | 15 / 1,3 | 700 | pastilles de priorité |
| `label-sm` | 14 / 1,3 | 600 | navigation (onglet actif) |
| `vitals-md` | 17 / 1,3 | 500 (Mono) | constantes, doses, numéros ; 700 pour une valeur hors norme (en rouge) |

### Hiérarchie : un seul gras par ligne

Le gras est un **signal**, pas le style par défaut. Les deux polices sont variables, et chaque rôle a sa graisse :

| Graisse | Rôle |
|---|---|
| 400 | texte, valeurs, métadonnées, onglets et entrées de navigation inactifs |
| 500 | étiquettes (âge, médecin, état), puces, libellés de champs, onglet inactif, liens discrets, valeurs en Mono |
| 600 | titre d'une ligne ou d'une carte, boutons, onglet actif |
| 700 | titres de section (19 px) et de barre, pastilles de priorité, numéro de lit, valeurs hors norme, badges |
| 800 | titre d'écran (onboarding, grands titres), rare |

Dans une ligne ou une carte, seul le titre est appuyé ; ce qui l'accompagne (étiquettes, valeurs, raison) reste plus léger, sauf une alerte en rouge. Un titre de section est un cran au-dessus des cartes qu'il regroupe (19 / 700 contre 17 / 600).

Règles : rien sous 14 px ; pas de graisse inférieure à 400 ; pas d'italique ni de majuscules pour le texte courant ; respecter la taille de police du système (pas de `textScaler` figé).

## Layout

- Grille d'espacement de 4 px : `xs` 4, `sm` 8, `md` 16, `lg` 24, `xl` 32.
- Marges d'écran : 16 px sur téléphone, 24 px sur tablette.
- Espace entre cartes d'une liste : 12 px ; padding interne des cartes : 16 à 18 px.
- Cibles tactiles : **48 px minimum** (gants, mains pressées, écrans peu précis).
- Une carte de lit se lit de haut en bas : lit et priorité, puis dossier et médecin, puis constantes, puis actions.

## Elevation & Depth

Design plat. Pas d'ombres portées sur les cartes : la hiérarchie vient des fonds (blanc → ciel clair), des contours (`outline`, 1 à 1,5 px) et du contraste. Seuls les éléments qui flottent au-dessus du contenu (feuille modale, menu, snackbar) peuvent porter une ombre légère.

## Shapes

Coins arrondis, jamais d'angles vifs : `sm` 8 px (pastilles, champs secondaires), `md` 12 px (boutons, cartes, champs), `lg` 16 px (feuilles, grandes zones), `full` pour les badges. L'icône de l'app suit le rayon 26/120 du logo.

## Motion

Peu de mouvement. Transitions de 200 ms en `ease-out` pour les changements d'état.

**Écran de démarrage** (`lib/features/splash/`) : l'écran natif (fond bleu ciel, monogramme de 112 dp au centre, généré par `dart run flutter_native_splash:create` depuis `flutter_native_splash.yaml`) laisse la place, sans coupure, à une animation Flutter de 1,5 s :

| Temps | Ce qui se passe |
|---|---|
| 0–300 ms | le monogramme Lo reste seul au centre |
| 300–750 ms | le L rétrécit et glisse à sa place de première lettre, sans changer de forme (`easeInOutCubic`) |
| 450–1 150 ms | le rond part de sa place dans le logo, décrit un arc et grossit jusqu'à devenir le « o » final (`easeInOutCubic`) |
| 600–1 225 ms | « opital » apparaît lettre par lettre derrière le rond (250 ms chacune, décalage 75 ms, légère montée) |
| 1 225–1 500 ms | le nom reste affiché |
| + 400 ms | fondu vers l'écran suivant, fond blanc |

Si l'initialisation de l'app est plus longue, le nom reste affiché jusqu'à ce qu'elle soit finie (`SplashScreen.ready`). Avec « réduire les animations », le nom s'affiche directement, 600 ms, sans mouvement.

L'animation avance image par image, de 50 ms au plus entre deux images (`SplashScreen.maxFrameStepMs`), et ne démarre qu'après la première image affichée. Au démarrage, surtout en debug, Android bloque parfois l'affichage plusieurs secondes et garde son propre écran de démarrage par-dessus l'app : une animation réglée sur l'horloge se jouerait alors en cachette, et on n'en verrait que la fin.

Autre exception : l'alarme d'un patient prioritaire non vu peut pulser (`alarm-pulse`, 1 200 ms) tant qu'elle n'est pas prise en compte. Respecter le réglage « réduire les animations » du système : dans ce cas, pas de pulsation, la couleur et le texte suffisent.

## Voice & Content Strategy

- Vouvoiement implicite, phrases courtes, verbes d'action : « Saisir les constantes », « Voir le dossier », « Envoyer au labo ».
- Majuscule seulement au premier mot des titres et boutons.
- Termes du métier tels qu'ils sont utilisés dans l'établissement (ils viennent du profil d'établissement : « interne », « MS », noms des salles).
- Nombres au format français : virgule décimale (37,8 °C), espace avant les unités, 24 h (22 h 30).
- Unités toujours affichées à côté de la valeur ; l'unité de glycémie vient du profil (g/L, mg/dL ou mmol/L).
- Alarmes : dire quoi, qui et depuis quand. « Non vu depuis 42 min · Lit 12 ». Jamais seulement « Alerte ».
- États vides et erreurs : dire ce qui se passe et quoi faire. Hors ligne n'est pas une erreur : « Enregistré sur ce téléphone, partagé dès qu'un collègue est à portée ».

## Components

- **Barre d'app** : fond bleu ciel, titre bleu marine `title-lg`, hauteur 56 px.
- **Bouton principal** : orange, texte bleu marine, 48 px de haut, coins 12 px. Un seul par écran.
- **Bouton secondaire** : fond blanc, contour bleu marine de 2 px, texte bleu marine.
- **Lien / bouton texte** : bleu lien.
- **Carte de lit** : fond ciel clair, sans ombre ; titre `title-lg`, pastille de priorité en haut à droite, constantes en `vitals-md`.
- **Pastille de priorité** : couleur du niveau, nom écrit en toutes lettres, `label-md`, coins 8 px.
- **Badge** : orange, texte bleu marine, forme pilule.
- **Bandeau d'alarme** : fond bleu marine, texte blanc, icône cloche orange ou rouge. Version douce : fond `error-container`, texte bleu marine.
- **Champ de saisie** : fond blanc, contour 1,5 px `outline`, focus 2 px bleu lien, erreur rouge prioritaire.
- **Navigation basse** : fond blanc, indicateur orange clair, icônes bleu marine.

## Do's and Don'ts

- À faire : texte bleu marine sur le bleu ciel et l'orange.
- À faire : écrire le nom du niveau de priorité, en plus de sa couleur.
- À faire : afficher constantes et doses en Atkinson Hyperlegible Mono, avec leur unité.
- À faire : garder des cibles tactiles de 48 px minimum.
- À ne pas faire : texte blanc sur bleu ciel ou sur orange.
- À ne pas faire : utiliser l'orange pour un danger, ou le rouge pour une action normale.
- À ne pas faire : plusieurs boutons orange sur le même écran.
- À ne pas faire : coder en dur les couleurs ou les noms des priorités : ils viennent du profil d'établissement.
- À ne pas faire : dégradés, ombres décoratives, emoji dans l'interface.

## Implementation (Flutter)

| DESIGN.md | Flutter |
|---|---|
| `colors.*` | `AppColors` (`lib/core/themes/app_colors.dart`) |
| `typography.*` | `AppFonts.textTheme()` et `AppFonts.vitals()` (`lib/core/themes/app_fonts.dart`) |
| `rounded.*`, composants | `AppTheme.light` (`lib/core/themes/app_theme.dart`) |
| Logo | `LopitaloLogo`, `LopitaloWordmark` (`lib/core/widgets/lopitalo_logo.dart`), `LopitaloName` (`lib/core/widgets/lopitalo_name.dart`) |

Correspondance des styles de texte : `display-sm` → `displaySmall`, `headline-md` → `headlineMedium`, `title-lg` → `titleLarge`, `body-lg` → `bodyLarge`, `label-lg` → `labelLarge`, etc.

Les polices sont **incluses dans l'app** et déclarées dans `pubspec.yaml` (section `fonts:`), sans package : l'app n'a jamais besoin du réseau pour afficher son texte. Fichiers dans `assets/fonts/`, avec les licences OFL des deux familles, qui apparaissent dans l'écran des licences de l'app (`main.dart`). Noms de famille : `AppFonts.family` et `AppFonts.monoFamily`.

Chaque famille est une **police variable** (`AtkinsonHyperlegibleNext-Variable.ttf`, `AtkinsonHyperlegibleMono-Variable.ttf`, axe `wght` de 200 à 800), déclarée dans `pubspec.yaml` pour chaque graisse utilisée : Next **400, 500, 600, 700, 800** ; Mono **400, 500, 600, 700**. La graisse se règle toujours avec `AppFonts.weight()` ou `style.withWeight()`, qui fixent à la fois `fontWeight` et l'axe `wght` : un simple `copyWith(fontWeight: …)` ne change pas le dessin des lettres. Le test `test/theme_fonts_test.dart` vérifie que le thème n'utilise que des graisses déclarées et que l'axe suit la graisse.

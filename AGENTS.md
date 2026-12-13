# AGENTS.md — Lopitalo

Ce fichier donne les règles aux agents IA (Claude Code, Codex, Cursor, Copilot…) qui travaillent sur ce dépôt. Pour la présentation du projet, voir [README.md](README.md). Pour l'identité visuelle, voir [DESIGN.md](DESIGN.md).

## Contexte (à garder en tête pour chaque choix)

- Application Flutter pour **suivre les patients hospitalisés**. Elle est utilisée par le **personnel de l'hôpital** (médecins, infirmiers, laborantins, direction), jamais par les patients.
- Elle tourne sur des **téléphones Android d'entrée de gamme**, dans des hôpitaux où **le réseau est rare ou absent**.
- **Hors ligne d'abord** : chaque fonction doit marcher sans internet. L'interface lit et écrit en local, et la synchronisation se fait en arrière-plan.
- **Supabase est provisoire.** Il sera remplacé par un backend développé par nous. Le code métier ne doit jamais dépendre directement de Supabase.
- L'application doit pouvoir servir à **d'autres hôpitaux organisés différemment**. Ne pas écrire en dur des services, rôles ou salles propres à un hôpital.

Décisions et contexte détaillés : [docs/analyse-technique.md](docs/analyse-technique.md).

## Commandes

```bash
flutter pub get                          # installer les dépendances
dart format .                            # formater
flutter analyze                          # analyse statique
flutter test                             # tests
flutter run                              # lancer l'application

clean_structure feature --name <nom>     # créer une feature (obligatoire, voir plus bas)
# Si la commande est introuvable : dart run clean_structure feature --name <nom>
#   ou l'installer une fois avec : dart pub global activate clean_structure

dart run flutter_launcher_icons          # après une modification de l'icône
dart run flutter_native_splash:create    # après une modification de l'écran de lancement natif
```

### Avant de rendre un travail
1. `dart format .`
2. `flutter analyze` : **aucune erreur ni warning** dans les fichiers modifiés
3. `flutter test` : tous les tests passent
4. Aucun fichier de `presentation/` ne dépasse **300 lignes**

## Architecture

Architecture **par feature**, Clean Architecture, state management **Bloc**.

### Créer une feature
- Toujours avec `clean_structure feature --name <nom_de_la_feature>`, jamais à la main. Nom en `snake_case` et en anglais (`patients`, `lab`, `vitals`).
- Ensuite :
  1. enregistrer ses dépendances dans `lib/core/di/service_locator.dart` ;
  2. ajouter ses routes dans `lib/core/routes/app_router.dart` ;
  3. ajouter ses blocs globaux, s'il y en a, dans `lib/core/bloc/bloc_scope.dart`.
- Garder la structure générée : `data/data_sources/{local_datasource,remote_datasource}`, `data/models`, `data/repositories`, `domain/{entities,repositories,usecases}`, `presentation/{bloc,screens,widgets}`.

### Règles entre les couches
- Les dépendances vont dans un seul sens : `presentation → domain ← data`.
- **`domain/` est du Dart pur** : pas d'import de `flutter`, de `supabase`, ni de `data/`.
- **Erreurs** : les exceptions (`lib/core/errors/exeptions.dart`) restent dans `data/`. Les repositories renvoient `Either<Failure, T>` (`dartz`, voir `lib/core/errors/failure.dart`). Les blocs ne manipulent que des `Failure`.
- La logique métier passe par un **use case** qui étend `UseCase<Type, Params>` (`lib/core/usecases/usecase.dart`).
- **Injection** (`get_it`, instance `sl`) : `registerFactory` pour les blocs, `registerLazySingleton` pour les use cases, repositories et datasources.
- **Hors ligne d'abord** : les repositories lisent et écrivent dans le **datasource local**. Le datasource distant ne sert qu'à la synchronisation.
- **Supabase n'est importé que dans `data/data_sources/remote_datasource/`.** Nulle part ailleurs.
- **Une feature n'importe pas le `data/` ou le `presentation/` d'une autre feature.** Partager via `domain/` ou via `lib/core/`.

### Séparation stricte entre UI et logique métier
- Un écran ou un widget **affiche l'état du bloc et lui envoie des events**. Rien d'autre.
- **Interdit dans `presentation/screens/` et `presentation/widgets/`** :
  - appeler un repository, un use case, un datasource ou Supabase ;
  - faire un calcul ou une règle métier (priorité, alerte, validation métier, date de sortie…) ;
  - utiliser `setState` pour un état métier.
- `setState` et les `StatefulWidget` restent permis pour l'**état purement visuel** : animation, champ de texte, onglet sélectionné.
- Le bloc appelle les use cases. Il ne connaît pas les widgets (ni `BuildContext`, ni `Navigator`).

## Interface

- **Réutiliser avant de créer.** Avant d'écrire un widget, chercher dans `lib/core/widgets/` s'il existe déjà.
  - S'il n'existe pas et peut servir à **plusieurs features**, le créer dans `lib/core/widgets/`.
  - S'il est propre à **une seule feature**, le créer dans `features/<feature>/presentation/widgets/`.
- **Un composant qui apparaît deux fois va dans `lib/core/widgets/`** (sous-dossiers par famille : `buttons/`, `forms/`, `data/`, `overlays/`, `navigation/`, `layout/`, `charts/`…). Il est **interdit** de recoder dans un écran un composant qui existe déjà : feuille du bas (`AppSheet`), carte (`AppCard`), bouton (`AppButton`), barre du haut, ligne de liste (`ListRow`), etc.
- **Animations réutilisables dans `lib/core/animations/`** : appui (`press/`, `Pressable`), défilement, transitions de page (`AppPageTransitions`, utilisées par le routeur), entrée des feuilles, durées et courbes (`AppMotion`). Un écran n'écrit pas sa propre animation si l'une d'elles convient.
- **Droits dans l'interface : toujours par `lib/core/access/app_access.dart`.** Un bouton, une entrée de menu ou un lien vers une action protégée s'affiche avec `AccessGate`, `context.allows(AppAction.x)` ou `context.canOpen(route)` (`lib/core/widgets/access/`). Un écran ne teste jamais une permission ni le nom d'un rôle. Un nouvel écran protégé s'ajoute dans `AccessRules.routes`.
- **Effet d'appui sur tout ce qui est cliquable** : boutons, cartes, lignes, puces, interrupteurs, cases, onglets, entrées de navigation passent par `Pressable` (léger enfoncement). Pas de `GestureDetector` ni d'`InkWell` nu pour un appui ; une ligne de tableau (`AppTable`) prend un fond bleu clair pendant l'appui.
- **Chaque page est un `Scaffold`, créé par `AppPage`** (`lib/core/widgets/layout/app_shell.dart`). On utilise ses emplacements, jamais une structure faite à la main :
  - `appBar` : une vraie `AppBar` — `AppTopBar` (téléphone, tablette), `MainTopBar` (écran principal, choisit la barre selon la taille), `DesktopTopBar` (ordinateur), `AppSearchBar` (recherche) ; sans barre de titre, `AppStatusBar` ;
  - `bottomNavigationBar` : le pied de la page (`FormFooter`…) ou, pour un écran principal (`AppPage(navigation: true)`), la barre du bas de l'application ;
  - `floatingActionButton` : le bouton flottant.
- **Barres du système (heure, batterie, navigation d'Android) réglées par l'`AppBar`** (`systemOverlayStyle`, styles dans `AppSystemBars`) : la couleur de l'`AppBar` passe sous l'heure, le bas de la page sous la navigation d'Android. Pas d'`AnnotatedRegion` ni de `SystemChrome` dans un écran.
- **Couleurs : toujours par le thème.**
  - La palette complète est dans `lib/core/themes/app_colors.dart`.
  - Les écrans et widgets n'utilisent **jamais** `AppColors` ni une couleur écrite en dur (`Color(0x…)`, `Colors.…`) : ils passent par le thème, `context.palette` (rôles : `ink`, `action`, `surface`, `urgent`…) et `context.text` pour les styles de texte.
  - Le style des composants (boutons, champs, feuilles, barres) est réglé dans `app_theme.dart`, qui lit `app_colors.dart`.
  - Pour l'instant, **thème clair uniquement**.
- **Dimensions : toujours `AppDimens`** (`lib/core/themes/app_diemens.dart`). Marges des pages, padding des boutons, hauteurs, rayons, tailles d'icônes, largeurs de panneaux : aucune valeur numérique en dur dans un écran ou un widget. `app_theme.dart` lit aussi ses dimensions dans `AppDimens`. Une valeur manquante s'ajoute dans `AppDimens`, dans le groupe de son écran.
- **Coins en squircle partout** : `AppShapes.box(...)` ou `RoundedSuperellipseBorder`, jamais un simple `BorderRadius.circular` sur une surface.
- **Icônes : SVG de `assets/icons/`**, affichées par `AppIcon` (`AppIcons`). Pleines (`solid/`) partout ; en contour (`outline/`) seulement pour une entrée de navigation non choisie. Pas d'`Icons.…` de Material.
- **Trois tailles d'écran** (`AppLayout.of(context)` : téléphone, tablette, ordinateur). Chaque écran prévoit les trois :
  - téléphone : barre du bas sur les onglets principaux, aucune sur un écran secondaire (flèche de retour) ;
  - tablette : barre du bas en portrait, rail à gauche en paysage ; souvent deux panneaux (`SplitPanes`) ;
  - ordinateur : menu latéral toujours visible, barre du haut de bureau, tableaux et panneaux.
- **Les maquettes Version 3 ne sont plus la référence** (toile « Lopitalo — maquettes des écrans »), sauf si le propriétaire du projet les cite pour une demande précise. Un écran suit la demande, [DESIGN.md](DESIGN.md), le thème et les composants existants de l'application.
- Les choix visuels (couleurs de priorité, typographie Atkinson Hyperlegible) suivent [DESIGN.md](DESIGN.md).
- **300 lignes maximum** par fichier dans `presentation/`. Pour découper, créer des **classes de widgets** et non des méthodes `_buildXxx()`.
- Textes affichés en **français**. Identifiants du code (classes, variables, fichiers) en **anglais**. Commentaires en français.
- Accessibilité : zones tactiles d'au moins 48 dp, et respect du réglage de taille du texte du téléphone (ne pas bloquer `textScaler`).

## Performance

L'application doit rester fluide sur un téléphone Android d'entrée de gamme.
- Constructeurs `const` partout où c'est possible.
- Listes longues (lits, patients, relevés, examens) : `ListView.builder` ou `SliverList`, jamais une `Column` avec tous les éléments.
- Limiter les reconstructions : `buildWhen`, `listenWhen` ou `BlocSelector`, et placer les `BlocBuilder` le plus bas possible dans l'arbre.
- Rien de coûteux dans `build()` : pas de tri, filtre ou parsing. Ça se fait dans le bloc ou le use case.
- Recherche et filtres : attendre que l'utilisateur ait fini de taper avant de lancer le filtre (debounce, environ 300 ms).
- Les requêtes vers la base locale et la synchronisation ne doivent jamais bloquer l'interface.
- Libérer les ressources : `dispose()` des contrôleurs, `close()` des streams et des blocs.
- Pas de nouveau package sans raison claire. L'APK doit rester léger.

## Tests

- Les **use cases** et les **blocs** ont des tests unitaires.
- Les tests sont dans `test/`, au même chemin que le fichier testé (`lib/features/x/...` → `test/features/x/...`).
- Les tests de widgets sont réservés aux écrans critiques.
- Données de test **fictives uniquement**.

## Git

- Une branche par travail : `feature/<nom>`, `fix/<nom>`, `docs/<nom>`. Pas de commit direct sur `main`.
- Messages au format **Conventional Commits**, en français : `feat(lab): rappel des examens urgents`, `fix(patients): …`.
- Un commit = un changement cohérent. Format, analyse et tests passent avant de committer.

## Limites

### ✅ Toujours
- Lancer format, analyze et test avant de rendre un travail.
- Créer les features avec `clean_structure`.
- Réutiliser les widgets et les thèmes de `lib/core/`.
- Mettre à jour `docs/` ou ce fichier quand une décision d'architecture change.

### ⚠️ Demander d'abord
- Ajouter, retirer ou mettre à jour une dépendance dans `pubspec.yaml`.
- Modifier `android/`, `ios/`, ou les fichiers de configuration natifs (icône, écran de lancement).
- Modifier le schéma, les migrations ou les règles de sécurité Supabase.
- Modifier un fichier existant de `lib/core/` (en ajouter un nouveau dans `lib/core/widgets/` ne demande pas d'accord).
- Renommer des fichiers ou des classes existants. Les noms générés contiennent des fautes connues (`constatns.dart`, `exeptions.dart`, `app_diemens.dart`) : on les garde tant qu'il n'y a pas d'accord.
- Supprimer des fichiers.

### 🚫 Jamais
- Committer une clé, un mot de passe ou un fichier `.env` (URL et clés Supabase comprises).
- Utiliser des **données de patients réelles** (noms, diagnostics…) dans le code, les tests, les exemples ou les captures.
- Appeler Supabase en dehors de `data/data_sources/remote_datasource/`.
- Mettre de la logique métier dans un écran ou un widget.
- Pousser sur `main`, ou réécrire l'historique Git (`push --force`).
- Écrire en dur des services, rôles, salles ou lits propres à un hôpital.

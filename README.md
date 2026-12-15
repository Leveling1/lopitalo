# Lopitalo

Application mobile et web pour **suivre les patients** d'un établissement de santé, **qu'ils soient hospitalisés ou non**. Chaque patient a un dossier qui garde l'historique de sa santé. Elle est conçue pour les établissements où le réseau est rare ou absent.

Elle s'adresse au **personnel de l'établissement** : médecins, médecins internes, infirmiers, laborantins, superviseurs et direction. Les patients n'utilisent pas l'application.

> Projet Young Solver. Premier déploiement prévu : un hôpital général (chirurgie, médecine interne, pédiatrie, gynéco-obstétrique et laboratoire). Démo prévue le 14 janvier 2027.

---

## Fonctionnalités

- **Plan des lits** : occupation par salle, priorité de chaque patient, médecin responsable, date de sortie prévue, indicateurs du service
- **Dossier patient** : identité, antécédents, maladies diagnostiquées et historique de santé, que le patient soit hospitalisé ou non
- **Hospitalisation** : admission, diagnostic, conduite à tenir, surveillance, transmissions, sortie et archives
- **Signes vitaux et glycémie** : saisie des relevés et **courbes** sur tout le suivi du patient
- **Laboratoire** : demande d'examens, examens urgents, saisie des résultats par les laborantins
- **Alarmes** :
  - patient prioritaire non vu (délai choisi pour chaque patient) ;
  - date de sortie dépassée ;
  - rappel au labo toutes les 10 min pour un examen urgent sans résultat ;
  - résultat disponible.
- **Comptes et rôles** : chacun voit son service, la direction voit tout. Les comptes sont créés par le Médecin Directeur et le Médecin Chef de Staff.
- **Historique** : qui a modifié quoi, et quand

## Principes

1. **Hors ligne d'abord** : l'application marche entièrement sans internet. Les données sont partagées entre les téléphones proches (réseau local), puis envoyées au serveur dès qu'une connexion est disponible.
2. **Indépendante du backend** : on utilise **Supabase** pour le prototype, puis on passera à un **backend développé par nous**. Le code métier ne dépend jamais directement de Supabase.
3. **Modulaire** : l'application est découpée en features indépendantes. Elle doit pouvoir être déployée dans d'autres hôpitaux qui ont une organisation différente.

## Stack

| Rôle | Outil |
|---|---|
| Application | Flutter (Android, iOS, web) |
| Architecture | Feature-first, Clean Architecture, générée avec [`clean_structure`](https://pub.dev/packages/clean_structure) |
| State management | [`flutter_bloc`](https://pub.dev/packages/flutter_bloc) |
| Injection de dépendances | [`get_it`](https://pub.dev/packages/get_it) |
| Navigation | [`go_router`](https://pub.dev/packages/go_router) |
| Gestion des erreurs | [`dartz`](https://pub.dev/packages/dartz) (`Either<Failure, T>`) |
| Backend (prototype) | Supabase |

## Structure du projet

```
lib/
├── core/                    # Code partagé par toutes les features
│   ├── bloc/                # BlocObserver, BlocScope (providers globaux)
│   ├── constants/
│   ├── di/                  # service_locator.dart (get_it)
│   ├── enums/
│   ├── errors/              # Exceptions (data) et Failures (domain)
│   ├── extensions/
│   ├── routes/              # AppRouter (go_router)
│   ├── services/
│   ├── themes/              # Couleurs, polices, dimensions, thème
│   └── usecases/            # Classe de base UseCase
├── features/
│   └── <feature>/
│       ├── data/
│       │   ├── data_sources/
│       │   │   ├── local_datasource/
│       │   │   └── remote_datasource/
│       │   ├── models/
│       │   └── repositories/      # Implémentations
│       ├── domain/
│       │   ├── entities/
│       │   ├── repositories/      # Interfaces
│       │   └── usecases/
│       └── presentation/
│           ├── bloc/              # <feature>_bloc / _event / _state
│           ├── screens/
│           └── widgets/
└── main.dart
```

Une couche ne dépend que de la couche en dessous : `presentation → domain ← data`. La couche `domain` est du Dart pur : pas de Flutter, pas de Supabase.

## Démarrer

### Prérequis
- Flutter (stable), Dart SDK `^3.12.2`
- Android Studio ou Xcode, et un appareil ou un émulateur

### Installation
```bash
git clone <url-du-depot>
cd lopitalo
flutter pub get
flutter run
```

### Commandes utiles
```bash
flutter analyze          # analyse statique
flutter test             # tests
flutter build apk        # APK Android
```

### Créer une nouvelle feature
```bash
dart pub global activate clean_structure
clean_structure feature --name <nom_de_la_feature>
```
Ensuite :
1. Enregistrer ses dépendances dans `lib/core/di/service_locator.dart`.
2. Ajouter ses routes dans `lib/core/routes/app_router.dart`.

## Documentation

| Document | Contenu |
|---|---|
| [docs/analyse-initiale.md](docs/analyse-initiale.md) | Contexte du projet, besoins exprimés, analyse du POC |
| [docs/analyse-technique.md](docs/analyse-technique.md) | Décisions, rôles, synchronisation hors ligne, architecture |
| [docs/architecture-modulaire.md](docs/architecture-modulaire.md) | Pistes pour rendre l'application paramétrable par établissement |
| [docs/modele-de-donnees.md](docs/modele-de-donnees.md) | Toutes les tables, la séparation des établissements, les comptes et le n° de dossier provisoire |
| [Autorisations et notifications](docs/autorisations-et-notifications.md) | Accès du téléphone, synchronisation en arrière-plan, vérification des notifications ciblées |
| [docs/securite.md](docs/securite.md) | Toute la sécurité : comptes, rôles, appareils, chiffrement, captures d'écran, échanges, serveur, traçabilité |

## Licence

Propriétaire — © Young Solver. Tous droits réservés.

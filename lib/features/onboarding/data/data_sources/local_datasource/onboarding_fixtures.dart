import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';

/// Pages de l'onboarding.
abstract final class OnboardingFixtures {
  static const data = OnboardingContent(
    pages: [
      OnboardingPage(
        illustration: OnboardingIllustration.beds,
        title: 'Tous vos patients, lit par lit',
        description:
            'Le plan des lits montre qui est hospitalisé, où, et avec quelle '
            'priorité.',
      ),
      OnboardingPage(
        illustration: OnboardingIllustration.alerts,
        title: 'Aucune urgence oubliée',
        description:
            'Patient non vu, examen urgent : la bonne personne est prévenue '
            "jusqu'à ce que ce soit fait.",
      ),
      OnboardingPage(
        illustration: OnboardingIllustration.offline,
        title: 'Même sans réseau',
        description:
            "Tout reste sur le téléphone. Les appareils du service s'échangent "
            'les données.',
      ),
      OnboardingPage(
        illustration: OnboardingIllustration.establishment,
        title: 'Pour chaque établissement',
        description:
            'Chaque hôpital décrit ses services, ses lits et ses rôles. '
            "L'application s'y adapte.",
      ),
    ],
  );
}

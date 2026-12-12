import 'package:equatable/equatable.dart';

/// Illustration animée d'une page de l'onboarding.
enum OnboardingIllustration { beds, alerts, offline, establishment }

/// Une page de présentation de l'application.
class OnboardingPage extends Equatable {
  const OnboardingPage({
    required this.illustration,
    required this.title,
    required this.description,
  });

  final OnboardingIllustration illustration;
  final String title;
  final String description;

  @override
  List<Object?> get props => [illustration, title, description];
}

/// Contenu de l'onboarding : les pages, dans l'ordre.
class OnboardingContent extends Equatable {
  const OnboardingContent({required this.pages});

  final List<OnboardingPage> pages;

  @override
  List<Object?> get props => [pages];
}

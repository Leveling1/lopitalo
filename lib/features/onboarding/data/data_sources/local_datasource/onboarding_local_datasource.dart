import 'package:lopitalo/features/onboarding/data/data_sources/local_datasource/onboarding_fixtures.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';

/// Base locale de la feature « Onboarding ».
///
/// Pour l'instant, renvoie des données fictives ([OnboardingFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class OnboardingLocalDataSource {
  Future<OnboardingContent> readOnboardingContent() async =>
      OnboardingFixtures.data;
}

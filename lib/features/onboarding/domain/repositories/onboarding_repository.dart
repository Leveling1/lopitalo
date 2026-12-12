import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';

/// Accès aux données de la feature « Onboarding ».
abstract class OnboardingRepository {
  /// Lit les données depuis la base locale (hors ligne d'abord).
  Future<Either<Failure, OnboardingContent>> getOnboardingContent();
}

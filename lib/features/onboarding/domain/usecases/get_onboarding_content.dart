import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/domain/repositories/onboarding_repository.dart';

/// Lit les données affichées par la feature « Onboarding ».
class GetOnboardingContent extends UseCase<OnboardingContent, NoParams> {
  GetOnboardingContent(this._repository);

  final OnboardingRepository _repository;

  @override
  Future<Either<Failure, OnboardingContent>> call(NoParams params) =>
      _repository.getOnboardingContent();
}

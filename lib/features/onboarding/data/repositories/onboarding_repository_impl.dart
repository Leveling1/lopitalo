import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/onboarding/data/data_sources/local_datasource/onboarding_local_datasource.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/domain/repositories/onboarding_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class OnboardingRepositoryImpl implements OnboardingRepository {
  OnboardingRepositoryImpl(this._local);

  final OnboardingLocalDataSource _local;

  @override
  Future<Either<Failure, OnboardingContent>> getOnboardingContent() async {
    try {
      return Right(await _local.readOnboardingContent());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}

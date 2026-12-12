import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/onboarding/data/data_sources/local_datasource/onboarding_fixtures.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:lopitalo/features/onboarding/domain/usecases/get_onboarding_content.dart';

class _FakeRepository implements OnboardingRepository {
  _FakeRepository(this.result);

  final Either<Failure, OnboardingContent> result;
  int calls = 0;

  @override
  Future<Either<Failure, OnboardingContent>> getOnboardingContent() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(OnboardingFixtures.data));
    final result = await GetOnboardingContent(repository)(NoParams());
    expect(
      result,
      const Right<Failure, OnboardingContent>(OnboardingFixtures.data),
    );
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetOnboardingContent(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, OnboardingContent>(failure));
  });
}

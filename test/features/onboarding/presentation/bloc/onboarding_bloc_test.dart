import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/onboarding/data/data_sources/local_datasource/onboarding_fixtures.dart';
import 'package:lopitalo/features/onboarding/domain/entities/onboarding_content.dart';
import 'package:lopitalo/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:lopitalo/features/onboarding/domain/usecases/get_onboarding_content.dart';
import 'package:lopitalo/features/onboarding/presentation/bloc/onboarding_bloc.dart';

class _FakeRepository implements OnboardingRepository {
  _FakeRepository(this.result);

  final Either<Failure, OnboardingContent> result;

  @override
  Future<Either<Failure, OnboardingContent>> getOnboardingContent() async =>
      result;
}

OnboardingBloc _bloc(Either<Failure, OnboardingContent> result) =>
    OnboardingBloc(GetOnboardingContent(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(OnboardingFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(OnboardingFixtures.data));
    bloc.add(const OnboardingRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const OnboardingState(status: LoadStatus.loading),
        const OnboardingState(
          status: LoadStatus.success,
          data: OnboardingFixtures.data,
        ),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const OnboardingRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(
        OnboardingState(status: LoadStatus.failure, failure: failure),
      ),
    );
    await bloc.close();
  });
}

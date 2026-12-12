import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_fixtures.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/repositories/settings_repository.dart';
import 'package:lopitalo/features/settings/domain/usecases/get_settings_data.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';

class _FakeRepository implements SettingsRepository {
  _FakeRepository(this.result);

  final Either<Failure, SettingsData> result;

  @override
  Future<Either<Failure, SettingsData>> getSettingsData() async => result;
}

SettingsBloc _bloc(Either<Failure, SettingsData> result) =>
    SettingsBloc(GetSettingsData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(SettingsFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(SettingsFixtures.data));
    bloc.add(const SettingsRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const SettingsState(status: LoadStatus.loading),
        const SettingsState(
          status: LoadStatus.success,
          data: SettingsFixtures.data,
        ),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const SettingsRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(SettingsState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}

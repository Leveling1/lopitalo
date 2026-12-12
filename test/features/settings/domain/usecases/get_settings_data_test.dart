import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_fixtures.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/repositories/settings_repository.dart';
import 'package:lopitalo/features/settings/domain/usecases/get_settings_data.dart';

class _FakeRepository implements SettingsRepository {
  _FakeRepository(this.result);

  final Either<Failure, SettingsData> result;
  int calls = 0;

  @override
  Future<Either<Failure, SettingsData>> getSettingsData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(SettingsFixtures.data));
    final result = await GetSettingsData(repository)(NoParams());
    expect(result, const Right<Failure, SettingsData>(SettingsFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetSettingsData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, SettingsData>(failure));
  });
}

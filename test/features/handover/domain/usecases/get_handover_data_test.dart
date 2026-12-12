import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_fixtures.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';
import 'package:lopitalo/features/handover/domain/usecases/get_handover_data.dart';

class _FakeRepository implements HandoverRepository {
  _FakeRepository(this.result);

  final Either<Failure, HandoverData> result;
  int calls = 0;

  @override
  Future<Either<Failure, HandoverData>> getHandoverData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(HandoverFixtures.data));
    final result = await GetHandoverData(repository)(NoParams());
    expect(result, const Right<Failure, HandoverData>(HandoverFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetHandoverData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, HandoverData>(failure));
  });
}

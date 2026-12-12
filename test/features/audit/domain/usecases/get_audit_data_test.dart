import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_fixtures.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';

class _FakeRepository implements AuditRepository {
  _FakeRepository(this.result);

  final Either<Failure, AuditData> result;
  int calls = 0;

  @override
  Future<Either<Failure, AuditData>> getAuditData() async {
    calls++;
    return result;
  }
}

void main() {
  test('renvoie les données du repository', () async {
    final repository = _FakeRepository(const Right(AuditFixtures.data));
    final result = await GetAuditData(repository)(NoParams());
    expect(result, const Right<Failure, AuditData>(AuditFixtures.data));
    expect(repository.calls, 1);
  });

  test("transmet l'échec du repository", () async {
    final failure = CasheFailure();
    final result = await GetAuditData(_FakeRepository(Left(failure)))(
      NoParams(),
    );
    expect(result, Left<Failure, AuditData>(failure));
  });
}

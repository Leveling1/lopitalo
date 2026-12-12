import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_fixtures.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';

class _FakeRepository implements AuditRepository {
  _FakeRepository(this.result);

  final Either<Failure, AuditData> result;

  @override
  Future<Either<Failure, AuditData>> getAuditData() async => result;
}

AuditBloc _bloc(Either<Failure, AuditData> result) =>
    AuditBloc(GetAuditData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(AuditFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(AuditFixtures.data));
    bloc.add(const AuditRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const AuditState(status: LoadStatus.loading),
        const AuditState(status: LoadStatus.success, data: AuditFixtures.data),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const AuditRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(AuditState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}

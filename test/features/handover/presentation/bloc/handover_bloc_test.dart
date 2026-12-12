import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_fixtures.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';
import 'package:lopitalo/features/handover/domain/usecases/get_handover_data.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';

class _FakeRepository implements HandoverRepository {
  _FakeRepository(this.result);

  final Either<Failure, HandoverData> result;

  @override
  Future<Either<Failure, HandoverData>> getHandoverData() async => result;
}

HandoverBloc _bloc(Either<Failure, HandoverData> result) =>
    HandoverBloc(GetHandoverData(_FakeRepository(result)));

void main() {
  test("commence à l'état initial", () {
    final bloc = _bloc(const Right(HandoverFixtures.data));
    expect(bloc.state.status, LoadStatus.initial);
    bloc.close();
  });

  test('charge les données', () async {
    final bloc = _bloc(const Right(HandoverFixtures.data));
    bloc.add(const HandoverRequested());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        const HandoverState(status: LoadStatus.loading),
        const HandoverState(
          status: LoadStatus.success,
          data: HandoverFixtures.data,
        ),
      ]),
    );
    await bloc.close();
  });

  test("signale l'échec", () async {
    final failure = CasheFailure();
    final bloc = _bloc(Left(failure));
    bloc.add(const HandoverRequested());
    await expectLater(
      bloc.stream,
      emitsThrough(HandoverState(status: LoadStatus.failure, failure: failure)),
    );
    await bloc.close();
  });
}

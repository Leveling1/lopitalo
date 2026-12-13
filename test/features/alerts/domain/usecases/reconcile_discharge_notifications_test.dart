import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/alerts/domain/repositories/discharge_notifications_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_discharge_notifications.dart';

class _Repository implements DischargeNotificationsRepository {
  Either<Failure, Unit> result = const Right(unit);
  @override
  Future<Either<Failure, Unit>> reconcile() async => result;
}

void main() {
  test('le cas d’usage conserve les échecs métier du dépôt', () async {
    final repository = _Repository();
    final run = ReconcileDischargeNotifications(repository);
    expect((await run(NoParams())).isRight(), isTrue);
    repository.result = const Left(StorageFailure());
    expect((await run(NoParams())).isLeft(), isTrue);
  });
}

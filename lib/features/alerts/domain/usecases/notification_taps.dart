import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/notification_target.dart';
import '../repositories/notification_taps_repository.dart';

/// Annonce les notifications touchées.
class WatchNotificationTaps {
  const WatchNotificationTaps(this._repository);
  final NotificationTapsRepository _repository;

  Stream<NotificationTarget> call() => _repository.watch();
}

/// Ouvre le dossier visé par une notification, si le compte y a droit.
class OpenNotificationTarget extends UseCase<bool, NotificationTarget> {
  OpenNotificationTarget(this._repository, this._current);
  final NotificationTapsRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, bool>> call(NotificationTarget target) async {
    final denied = _current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    // Téléphone partagé : la notification d'un collègue n'ouvre rien.
    if (_current.value.accountId != target.accountId) return const Right(false);
    return _repository.open(target);
  }
}

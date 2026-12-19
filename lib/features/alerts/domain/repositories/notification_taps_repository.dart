import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import '../entities/notification_target.dart';

abstract class NotificationTapsRepository {
  /// Notifications touchées, y compris celle qui a lancé l'application.
  Stream<NotificationTarget> watch();

  /// Prépare le dossier visé. `false` : il n'est pas destiné à ce compte, ou
  /// n'est plus accessible.
  Future<Either<Failure, bool>> open(NotificationTarget target);
}

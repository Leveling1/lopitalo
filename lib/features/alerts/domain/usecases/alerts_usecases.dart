import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';

/// Base commune : un dépôt et le compte connecté.
abstract class _AlertsUseCase<T, P> extends UseCase<T, P> {
  _AlertsUseCase(this.repository, this.current);

  final AlertsRepository repository;
  final CurrentAccountHolder current;
}

/// Lit les alertes du service. Paramètre : alerte détaillée.
class GetAlertsData extends _AlertsUseCase<AlertsData, String?> {
  GetAlertsData(super.repository, super.current);

  @override
  Future<Either<Failure, AlertsData>> call(
    String? selectedId, {
    bool hospital = false,
  }) async {
    final denied = current.deniedUnless({
      Permissions.patientRead,
      Permissions.labRead,
    });
    if (denied != null) return Left(denied);
    return repository.getAlertsData(selectedId, hospital: hospital);
  }
}

/// « Marquer vu » depuis une alerte.
class MarkAlertSeen extends _AlertsUseCase<Unit, AlertItem> {
  MarkAlertSeen(super.repository, super.current);

  @override
  Future<Either<Failure, Unit>> call(AlertItem alert) async {
    final denied = current.deniedUnless({
      Permissions.vitalsWrite,
      Permissions.careWrite,
    });
    if (denied != null) return Left(denied);
    if (alert.kind != AlertKind.notSeen) {
      return const Left(ValidationFailure('Cette alerte ne se marque pas vu.'));
    }
    return repository.markSeen(alert);
  }
}

/// Ouvre le patient d'une alerte.
class OpenAlert extends _AlertsUseCase<Unit, AlertItem> {
  OpenAlert(super.repository, super.current);

  @override
  Future<Either<Failure, Unit>> call(AlertItem alert) async {
    final denied = current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return repository.open(alert);
  }
}

/// « Marquer reçu » depuis le rappel d'un examen urgent.
class ReceiveUrgentExam extends _AlertsUseCase<Unit, ExamReminder> {
  ReceiveUrgentExam(super.repository, super.current);

  @override
  Future<Either<Failure, Unit>> call(ExamReminder reminder) async {
    final denied = current.deniedUnless({Permissions.labResultWrite});
    if (denied != null) return Left(denied);
    return repository.receiveExam(reminder);
  }
}

/// « Rappeler dans 10 min ».
class SnoozeAlert extends _AlertsUseCase<Unit, (String, int)> {
  SnoozeAlert(super.repository, super.current);

  @override
  Future<Either<Failure, Unit>> call((String, int) params) async {
    final denied = current.deniedUnless({Permissions.patientRead});
    if (denied != null) return Left(denied);
    return repository.snooze(params.$1, params.$2);
  }
}

class NewReminder extends Equatable {
  const NewReminder({
    required this.text,
    required this.dueAt,
    this.admissionId,
    this.repeatMin,
    this.recipient = ReminderRecipient.team,
  });

  final String text;
  final String? admissionId;
  final DateTime dueAt;
  final int? repeatMin;
  final ReminderRecipient recipient;

  @override
  List<Object?> get props => [text, dueAt, repeatMin, recipient, admissionId];
}

/// Crée un rappel pour le séjour choisi, sinon celui du patient ouvert.
class CreateReminder extends _AlertsUseCase<Unit, NewReminder> {
  CreateReminder(super.repository, super.current);

  @override
  Future<Either<Failure, Unit>> call(NewReminder reminder) async {
    final denied = current.deniedUnless({Permissions.careWrite});
    if (denied != null) return Left(denied);
    final text = reminder.text.trim();
    if (text.isEmpty) {
      return const Left(ValidationFailure('Écrivez le rappel.'));
    }
    return repository.createReminder(
      admissionId: reminder.admissionId,
      text: text,
      dueAt: reminder.dueAt,
      repeatMin: reminder.repeatMin,
      recipient: reminder.recipient,
    );
  }
}

/// Active ou coupe une règle ; une règle verrouillée reste active.
class SetAlertRule extends _AlertsUseCase<Unit, AlertSetting> {
  SetAlertRule(super.repository, super.current);

  @override
  Future<Either<Failure, Unit>> call(AlertSetting setting) async {
    final denied = current.deniedUnless(
      setting.deviceLocal
          ? {Permissions.patientRead, Permissions.labRead}
          : {Permissions.alarmsManage},
    );
    if (denied != null) return Left(denied);
    if (setting.locked || setting.id.isEmpty) {
      return const Left(ValidationFailure('Ce réglage ne peut pas changer.'));
    }
    if (setting.deviceLocal) {
      return repository.setDeviceSetting(setting.id, !setting.value);
    }
    return repository.setRule(setting.id, !setting.value);
  }
}

/// Prochaine occurrence de l'heure choisie sur cet appareil.
class ResolveReminderTime extends UseCase<DateTime, (int, int)> {
  ResolveReminderTime({DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DateTime Function() _now;
  @override
  Future<Either<Failure, DateTime>> call((int, int) clock) async {
    final now = _now();
    var date = DateTime(now.year, now.month, now.day, clock.$1, clock.$2);
    if (!date.isAfter(now)) {
      date = DateTime(now.year, now.month, now.day + 1, clock.$1, clock.$2);
    }
    return Right(date);
  }
}

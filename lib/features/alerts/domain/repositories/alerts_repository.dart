import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/alerts/domain/entities/alerts_data.dart';

/// Destinataire d'un rappel.
enum ReminderRecipient { team, me, myRole }

/// Accès aux données de la feature « Alertes ».
abstract class AlertsRepository {
  /// Alertes calculées depuis la base locale ; [selectedId] : alerte
  /// détaillée.
  Future<Either<Failure, AlertsData>> getAlertsData(
    String? selectedId, {
    bool hospital = false,
  });

  /// « Marquer vu » le patient d'une alerte « non vu ».
  Future<Either<Failure, Unit>> markSeen(AlertItem alert);

  /// Ouvre le dossier du patient ; un résultat ouvert est traité.
  Future<Either<Failure, Unit>> open(AlertItem alert);

  /// Examen urgent reçu au laboratoire.
  Future<Either<Failure, Unit>> receiveExam(ExamReminder reminder);

  /// Cache l'alerte sur ce téléphone pendant [minutes].
  Future<Either<Failure, Unit>> snooze(String alertId, int minutes);

  /// Rappel pour le séjour choisi, sinon celui du dossier ouvert.
  Future<Either<Failure, Unit>> createReminder({
    String? admissionId,
    required String text,
    required DateTime dueAt,
    required int? repeatMin,
    required ReminderRecipient recipient,
  });

  /// Préférence locale de son ou de vibration de cet appareil.
  Future<Either<Failure, Unit>> setDeviceSetting(String key, bool enabled);

  /// Active ou coupe une règle d'alerte de l'établissement.
  Future<Either<Failure, Unit>> setRule(String ruleId, bool enabled);
}

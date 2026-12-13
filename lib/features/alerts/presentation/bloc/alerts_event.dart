part of 'alerts_bloc.dart';

sealed class AlertsEvent extends Equatable {
  const AlertsEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class AlertsRequested extends AlertsEvent {
  const AlertsRequested({this.reset = false, this.hospital});

  final bool? hospital;

  /// Autre session : les données précédentes sont oubliées d'abord.
  final bool reset;

  @override
  List<Object?> get props => [reset, hospital];
}

/// Onglet « À traiter » ou « Traitées ».
final class AlertsTabChanged extends AlertsEvent {
  const AlertsTabChanged({required this.handled});

  final bool handled;

  @override
  List<Object?> get props => [handled];
}

/// Alerte touchée : détaillée, et son patient devient le dossier ouvert.
final class AlertSelected extends AlertsEvent {
  const AlertSelected(this.alert);

  final AlertItem alert;

  @override
  List<Object?> get props => [alert];
}

/// « Marquer vu ».
final class AlertSeen extends AlertsEvent {
  const AlertSeen(this.alert);

  final AlertItem alert;

  @override
  List<Object?> get props => [alert];
}

/// « Marquer reçu » sur le rappel d'un examen urgent.
final class AlertExamReceived extends AlertsEvent {
  const AlertExamReceived(this.reminder);

  final ExamReminder reminder;

  @override
  List<Object?> get props => [reminder];
}

/// « Rappeler dans 10 min ».
final class AlertSnoozed extends AlertsEvent {
  const AlertSnoozed(this.alertId, {this.minutes = 10});

  final String alertId;
  final int minutes;

  @override
  List<Object?> get props => [alertId, minutes];
}

/// « Créer le rappel ».
final class AlertReminderCreated extends AlertsEvent {
  const AlertReminderCreated(this.reminder);

  final NewReminder reminder;

  @override
  List<Object?> get props => [reminder];
}

/// Interrupteur d'une règle d'alerte.
final class AlertRuleToggled extends AlertsEvent {
  const AlertRuleToggled(this.setting);

  final AlertSetting setting;

  @override
  List<Object?> get props => [setting];
}

/// Saisies du formulaire de rappel (aucune modification du dossier ouvert).
final class AlertReminderDraftChanged extends AlertsEvent {
  const AlertReminderDraftChanged({
    this.text,
    this.when,
    this.repeat,
    this.recipient,
    this.admissionId,
  });
  final String? text;
  final int? when;
  final int? repeat;
  final int? recipient;
  final String? admissionId;
}

final class AlertReminderTimeChosen extends AlertsEvent {
  const AlertReminderTimeChosen(this.hour, this.minute);
  final int hour;
  final int minute;
}

final class AlertReminderStarted extends AlertsEvent {
  const AlertReminderStarted();
}

final class AlertReminderSubmitted extends AlertsEvent {
  const AlertReminderSubmitted();
}

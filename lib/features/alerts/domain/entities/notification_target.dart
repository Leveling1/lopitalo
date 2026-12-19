import 'dart:convert';

import 'package:equatable/equatable.dart';

/// Ce qu'une notification permet d'ouvrir.
enum NotificationTargetKind {
  /// Fiche d'un patient.
  patient,

  /// Plusieurs patients possibles (sorties du jour) : la liste.
  patients,
}

/// Destination jointe à une notification.
///
/// Identifiants techniques seulement : le téléphone garde ce contenu hors de
/// la base chiffrée. Jamais de nom, de motif ni de résultat.
class NotificationTarget extends Equatable {
  const NotificationTarget.patient({
    required this.accountId,
    required String this.patientId,
    this.admissionId,
  }) : kind = NotificationTargetKind.patient;

  const NotificationTarget.patients({required this.accountId})
    : kind = NotificationTargetKind.patients,
      patientId = null,
      admissionId = null;

  final NotificationTargetKind kind;

  /// Compte à qui la notification était destinée.
  final String accountId;
  final String? patientId;

  /// Séjour concerné ; `null` : le plus récent du patient.
  final String? admissionId;

  String encode() => jsonEncode({
    'kind': kind.name,
    'account': accountId,
    'patient': ?patientId,
    'admission': ?admissionId,
  });

  /// `null` si le contenu est absent ou inconnu (ancienne notification).
  static NotificationTarget? decode(String payload) {
    try {
      final json = jsonDecode(payload);
      if (json is! Map) return null;
      final account = json['account'];
      final patient = json['patient'];
      final admission = json['admission'];
      if (account is! String || account.isEmpty) return null;
      if (json['kind'] == NotificationTargetKind.patients.name) {
        return NotificationTarget.patients(accountId: account);
      }
      if (json['kind'] != NotificationTargetKind.patient.name ||
          patient is! String ||
          patient.isEmpty) {
        return null;
      }
      return NotificationTarget.patient(
        accountId: account,
        patientId: patient,
        admissionId: admission is String ? admission : null,
      );
    } on FormatException {
      return null;
    }
  }

  @override
  List<Object?> get props => [kind, accountId, patientId, admissionId];
}

import 'package:equatable/equatable.dart';

enum AuditPeriod { all, today, week }

/// Identifiants stables : deux personnes homonymes restent distinctes.
class AuditFilter extends Equatable {
  const AuditFilter({
    this.accountId,
    this.patientId,
    this.admissionId,
    this.since,
    this.until,
    this.type,
    this.period = AuditPeriod.all,
  });
  final String? accountId;
  final String? patientId;
  final String? admissionId;
  final DateTime? since;
  final DateTime? until;
  final String? type;
  final AuditPeriod period;
  AuditFilter copyWith({
    String? accountId,
    bool clearAccount = false,
    bool clearType = false,
    String? type,
    AuditPeriod? period,
  }) => AuditFilter(
    accountId: clearAccount ? null : accountId ?? this.accountId,
    patientId: patientId,
    admissionId: admissionId,
    since: since,
    until: until,
    type: clearType ? null : type ?? this.type,
    period: period ?? this.period,
  );
  @override
  List<Object?> get props => [
    accountId,
    patientId,
    admissionId,
    since,
    until,
    type,
    period,
  ];
}

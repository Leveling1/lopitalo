part of 'audit_bloc.dart';

sealed class AuditEvent extends Equatable {
  const AuditEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class AuditRequested extends AuditEvent {
  const AuditRequested({this.reset = false});
  final bool reset;
  @override
  List<Object?> get props => [reset];
}

/// Filtrage par compte et lecture distincte des consultations.
final class AuditFilterChanged extends AuditEvent {
  const AuditFilterChanged(this.filter, {this.accesses = false});
  final AuditFilter filter;
  final bool accesses;
  @override
  List<Object?> get props => [filter, accesses];
}

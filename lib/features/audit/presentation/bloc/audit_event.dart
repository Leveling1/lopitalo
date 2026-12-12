part of 'audit_bloc.dart';

sealed class AuditEvent extends Equatable {
  const AuditEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class AuditRequested extends AuditEvent {
  const AuditRequested();
}

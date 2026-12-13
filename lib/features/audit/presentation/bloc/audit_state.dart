part of 'audit_bloc.dart';

class AuditState extends Equatable {
  const AuditState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.filter = const AuditFilter(),
    this.accesses = false,
  });

  final AuditFilter filter;
  final bool accesses;
  final LoadStatus status;
  final AuditData? data;
  final Failure? failure;

  AuditState copyWith({
    LoadStatus? status,
    AuditData? data,
    Failure? failure,
  }) => AuditState(
    filter: filter,
    accesses: accesses,
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, data, failure, filter, accesses];
}

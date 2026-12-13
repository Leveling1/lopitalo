part of 'sync_bloc.dart';

class SyncState extends Equatable {
  const SyncState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.busy = false,
    this.accounts = const [],
    this.codes = const [],
    this.qrIndex = 0,
    this.message = '',
    this.complete = false,
    this.enrolled = false,
  });
  final LoadStatus status;
  final SyncData? data;
  final Failure? failure;
  final bool busy;
  final List<EnrollmentAccount> accounts;
  final List<String> codes;
  final int qrIndex;
  final String message;
  final bool complete;
  final bool enrolled;
  SyncState copyWith({
    LoadStatus? status,
    SyncData? data,
    Failure? failure,
    bool? busy,
    List<EnrollmentAccount>? accounts,
    List<String>? codes,
    int? qrIndex,
    String? message,
    bool? complete,
    bool? enrolled,
  }) => SyncState(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: failure ?? this.failure,
    busy: busy ?? this.busy,
    accounts: accounts ?? this.accounts,
    codes: codes ?? this.codes,
    qrIndex: qrIndex ?? this.qrIndex,
    message: message ?? this.message,
    complete: complete ?? this.complete,
    enrolled: enrolled ?? this.enrolled,
  );
  @override
  List<Object?> get props => [
    status,
    data,
    failure,
    busy,
    accounts,
    codes,
    qrIndex,
    message,
    complete,
    enrolled,
  ];
}

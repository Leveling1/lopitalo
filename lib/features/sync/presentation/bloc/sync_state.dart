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
    this.invitationCode,
    this.selectedVersion = 0,
  });

  final bool busy;
  final List<EnrollmentAccount> accounts;
  final List<String> codes;
  final int qrIndex;
  final String message;
  final bool complete;
  final bool enrolled;
  final String? invitationCode;
  final int selectedVersion;
  final LoadStatus status;
  final SyncData? data;
  final Failure? failure;

  SyncState copyWith({
    LoadStatus? status,
    SyncData? data,
    bool clearData = false,
    Failure? failure,
    bool? busy,
    List<String>? codes,
    List<EnrollmentAccount>? accounts,
    int? qrIndex,
    String? message,
    bool? complete,
    bool? enrolled,
    String? invitationCode,
    bool clearInvitation = false,
    int? selectedVersion,
  }) => SyncState(
    accounts: accounts ?? this.accounts,
    busy: busy ?? this.busy,
    codes: codes ?? this.codes,
    qrIndex: qrIndex ?? this.qrIndex,
    message: message ?? this.message,
    complete: complete ?? this.complete,
    enrolled: enrolled ?? this.enrolled,
    invitationCode: clearInvitation
        ? null
        : invitationCode ?? this.invitationCode,
    selectedVersion: selectedVersion ?? this.selectedVersion,
    status: status ?? this.status,
    data: clearData ? null : data ?? this.data,
    failure: status == LoadStatus.success ? null : failure ?? this.failure,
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
    invitationCode,
    selectedVersion,
  ];
}

part of 'sync_bloc.dart';

class SyncState extends Equatable {
  const SyncState({this.status = LoadStatus.initial, this.data, this.failure});

  final LoadStatus status;
  final SyncData? data;
  final Failure? failure;

  SyncState copyWith({LoadStatus? status, SyncData? data, Failure? failure}) =>
      SyncState(
        status: status ?? this.status,
        data: data ?? this.data,
        failure: failure ?? this.failure,
      );

  @override
  List<Object?> get props => [status, data, failure];
}

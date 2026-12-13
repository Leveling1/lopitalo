part of 'sync_bloc.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();
  @override
  List<Object?> get props => [];
}

final class SyncRequested extends SyncEvent {
  const SyncRequested();
}

final class SyncScanOpened extends SyncEvent {
  const SyncScanOpened();
}

final class LocalSyncRequested extends SyncEvent {
  const LocalSyncRequested(this.action, {this.value});
  final LocalSyncAction action;
  final String? value;
  @override
  List<Object?> get props => [action, value];
}

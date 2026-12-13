part of 'sync_bloc.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

/// Demande les données (à l'ouverture, ou pour réessayer).
final class SyncRequested extends SyncEvent {
  const SyncRequested();
}

final class LocalSyncRequested extends SyncEvent {
  const LocalSyncRequested(this.action, {this.value});
  final LocalSyncAction action;
  final String? value;
  @override
  List<Object?> get props => [action, value];
}

final class ConflictVersionSelected extends SyncEvent {
  const ConflictVersionSelected(this.index);
  final int index;
  @override
  List<Object?> get props => [index];
}

final class SyncConflictResolved extends SyncEvent {
  const SyncConflictResolved();
}

final class SyncScanOpened extends SyncEvent {
  const SyncScanOpened();
}

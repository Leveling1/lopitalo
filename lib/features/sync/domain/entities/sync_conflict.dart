import 'package:equatable/equatable.dart';
import 'sync_data.dart';

/// Référence stable à deux opérations ; aucune valeur fournie par l'interface.
class SyncConflict extends Equatable {
  const SyncConflict({
    required this.table,
    required this.rowId,
    required this.field,
    required this.operationIds,
    required this.winnerHlc,
    required this.versions,
    this.subject = '',
  });
  final String subject;
  final String table;
  final String rowId;
  final String field;
  final List<String> operationIds;
  final String winnerHlc;
  final List<ConflictVersion> versions;
  @override
  List<Object?> get props => [
    subject,
    table,
    rowId,
    field,
    operationIds,
    winnerHlc,
    versions,
  ];
}

class ResolveSyncConflictParams {
  const ResolveSyncConflictParams(this.conflict, this.index);
  final SyncConflict conflict;
  final int index;
}

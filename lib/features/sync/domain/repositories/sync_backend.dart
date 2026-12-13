import '../entities/backend_sync.dart';

/// Un futur backend HTTP implémente ce contrat, sans toucher au métier.
abstract class SyncBackend {
  String get id;
  bool get configured;
  Future<BackendSyncPage> exchange(BackendSyncRequest request);
}

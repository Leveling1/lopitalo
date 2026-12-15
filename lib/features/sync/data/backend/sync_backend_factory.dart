import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/sync/backend_credentials.dart';
import '../../domain/repositories/sync_backend.dart';
import '../data_sources/remote_datasource/sync_remote_datasource.dart';

/// Point de composition unique pour le premier plan et le worker natif.
/// Un nouvel adaptateur se choisit ici, sans modifier le moteur ou les écrans.
SyncBackend createSyncBackend({
  required DeviceKeys keys,
  required BackendCredentials credentials,
  PushRegistration? registration,
}) => SyncRemoteDataSourceImpl(
  keys: keys,
  credentials: credentials,
  registration: registration,
);

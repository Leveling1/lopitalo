import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';

/// Verrouillage de la session dans la base locale.
class AuthSessionGate implements SessionGate {
  AuthSessionGate(this._local);

  final AuthLocalDataSource _local;

  @override
  Future<void> lock() => _local.lock();

  @override
  Future<void> signOut() => _local.signOut();

  @override
  Future<void> paused() => _local.touch();

  @override
  Future<bool> resumed() => _local.lockIfIdle();
}

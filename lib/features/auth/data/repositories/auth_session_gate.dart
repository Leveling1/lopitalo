import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';

/// Verrouillage de la session dans la base locale.
class AuthSessionGate implements SessionGate {
  AuthSessionGate(this._local, this._clinical, this._reader);

  final AuthLocalDataSource _local;

  /// Dossier ouvert et service affiché : oubliés à la déconnexion.
  final ClinicalContext _clinical;
  final ClinicalReader _reader;

  @override
  Future<void> opened() async => _clinical.notify(ClinicalChange.session);

  @override
  Future<void> selectService(String service) async {
    final units = await _reader.careUnits();
    final unit = units.where((u) => u.name == service).firstOrNull;
    if (unit != null) _clinical.unitId = unit.id;
  }

  @override
  Future<void> lock() => _local.lock();

  @override
  Future<void> signOut() async {
    _clinical.clear();
    await _local.signOut();
  }

  @override
  Future<void> paused() => _local.touch();

  @override
  Future<bool> resumed() => _local.lockIfIdle();
}

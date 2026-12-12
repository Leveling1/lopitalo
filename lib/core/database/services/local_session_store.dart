import 'package:drift/drift.dart';

import '../app_database.dart';
import '../database_manager.dart';
import '../device_context.dart';

/// Ce qui ne quitte jamais l'appareil : session ouverte et compteurs de
/// sécurité (docs/securite.md §4.4, §4.5).
class LocalSessionStore {
  LocalSessionStore(this._manager, this._context);

  final DatabaseManager _manager;
  final DeviceContextHolder _context;

  AppDatabase get _db => _manager.db;

  Future<LocalSessionRow?> read() => (_db.select(
    _db.localSession,
  )..where((s) => s.slot.equals(0))).getSingleOrNull();

  /// Rattache cet appareil à un établissement.
  Future<void> attach(DeviceContext context) async {
    await _db
        .into(_db.localSession)
        .insertOnConflictUpdate(
          LocalSessionCompanion.insert(
            slot: const Value(0),
            establishmentId: context.establishmentId,
            deviceId: context.deviceId,
            deviceCode: context.deviceCode,
            accountId: Value(context.accountId),
          ),
        );
    _context.value = context;
  }

  /// Rétablit le contexte de l'appareil au démarrage.
  Future<DeviceContext?> restore() async {
    final row = await read();
    if (row == null) return null;
    final context = DeviceContext(
      establishmentId: row.establishmentId,
      deviceId: row.deviceId,
      deviceCode: row.deviceCode,
    );
    _context.value = context;
    return context;
  }

  /// Dernier compte connecté sur cet appareil (pré-rempli à la connexion).
  Future<String?> lastAccountId() async => (await read())?.accountId;

  /// Ouvre ou ferme la session d'un compte.
  Future<void> setAccount(String? accountId, {DateTime? unlockedUntil}) async {
    await (_db.update(_db.localSession)..where((s) => s.slot.equals(0))).write(
      LocalSessionCompanion(
        accountId: accountId == null ? const Value.absent() : Value(accountId),
        unlockedUntil: Value(unlockedUntil),
      ),
    );
    _context.value = _context.value.withAccount(accountId);
  }

  Future<LocalCredentialRow?> credentials(String accountId) => (_db.select(
    _db.localCredentials,
  )..where((c) => c.accountId.equals(accountId))).getSingleOrNull();

  /// Connexion complète réussie (mot de passe) : remet les erreurs à zéro.
  Future<void> recordFullLogin(String accountId, DateTime at) => _db
      .into(_db.localCredentials)
      .insertOnConflictUpdate(
        LocalCredentialsCompanion.insert(
          accountId: accountId,
          passwordErrors: const Value(0),
          lastFullLoginAt: Value(at),
        ),
      );

  /// Ajoute une erreur de mot de passe ; renvoie le total.
  Future<int> recordPasswordError(String accountId) async {
    final current = await credentials(accountId);
    final errors = (current?.passwordErrors ?? 0) + 1;
    await _db
        .into(_db.localCredentials)
        .insertOnConflictUpdate(
          LocalCredentialsCompanion(
            accountId: Value(accountId),
            passwordErrors: Value(errors),
            lastFullLoginAt: Value(current?.lastFullLoginAt),
            lastSyncAt: Value(current?.lastSyncAt),
          ),
        );
    return errors;
  }

  /// Réglage de l'établissement (`security.*`…), ou [fallback].
  Future<int> intSetting(String key, int fallback) async {
    final row =
        await (_db.select(_db.establishmentSettings)
              ..where((s) => s.key.equals(key) & s.deletedAt.isNull()))
            .getSingleOrNull();
    return int.tryParse(row?.valueJson ?? '') ?? fallback;
  }
}

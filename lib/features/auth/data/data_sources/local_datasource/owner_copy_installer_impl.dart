import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/owner_copy_installer.dart';

import '../../models/owner_bootstrap.dart';
import 'owner_bootstrap_installer.dart';

/// Même installation que la première connexion du propriétaire.
class OwnerCopyInstallerImpl implements OwnerCopyInstaller {
  OwnerCopyInstallerImpl(this._manager, this._writer);

  final DatabaseManager _manager;
  final LocalWriter _writer;

  @override
  ({String establishmentId, String accountId}) identify(
    Map<String, dynamic> copy,
  ) {
    final data = OwnerBootstrap.fromJson(copy);
    return (establishmentId: data.establishmentId, accountId: data.accountId);
  }

  @override
  Future<void> install(
    Map<String, dynamic> copy, {
    required String deviceId,
    required String passwordHash,
  }) => OwnerBootstrapInstaller(_manager.db, _writer).install(
    OwnerBootstrap.fromJson(copy),
    deviceId,
    passwordHash,
    assignAdmin: false,
  );
}

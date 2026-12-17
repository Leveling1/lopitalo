import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:lopitalo/core/access/permissions.dart' as access;
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import '../../models/owner_bootstrap.dart';

/// Importe une copie serveur dans une base vierge, avec les mêmes UUID.
/// Les copies ne créent pas d'opérations : seules les nouvelles lignes locales
/// (appareil et rôle propriétaire manquant) passent par LocalWriter.
class OwnerBootstrapInstaller {
  OwnerBootstrapInstaller(this.db, this.writer);

  final AppDatabase db;
  final LocalWriter writer;

  Future<void> install(
    OwnerBootstrap data,
    String deviceId,
    String passwordHash, {
    bool staff = false,
    bool assignAdmin = true,
  }) async {
    final owner = data.tables['accounts']!.singleWhere(
      (a) => a['id'] == data.accountId,
    );
    final establishment = data.tables['establishments']!.single;
    if (owner['id'] != data.accountId ||
        owner['is_owner'] != !staff ||
        owner['status'] != 'active' ||
        owner['deleted_at'] != null ||
        establishment['id'] != data.establishmentId ||
        (!staff && establishment['owner_account_id'] != data.accountId) ||
        establishment['status'] != 'active' ||
        establishment['deleted_at'] != null) {
      throw const FormatException('Propriétaire ou établissement invalide.');
    }
    await db.batch(
      (batch) => batch.insertAllOnConflictUpdate(db.permissions, [
        for (final p in access.Permissions.catalog)
          PermissionsCompanion.insert(
            code: p.code,
            module: p.module,
            label: p.label,
          ),
      ]),
    );
    for (final name in [
      ...OwnerBootstrap.tableNames,
      if (!staff) ...OwnerBootstrap.clinicalTableNames,
    ]) {
      final table = db.allTables.singleWhere((t) => t.actualTableName == name);
      for (final source
          in data.tables[name] ?? const <Map<String, dynamic>>[]) {
        if (source['establishment_id'] != data.establishmentId) {
          throw const FormatException('Établissement incohérent.');
        }
        final row = <String, Object?>{};
        for (final column in table.$columns) {
          var value = source[column.name];
          if (name == 'beds' && column.name == 'status') {
            // Le serveur historique mélange l'état du lit et son occupation.
            // En local, les affectations déterminent seules l'occupation.
            value = switch (value) {
              'available' || 'occupied' => 'in_service',
              'blocked' => 'out_of_service',
              _ => value,
            };
          }
          // L'ancien schéma serveur autorise un prénom absent. Le nom complet
          // reste dans last_name ; aucune identité n'est déduite ou découpée.
          if ((name == 'patients' || name == 'accounts') &&
              column.name == 'first_name') {
            value ??= '';
          }
          if (name == 'diagnoses' &&
              column.name == 'certainty' &&
              value == null) {
            // Le modèle local exige un état : un import non validé ne doit
            // jamais devenir un diagnostic « confirmé » par défaut.
            value = 'suspected';
          }
          if (name == 'diagnoses' && column.name == 'diagnosed_at') {
            // Repère technique de saisie si le diagnostic source n'est pas daté.
            value ??= source['created_at'];
          }
          if (column.name == 'device_id') {
            value ??= deviceId;
          }
          if (name == 'accounts' && column.name == 'password_hash') {
            value = source['id'] == data.accountId ? passwordHash : null;
          }
          if (name == 'accounts' &&
              (column.name == 'activation_code_hash' ||
                  column.name == 'activation_expires_at')) {
            value = null;
          }
          if (!staff &&
              name == 'accounts' &&
              source['id'] == data.accountId &&
              column.name == 'username') {
            value = owner['email'];
          }
          if (value == null &&
              !column.$nullable &&
              column.defaultValue != null) {
            continue;
          }
          if (column.type == DriftSqlType.dateTime && value is String) {
            value = DateTime.parse(value).toUtc();
          }
          if (column.type == DriftSqlType.string &&
              value != null &&
              value is! String) {
            value = jsonEncode(value);
          }
          row[column.name] = db.typeMapping.mapToSqlVariable(value);
        }
        await db.customInsert(
          'INSERT INTO "$name" (${row.keys.map((key) => '"$key"').join(', ')}) '
          'VALUES (${List.filled(row.length, '?').join(', ')})',
          variables: [for (final value in row.values) Variable(value)],
          updates: {table},
        );
      }
    }
    // L'ancien amorçage serveur ne liait aucun rôle au propriétaire.
    final links =
        await (db.select(db.accountRoles)..where(
              (a) => a.accountId.equals(data.accountId) & a.deletedAt.isNull(),
            ))
            .get();
    if (staff && links.isEmpty) {
      throw const FormatException("Aucun rôle attribué au compte invité.");
    }
    if (!staff && assignAdmin && links.isEmpty) {
      final roleId = await writer.insert('roles', {
        'name': 'Administrateur',
        'scope': access.RoleScopes.establishment,
        'is_system': true,
      });
      await writer.insert('account_roles', {
        'account_id': data.accountId,
        'role_id': roleId,
      });
      for (final p in access.Permissions.catalog) {
        await writer.insert('role_permissions', {
          'role_id': roleId,
          'permission_code': p.code,
        });
      }
    }
  }
}

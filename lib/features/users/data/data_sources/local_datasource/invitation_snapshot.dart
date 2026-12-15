import 'package:drift/drift.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/bootstrap_tables.dart';

class InvitationSnapshot {
  InvitationSnapshot(this.db);
  final AppDatabase db;

  Future<Map<String, Object?>> read(
    String accountId,
  ) => db.transaction(() async {
    final account = await (db.select(
      db.accounts,
    )..where((a) => a.id.equals(accountId) & a.deletedAt.isNull())).getSingle();
    if (account.isOwner || account.status != 'pending') {
      throw StateError('Compte non invité.');
    }
    final tables = <String, Object?>{};
    for (final name in BootstrapTables.names) {
      final table = db.allTables.singleWhere((t) => t.actualTableName == name);
      final filter = name == 'accounts'
          ? ' AND id=?'
          : (name == 'account_roles' || name == 'account_units')
          ? ' AND account_id=?'
          : '';
      final rows = await db
          .customSelect(
            'SELECT * FROM "$name" WHERE establishment_id=? AND deleted_at IS NULL$filter',
            variables: [
              Variable(account.establishmentId),
              if (filter.isNotEmpty) Variable(accountId),
            ],
          )
          .get();
      tables[name] = [
        for (final row in rows)
          {
            for (final column in table.$columns)
              if (![
                    'password_hash',
                    'activation_code_hash',
                    'activation_expires_at',
                    'auth_provider_id',
                    'email',
                  ].contains(column.name) &&
                  (column.name != 'contact_phone' || name == 'accounts'))
                column.name: _value(column, row.data[column.name]),
          },
      ];
    }
    return {
      'schema_version': 1,
      'establishment_id': account.establishmentId,
      'account_id': accountId,
      'tables': tables,
    };
  });

  Object? _value(GeneratedColumn column, Object? value) {
    if (value == null) return null;
    if (column.type == DriftSqlType.dateTime && value is int) {
      return DateTime.fromMillisecondsSinceEpoch(
        value * 1000,
        isUtc: true,
      ).toIso8601String();
    }
    if (column.type == DriftSqlType.bool && value is int) return value != 0;
    return value;
  }
}

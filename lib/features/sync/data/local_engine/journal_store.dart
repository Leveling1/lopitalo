import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/sync/hlc.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import 'operation_verifier.dart';

/// Lot d'opérations à envoyer ; [vector] : préfixes complets une fois reçu.
class JournalBatch {
  const JournalBatch(this.operations, this.vector, this.more);
  final List<SyncOperation> operations;
  final Map<String, String> vector;

  /// Il reste des opérations pour un prochain échange.
  final bool more;
}

/// Fusion du journal. [receive] est atomique (serveur) ; [receiveEach] isole
/// chaque refus (échange entre téléphones).
class JournalStore {
  JournalStore(this.db, this.establishmentId);
  final AppDatabase db;
  final String establishmentId;

  Future<Map<String, String>> vector() async => {
    for (final v in await db.select(db.syncState).get())
      v.originDeviceId: v.lastHlc,
  };

  /// Taille maximale d'un envoi ; la suite part à l'échange suivant.
  static const batchBytes = 2 * 1024 * 1024;

  /// Résumé des origines dont le préfixe n'est pas certifié (opérations reçues
  /// du serveur ou par QR). Deux téléphones qui ont les mêmes ne se les
  /// renvoient pas à chaque échange.
  Future<Map<String, String>> digests() async {
    final rows = await db
        .customSelect(
          'SELECT device_id, COUNT(*) AS n, MAX(hlc) AS last, '
          'MIN(id) AS first_id, MAX(id) AS last_id FROM ops '
          'WHERE establishment_id=? GROUP BY device_id',
          variables: [Variable(establishmentId)],
        )
        .get();
    return {
      for (final r in rows)
        r.data['device_id'] as String:
            '${r.data['n']}|${r.data['last']}|${r.data['first_id']}|'
            '${r.data['last_id']}',
    };
  }

  /// Opérations qui manquent au pair, dans l'ordre, limitées à [batchBytes].
  ///
  /// Le vecteur rendu ne certifie que ce que le lot contient vraiment.
  Future<JournalBatch> batch(
    Map<String, String> peerVector, {
    Map<String, String> peerDigests = const {},
    int maxBytes = batchBytes,
  }) async {
    final own = await vector();
    final mine = await digests();
    final all = (await missing(peerVector))
        .where(
          (o) =>
              peerDigests[o.deviceId] == null ||
              peerDigests[o.deviceId] != mine[o.deviceId],
        )
        .toList();
    final sent = <SyncOperation>[];
    var bytes = 0;
    for (final op in all) {
      bytes += op.changesJson.length + _operationOverhead;
      if (sent.isNotEmpty && bytes > maxBytes) break;
      sent.add(op);
    }
    if (sent.length == all.length) return JournalBatch(sent, own, false);
    final left = {for (final op in all.skip(sent.length)) op.deviceId};
    final certified = <String, String>{};
    for (final entry in own.entries) {
      if (!left.contains(entry.key)) {
        certified[entry.key] = entry.value;
        continue;
      }
      final last = sent.where((o) => o.deviceId == entry.key).lastOrNull;
      if (last != null) certified[entry.key] = last.hlc;
    }
    return JournalBatch(sent, certified, true);
  }

  static const _operationOverhead = 600;

  Future<List<SyncOperation>> missing(Map<String, String> vector) async {
    final rows =
        await (db.select(db.ops)
              ..where((o) => o.establishmentId.equals(establishmentId))
              ..orderBy([
                (o) => OrderingTerm.asc(o.hlc),
                (o) => OrderingTerm.asc(o.id),
              ]))
            .get();
    return rows
        .where(
          (r) =>
              !vector.containsKey(r.deviceId) ||
              Hlc.parse(r.hlc).compareTo(Hlc.parse(vector[r.deviceId]!)) > 0,
        )
        .map(operation)
        .toList();
  }

  static SyncOperation operation(OpRow r) => SyncOperation(
    id: r.id,
    establishmentId: r.establishmentId,
    hlc: r.hlc,
    deviceId: r.deviceId,
    accountId: r.accountId,
    table: r.targetTable,
    rowId: r.rowId,
    action: r.action,
    changes: Map<String, Object?>.from(jsonDecode(r.changesJson) as Map),
    canonicalChangesJson: r.changesJson,
    schemaVersion: r.schemaVersion,
    signature: r.signature,
  );

  /// Réception d'un autre téléphone : chaque modification est vérifiée seule.
  /// Une modification refusée n'est ni appliquée ni gardée, mais ne bloque
  /// plus les autres. Les refus sont réessayés tant que le lot avance : le
  /// dossier d'un patient arrive avant l'admission qui prouve que son auteur
  /// travaille bien dans ce service. Rend le nombre appliqué et les origines concernées par
  /// un refus : leur vecteur ne doit pas avancer.
  Future<(int, Set<String>)> receiveEach(List<SyncOperation> operations) =>
      db.transaction(() async {
        final ordered = [...operations]
          ..sort((a, b) => Hlc.parse(a.hlc).compareTo(Hlc.parse(b.hlc)));
        var pending = ordered;
        var applied = 0;
        while (pending.isNotEmpty) {
          final refused = <SyncOperation>[];
          for (final op in pending) {
            try {
              applied += await receive([op], fromSnapshot: true);
            } catch (_) {
              refused.add(op);
            }
          }
          if (refused.length == pending.length) break;
          pending = refused;
        }
        return (applied, {for (final op in pending) op.deviceId});
      });

  Future<int> receive(
    List<SyncOperation> operations, {
    bool completeSuffix = false,
    bool trustedServer = false,
    bool fromSnapshot = false,
  }) => db.transaction(() async {
    final verifier = OperationVerifier(db, establishmentId);
    final ordered = [...operations]
      ..sort((a, b) => Hlc.parse(a.hlc).compareTo(Hlc.parse(b.hlc)));
    var applied = 0;
    for (final op in ordered) {
      final existing = await (db.select(
        db.ops,
      )..where((o) => o.id.equals(op.id))).getSingleOrNull();
      if (existing != null) {
        if (existing.signature != op.signature ||
            base64Encode(operation(existing).bytesToSign) !=
                base64Encode(op.bytesToSign)) {
          throw StateError('Identifiant d’opération réutilisé.');
        }
      } else {
        await verifier.verify(op, trustedServer: trustedServer);
        final sameClock =
            await (db.select(db.ops)..where(
                  (o) => o.deviceId.equals(op.deviceId) & o.hlc.equals(op.hlc),
                ))
                .getSingleOrNull();
        if (sameClock != null) {
          throw StateError('Horodatage d’origine réutilisé.');
        }
        await _merge(
          op,
          allowSnapshotInsert:
              trustedServer || (fromSnapshot && await _copied(op)),
        );
        await db
            .into(db.ops)
            .insert(
              OpsCompanion.insert(
                id: op.id,
                establishmentId: op.establishmentId,
                hlc: op.hlc,
                deviceId: op.deviceId,
                accountId: Value(op.accountId),
                targetTable: op.table,
                rowId: op.rowId,
                action: op.action,
                changesJson: op.changesJson,
                schemaVersion: op.schemaVersion,
                signature: op.signature,
              ),
            );
        applied++;
      }
      // Un QR peut contenir un sous-ensemble avec des trous : il ne fait jamais
      // avancer le vecteur, sinon un échange Wi-Fi ultérieur perdrait ces trous.
      if (completeSuffix) {
        final v =
            await (db.select(db.syncState)
                  ..where((s) => s.originDeviceId.equals(op.deviceId)))
                .getSingleOrNull();
        if (v == null ||
            Hlc.parse(op.hlc).compareTo(Hlc.parse(v.lastHlc)) > 0) {
          await db
              .into(db.syncState)
              .insertOnConflictUpdate(
                SyncStateCompanion.insert(
                  originDeviceId: op.deviceId,
                  lastHlc: op.hlc,
                ),
              );
        }
      }
    }
    return applied;
  });

  /// Ligne reçue dans la copie initiale (activation en ligne), avant la
  /// modification qui l'a créée : celle-ci complète le journal. Une ligne en
  /// ajout seul doit être exactement celle de la copie.
  Future<bool> _copied(SyncOperation op) async {
    if (op.action != 'insert') return false;
    final created =
        await (db.select(db.ops)..where(
              (o) =>
                  o.targetTable.equals(op.table) &
                  o.rowId.equals(op.rowId) &
                  o.action.equals('insert'),
            ))
            .get();
    if (created.isNotEmpty) return false;
    if (!AppDatabase.appendOnlyTables.contains(op.table) &&
        op.table != 'record_access_logs') {
      return true;
    }
    final row = await db
        .customSelect(
          'SELECT updated_at FROM "${op.table}" WHERE id=?',
          variables: [Variable(op.rowId)],
        )
        .getSingleOrNull();
    return row?.data['updated_at'] == op.hlc;
  }

  Future<void> _merge(
    SyncOperation op, {
    bool allowSnapshotInsert = false,
  }) async {
    final info = db.allTables.firstWhere((t) => t.actualTableName == op.table);
    final row = await db
        .customSelect(
          'SELECT * FROM "${op.table}" WHERE id=?',
          variables: [Variable(op.rowId)],
        )
        .getSingleOrNull();
    if (row != null && row.data['establishment_id'] != establishmentId) {
      throw StateError('Ligne d’un autre établissement.');
    }
    if (row == null && op.action != 'insert') {
      throw StateError('Création manquante : rééchanger le journal complet.');
    }
    if (row != null && op.action == 'insert' && !allowSnapshotInsert) {
      throw StateError('Ligne en ajout seul déjà présente.');
    }
    final changes = <String, Object?>{};
    for (final field in op.changes.keys) {
      final version =
          await (db.select(db.fieldVersions)..where(
                (v) =>
                    v.targetTable.equals(op.table) &
                    v.rowId.equals(op.rowId) &
                    v.field.equals(field),
              ))
              .getSingleOrNull();
      // Une réinvitation peut apparaître sur une page antérieure à la
      // confirmation serveur. Ne pas rejouer son effacement du mot de passe
      // sur la copie déjà activée par le titulaire.
      final accountAccess =
          op.table == 'accounts' &&
          {
            'status',
            'password_hash',
            'activation_code_hash',
            'activation_expires_at',
            'activated_at',
            'activation_attempts',
          }.contains(field);
      final baseline =
          allowSnapshotInsert &&
              row != null &&
              (op.action == 'insert' || accountAccess)
          ? row.data['updated_at'] as String?
          : null;
      final previous =
          version?.hlc ??
          (baseline != null && !baseline.startsWith('bootstrap:')
              ? baseline
              : null);
      // Les anciennes invitations omettaient le téléphone, même à version
      // égale. Une suppression explicite possède sa propre version et prime.
      final missingPhone =
          allowSnapshotInsert &&
          op.table == 'accounts' &&
          field == 'contact_phone' &&
          op.action == 'insert' &&
          row != null &&
          row.data[field] == null &&
          version == null &&
          op.changes[field] != null;
      if (previous == null ||
          missingPhone ||
          Hlc.parse(op.hlc).compareTo(Hlc.parse(previous)) > 0) {
        changes[field] = op.changes[field];
        await db
            .into(db.fieldVersions)
            .insertOnConflictUpdate(
              FieldVersionsCompanion.insert(
                targetTable: op.table,
                rowId: op.rowId,
                field: field,
                hlc: op.hlc,
              ),
            );
      }
    }
    if (op.table != 'record_access_logs' &&
        (row == null ||
            Hlc.parse(
                  op.hlc,
                ).compareTo(_rowClock(row.data['updated_at'] as String)) >
                0)) {
      changes.addAll({
        'updated_at': op.hlc,
        'updated_by': op.accountId,
        'device_id': op.deviceId,
      });
    }
    if (row == null) {
      changes.addAll({'id': op.rowId, 'establishment_id': establishmentId});
      final names = changes.keys.map((c) => '"$c"').join(',');
      await db.customInsert(
        'INSERT INTO "${op.table}" ($names) VALUES (${List.filled(changes.length, '?').join(',')})',
        variables: changes.values.map((v) => Variable(v)).toList(),
        updates: {info},
      );
    } else if (changes.isNotEmpty) {
      await db.customUpdate(
        'UPDATE "${op.table}" SET ${changes.keys.map((c) => '"$c"=?').join(',')} WHERE id=? AND establishment_id=?',
        variables: [
          for (final v in changes.values) Variable(v),
          Variable(op.rowId),
          Variable(establishmentId),
        ],
        updates: {info},
      );
    }
  }

  static Hlc _rowClock(String value) =>
      value.startsWith('bootstrap:') ? const Hlc(0, 0, '') : Hlc.parse(value);

  /// Copie initiale autorisée par le MD, avec journal et versions de champs.
  Future<Map<String, Object?>> snapshot() => db.transaction(() async {
    final result = <String, Object?>{};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      if (AppDatabase.localOnlyTables.contains(name) &&
          name != 'field_versions' &&
          name != 'sync_state') {
        continue;
      }
      if (name == 'permissions' || name == 'establishment_templates') continue;
      final local = name == 'field_versions' || name == 'sync_state';
      result[name] =
          (await db
                  .customSelect(
                    'SELECT * FROM "$name"${local ? '' : ' WHERE establishment_id=?'}',
                    variables: local ? [] : [Variable(establishmentId)],
                  )
                  .get())
              .map((r) => r.data)
              .toList();
    }
    return result;
  });

  Future<void> restore(
    Map<String, Object?> snapshot,
  ) => db.transaction(() async {
    if ((await db.select(db.establishments).get()).isNotEmpty) {
      throw StateError('Appareil déjà rattaché.');
    }
    for (final entry in snapshot.entries) {
      final name = entry.key;
      if (AppDatabase.localOnlyTables.contains(name) &&
          name != 'field_versions' &&
          name != 'sync_state') {
        throw StateError('Table privée reçue.');
      }
      final table = db.allTables.firstWhere((t) => t.actualTableName == name);
      final columns = table.$columns.map((c) => c.$name).toSet();
      for (final value in entry.value as List) {
        final row = Map<String, Object?>.from(value as Map);
        if (row.keys.any((k) => !columns.contains(k)) ||
            (columns.contains('establishment_id') &&
                row['establishment_id'] != establishmentId)) {
          throw StateError('Copie initiale invalide.');
        }
        await db.customInsert(
          'INSERT INTO "$name" (${row.keys.map((c) => '"$c"').join(',')}) VALUES (${List.filled(row.length, '?').join(',')})',
          variables: [for (final v in row.values) Variable(v)],
          updates: {table},
        );
      }
    }
    final establishment = await (db.select(
      db.establishments,
    )..where((e) => e.id.equals(establishmentId))).getSingleOrNull();
    if (establishment == null) {
      throw StateError('Établissement absent de la copie.');
    }
  });
}

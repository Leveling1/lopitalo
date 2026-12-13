import 'dart:convert';

// Dart pur : ce fichier pourra tourner tel quel dans notre futur backend.

/// Une modification du journal, telle qu'elle circule entre les appareils et
/// vers le serveur.
///
/// Format versionné et à nous (docs/analyse-technique.md §4) : ni Supabase ni
/// un autre fournisseur ne le dictent.
class SyncOperation {
  const SyncOperation({
    required this.id,
    required this.establishmentId,
    required this.hlc,
    required this.deviceId,
    required this.accountId,
    required this.table,
    required this.rowId,
    required this.action,
    required this.changes,
    required this.schemaVersion,
    required this.signature,
    String? canonicalChangesJson,
  }) : _canonicalChangesJson = canonicalChangesJson;

  final String id;
  final String establishmentId;
  final String hlc;
  final String deviceId;
  final String? accountId;
  final String table;
  final String rowId;

  /// [actionInsert], [actionUpdate] ou [actionDelete].
  final String action;

  /// Valeurs modifiées, au format SQL (texte, nombre ou null).
  final Map<String, Object?> changes;
  final int schemaVersion;

  /// Signature Ed25519 de l'appareil, en base64.
  final String signature;

  final String? _canonicalChangesJson;

  static const actionInsert = 'insert';
  static const actionUpdate = 'update';
  static const actionDelete = 'delete';

  /// Octets signés par l'appareil : tout sauf la signature, dans un ordre fixe.
  static List<int> signedBytes({
    required String id,
    required String establishmentId,
    required String hlc,
    required String deviceId,
    required String? accountId,
    required String table,
    required String rowId,
    required String action,
    required String changesJson,
    required int schemaVersion,
  }) => utf8.encode(
    jsonEncode([
      id,
      establishmentId,
      hlc,
      deviceId,
      accountId,
      table,
      rowId,
      action,
      changesJson,
      schemaVersion,
    ]),
  );

  /// Encode [changes] avec les clés triées, pour une signature stable.
  static String encodeChanges(Map<String, Object?> changes) {
    final keys = changes.keys.toList()..sort();
    return jsonEncode({for (final k in keys) k: changes[k]});
  }

  String get changesJson => _canonicalChangesJson ?? encodeChanges(changes);

  List<int> get bytesToSign => signedBytes(
    id: id,
    establishmentId: establishmentId,
    hlc: hlc,
    deviceId: deviceId,
    accountId: accountId,
    table: table,
    rowId: rowId,
    action: action,
    changesJson: changesJson,
    schemaVersion: schemaVersion,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'establishment_id': establishmentId,
    'hlc': hlc,
    'device_id': deviceId,
    'account_id': accountId,
    'table': table,
    'row_id': rowId,
    'action': action,
    'changes': changes,
    'changes_json': changesJson,
    'schema_version': schemaVersion,
    'signature': signature,
  };

  factory SyncOperation.fromJson(Map<String, Object?> json) {
    final supplied = Map<String, Object?>.from(json['changes']! as Map);
    final changes = json['changes_json'] is String
        ? Map<String, Object?>.from(
            jsonDecode(json['changes_json']! as String) as Map,
          )
        : supplied;
    if (!_sameValue(supplied, changes)) {
      throw const FormatException('Valeurs différentes du contenu signé.');
    }
    return SyncOperation(
      id: json['id']! as String,
      establishmentId: json['establishment_id']! as String,
      hlc: json['hlc']! as String,
      deviceId: json['device_id']! as String,
      accountId: json['account_id'] as String?,
      table: json['table']! as String,
      rowId: json['row_id']! as String,
      action: json['action']! as String,
      changes: changes,
      canonicalChangesJson: json['changes_json'] as String?,
      schemaVersion: json['schema_version']! as int,
      signature: json['signature']! as String,
    );
  }

  static bool _sameValue(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((k) => b.containsKey(k) && _sameValue(a[k], b[k]));
    }
    if (a is List && b is List) {
      return a.length == b.length &&
          List.generate(
            a.length,
            (i) => i,
          ).every((i) => _sameValue(a[i], b[i]));
    }
    return a == b;
  }
}

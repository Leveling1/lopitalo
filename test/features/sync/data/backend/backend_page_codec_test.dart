import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/sync/sync_operation.dart';
import 'package:lopitalo/features/sync/data/backend/backend_page_codec.dart';
import 'package:lopitalo/features/sync/data/backend/backend_sync_exception.dart';
import 'package:lopitalo/features/sync/domain/entities/backend_sync.dart';

void main() {
  const request = BackendSyncRequest(
    establishmentId: 'fictif',
    deviceId: 'appareil-fictif',
    accountId: 'compte-fictif',
    operations: [],
    cursor: '1',
  );
  Map<String, Object?> page() => {
    'protocol_version': 1,
    'establishment_id': 'fictif',
    'device_id': 'appareil-fictif',
    'acknowledged_ids': [],
    'operations': [],
    'snapshots': [],
    'devices': [],
    'cursor': '2',
    'has_more': false,
    'server_time': '2026-12-13T12:00:00Z',
  };
  test(
    'refuse mauvais tenant, acquittement inconnu et pagination immobile',
    () {
      for (final invalid in [
        {...page(), 'establishment_id': 'autre'},
        {
          ...page(),
          'acknowledged_ids': ['inconnu'],
        },
        {...page(), 'cursor': '1', 'has_more': true},
        {...page(), 'protocol_version': 2},
      ]) {
        expect(
          () => decodeBackendPage(invalid, request),
          throwsA(isA<BackendSyncException>()),
        );
      }
      expect(decodeBackendPage(page(), request).cursor, '2');
    },
  );
  test('conserve les décimales signées après un aller-retour JavaScript', () {
    const op = SyncOperation(
      id: 'id-fictif',
      establishmentId: 'fictif',
      hlc: '000000000000000-0000-fictif',
      deviceId: 'fictif',
      accountId: 'fictif',
      table: 'vital_values',
      rowId: 'fictif',
      action: 'insert',
      changes: {'number_value': 1.0},
      schemaVersion: 2,
      signature: 'fictif',
    );
    final wire = jsonDecode(jsonEncode(op.toJson())) as Map<String, dynamic>;
    wire['changes'] = {'number_value': 1};
    expect(SyncOperation.fromJson(wire).bytesToSign, op.bytesToSign);
    wire['changes'] = {'number_value': 99};
    expect(() => SyncOperation.fromJson(wire), throwsFormatException);
  });
}

import 'package:drift/drift.dart';

/// Plateforme sans base locale.
Future<QueryExecutor> openEncryptedExecutor(String name, String hexKey) =>
    throw UnsupportedError('Base locale indisponible sur cette plateforme.');

Future<void> deleteDatabaseFiles(String name) async {}

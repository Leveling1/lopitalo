import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_fixtures.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/auth/domain/entities/access_context.dart';

/// Base locale de la feature « Accès ».
///
/// Pour l'instant, renvoie des données fictives ([AuthFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class AuthLocalDataSource {
  Future<AccessContext> readAccessContext() async => AuthFixtures.data;

  /// Compte enregistré sur le téléphone pour [identifier].
  Future<Session> readAccount(String identifier) async =>
      AuthFixtures.accounts[identifier.trim()] ?? AuthFixtures.care;
}

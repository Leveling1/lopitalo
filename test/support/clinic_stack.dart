import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';

import '../core/database/test_database.dart';
import '../features/establishment/data/establishment_local_datasource_test.dart'
    show fakeSetup;

/// Établissement fictif inscrit sur une base de test chiffrée, avec le
/// propriétaire connecté. Sert aux tests des features cliniques.
class ClinicStack {
  ClinicStack._(this.t, this.current, this.sessions, this.clinical);

  final TestDatabase t;
  final CurrentAccountHolder current;
  final LocalSessionStore sessions;
  final ClinicalContext clinical;

  late final reader = ClinicalReader(t.manager, clinical, current);

  static Future<ClinicStack> create() async {
    final t = await TestDatabase.create();
    await t.manager.destroy();
    t.context.clear();
    final current = CurrentAccountHolder();
    final sessions = LocalSessionStore(t.manager, t.context);
    await EstablishmentLocalDataSource(
      manager: t.manager,
      keys: t.keys,
      writer: t.writer,
      sessions: sessions,
      accounts: AccountDirectory(t.manager),
      current: current,
      hasher: const PasswordHasher(params: Argon2Params.fastForTests),
      platform: 'android',
    ).register(fakeSetup());
    return ClinicStack._(t, current, sessions, ClinicalContext());
  }

  Future<void> dispose() => t.dispose();
}

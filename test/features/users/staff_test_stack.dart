import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/security/device_lock.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/data/repositories/users_repository_impl.dart';

import '../../core/database/test_database.dart';
import '../establishment/data/establishment_local_datasource_test.dart'
    show fakeSetup;

class _NoLock implements DeviceLock {
  @override
  Future<DeviceLockResult> unlock(String reason) async =>
      DeviceLockResult.unavailable;
}

/// Établissement fictif inscrit sur une base de test, propriétaire connecté.
class StaffTestStack {
  StaffTestStack._(this.t, this.current, this.auth, this.users, this.ownerId);

  final TestDatabase t;
  final CurrentAccountHolder current;
  final AuthLocalDataSource auth;
  final UsersLocalDataSource users;
  final String ownerId;

  UsersRepositoryImpl get repository => UsersRepositoryImpl(users);

  static Future<StaffTestStack> create() async {
    final t = await TestDatabase.create();
    await t.manager.destroy();
    t.context.clear();
    final current = CurrentAccountHolder();
    final sessions = LocalSessionStore(t.manager, t.context);
    final accounts = AccountDirectory(t.manager);
    const hasher = PasswordHasher(params: Argon2Params.fastForTests);
    await EstablishmentLocalDataSource(
      manager: t.manager,
      keys: t.keys,
      writer: t.writer,
      sessions: sessions,
      accounts: accounts,
      current: current,
      hasher: hasher,
      platform: 'android',
    ).register(fakeSetup());
    final auth = AuthLocalDataSource(
      manager: t.manager,
      keys: t.keys,
      writer: t.writer,
      sessions: sessions,
      accounts: accounts,
      current: current,
      context: t.context,
      hasher: hasher,
      deviceLock: _NoLock(),
    );
    final users = UsersLocalDataSource(
      manager: t.manager,
      writer: t.writer,
      sessions: sessions,
    );
    return StaffTestStack._(t, current, auth, users, current.value.accountId);
  }

  Future<void> dispose() => t.dispose();
}

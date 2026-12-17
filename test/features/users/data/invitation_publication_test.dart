import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/exeptions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/security/invitation_qr.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/invitation_revocations.dart';
import 'package:lopitalo/features/users/data/data_sources/remote_datasource/users_remote_datasource.dart';
import 'package:lopitalo/features/users/data/repositories/users_repository_impl.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import '../staff_test_stack.dart';

class _Remote implements UsersRemoteDataSource {
  Completer<void>? publication;
  bool offline = false;
  Map<String, Object?>? snapshot;
  String? code;
  final revoked = <String>[];
  @override
  Future<void> publishInvitation(
    String value,
    DateTime expiresAt,
    Map<String, Object?> data,
  ) async {
    await publication?.future;
    if (offline) {
      throw ConnectionExeption(message: 'Connectez ce téléphone à Internet.');
    }
    code = value;
    snapshot = data;
  }

  @override
  Future<void> revokeInvitation(String id) async {
    if (offline) throw ConnectionExeption(message: 'Hors ligne');
    revoked.add(id);
  }
}

void main() {
  late StaffTestStack s;
  late _Remote remote;
  late UsersRepositoryImpl repo;
  late InvitationRevocations revocations;
  setUp(() async {
    s = await StaffTestStack.create();
    remote = _Remote();
    revocations = InvitationRevocations(s.t.secrets);
    repo = UsersRepositoryImpl(s.users, remote, revocations);
  });
  tearDown(() => s.dispose());
  Future<IssuedCode> create() async {
    final data = await s.users.readStaff(null);
    final result = await repo.createAccount(
      NewStaff(
        lastName: 'Fictif',
        middleName: 'Postnom',
        firstName: 'Invitation',
        phone: '+243000000001',
        roleId: data.roleIds[1],
        unitIds: {data.serviceIds.first},
      ),
    );
    return result.getOrElse(() => throw StateError(result.toString()));
  }

  test('la création locale rend le code sans attendre le réseau', () async {
    remote.publication = Completer<void>();
    addTearDown(() => remote.publication!.complete());
    final issued = await create().timeout(const Duration(seconds: 2));
    expect(issued.code, hasLength(6));
    expect(issued.published, isFalse);
    expect(remote.code, isNull);
  });

  test(
    'publie l’organisation et le seul compte invité, sans données cliniques ni secrets',
    () async {
      final created = await create();
      final issued = (await repo.publishInvitation(
        created,
      )).getOrElse(() => throw StateError('échec de publication'));
      expect(issued.published, isTrue);
      expect(remote.code, issued.code);
      final tables = remote.snapshot!['tables'] as Map;
      expect(tables.containsKey('patients'), isFalse);
      expect(tables.containsKey('devices'), isFalse);
      expect((tables['accounts'] as List).single['id'], issued.accountId);
      final account = (tables['accounts'] as List).single as Map;
      expect(account['is_owner'], isFalse);
      expect(account['contact_phone'], '+243000000001');
      expect(account['middle_name'], 'Postnom');
      expect(issued.loginIdentifier, 'FICTIF POSTNOM INVITATION');
      expect(account['created_at'], isA<String>());
      final serialized = jsonEncode(remote.snapshot);
      expect(serialized, isNot(contains('password_hash')));
      expect(serialized, isNot(contains('activation_code_hash')));
      expect(serialized, isNot(contains('auth_provider_id')));
      expect(InvitationQr.code(issued.qrPayload), issued.code);
      expect(
        InvitationQr.code('{"kind":"lopitalo.invite.v1","code":"../xxx"}'),
        isNull,
      );
      expect(InvitationQr.code('QR de maquette'), isNull);
    },
  );

  test(
    'hors ligne : compte créé localement, publication du même code après reconnexion',
    () async {
      remote.offline = true;
      final created = await create();
      final issued = (await repo.publishInvitation(
        created,
      )).getOrElse(() => throw StateError('échec de publication'));
      expect(issued.published, isFalse);
      expect(issued.publicationError, contains('Internet'));
      remote.offline = false;
      final result = await PublishStaffInvitation(repo, s.current)(issued);
      final published = result.getOrElse(() => throw StateError('échec'));
      expect(published.published, isTrue);
      expect(published.code, issued.code);
      expect((await s.users.readStaff(null)).staff.length, 2);
    },
  );

  test(
    'publication sans permission : refus avant tout appel au serveur',
    () async {
      final issued = await create();
      final current = CurrentAccountHolder()
        ..value = CurrentAccount(
          accountId: 'fictif',
          establishmentId: 'fictif',
          permissions: {Permissions.patientRead},
          wholeEstablishment: false,
          unitIds: {},
        );
      final result = await PublishStaffInvitation(repo, current)(issued);
      expect(result.swap().toOption().toNullable(), isA<PermissionFailure>());
    },
  );

  test(
    'suspension hors ligne : reste locale et met la révocation en attente durable',
    () async {
      final issued = await create();
      remote.offline = true;
      expect(
        (await repo.setSuspended(issued.accountId, true)).isRight(),
        isTrue,
      );
      expect(
        (await s.users.readStaff(issued.accountId)).selected.isDisabled,
        isTrue,
      );
      expect(await revocations.read(), contains(issued.accountId));
      await Future<void>.delayed(Duration.zero);
      remote.offline = false;
      await repo.getStaffData(null);
      await Future<void>.delayed(Duration.zero);
      expect(remote.revoked, contains(issued.accountId));
      expect(await revocations.read(), isEmpty);
    },
  );

  test('les révocations concurrentes restent toutes dans la file', () async {
    final queue = InvitationRevocations(MemorySecretStore());
    await Future.wait([queue.add('a'), queue.add('b'), queue.add('c')]);
    await Future.wait([queue.remove('a'), queue.add('d')]);
    expect(await queue.read(), unorderedEquals(['b', 'c', 'd']));
  });
}

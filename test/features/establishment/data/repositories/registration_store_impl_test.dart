import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';
import 'package:lopitalo/features/establishment/data/data_sources/remote_datasource/establishment_remote_datasource.dart';
import 'package:lopitalo/features/establishment/data/repositories/registration_store_impl.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

class MemoryLocalDataSource implements EstablishmentLocalDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  RegistrationDraft? saved;

  @override
  Future<RegistrationDraft> readRegistrationDraft() async =>
      saved ?? EstablishmentFixtures.data;

  @override
  Future<void> save(RegistrationDraft draft) async => saved = draft;
}

void main() {
  test('conserve le brouillon et explique la configuration absente', () async {
    final local = MemoryLocalDataSource();
    final store = RegistrationStoreImpl(
      local,
      EstablishmentRemoteDataSourceImpl(),
    );
    final draft = EstablishmentFixtures.data;

    final result = await store.submit(draft, 'mot-de-passe-fictif');

    expect(local.saved, same(draft));
    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<ConnectionFailure>());
      expect(failure.message, contains('n’est pas configurée'));
      expect(failure.message, contains('brouillon est conservé'));
      expect(failure.message, isNot(contains('mot-de-passe-fictif')));
    }, (_) => fail('La création doit échouer sans configuration.'));
  });
}

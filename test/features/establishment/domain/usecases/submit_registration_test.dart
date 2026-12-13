import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/registration_store.dart';
import 'package:lopitalo/features/establishment/domain/usecases/save_registration.dart';
import 'package:lopitalo/features/establishment/domain/usecases/submit_registration.dart';

class TestRegistrationStore implements RegistrationStore {
  final saved = <RegistrationDraft>[];
  int submissions = 0;
  bool completed = false;
  Failure? submissionFailure;
  Either<Failure, void> result = const Right(null);
  @override
  Future<Either<Failure, void>> save(RegistrationDraft draft) async {
    saved.add(draft);
    return result;
  }

  @override
  Future<Either<Failure, bool>> submit(
    RegistrationDraft draft,
    String password,
  ) async {
    submissions++;
    return submissionFailure == null
        ? Right(completed)
        : Left(submissionFailure!);
  }

  @override
  Future<Either<Failure, void>> verify(
    RegistrationDraft draft,
    String code,
  ) async => result;
  @override
  Future<Either<Failure, void>> resend(String email) async => result;
}

RegistrationDraft validRegistration() => EstablishmentFixtures.data.copyWith(
  name: 'Établissement fictif',
  type: 'Autre',
  services: const ['Service fictif'],
  rooms: const [
    RoomDraft(
      name: 'Salle fictive',
      service: 'Service fictif',
      prefix: 'F',
      beds: ['F1'],
    ),
  ],
  admin: const AdminDraft(
    lastName: 'Test',
    firstName: 'Fictif',
    function: '',
    email: 'test@example.invalid',
  ),
);
void main() {
  test('un formulaire incomplet ne crée aucun compte distant', () async {
    final store = TestRegistrationStore();
    final submit = SubmitRegistration(store);
    expect(
      (await submit(
        SubmitRegistrationParams(EstablishmentFixtures.data, 'Fictif12345'),
      )).isLeft(),
      isTrue,
    );
    expect(
      (await submit(
        SubmitRegistrationParams(validRegistration(), 'court'),
      )).isLeft(),
      isTrue,
    );
    expect(store.submissions, 0);
  });
  test('une organisation complète demande la confirmation réelle', () async {
    final store = TestRegistrationStore();
    final result = await SubmitRegistration(store)(
      SubmitRegistrationParams(validRegistration(), 'Fictif12345'),
    );
    expect(result, const Right<Failure, bool>(false));
    expect(store.submissions, 1);
  });
  test(
    'les erreurs de sauvegarde et de vérification ne sont pas masquées',
    () async {
      final failure = ConnectionFailure(message: 'Échec fictif');
      final store = TestRegistrationStore()..result = Left(failure);
      final d = validRegistration();
      expect(await SaveRegistration(store)(d), Left(failure));
      expect(await VerifyRegistration(store)((d, '000000')), Left(failure));
      expect(await ResendRegistration(store)(d.admin.email), Left(failure));
    },
  );
}

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/registration_draft_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/usecases/save_registration.dart';
import 'package:lopitalo/features/establishment/domain/usecases/submit_registration.dart';
import 'package:lopitalo/features/establishment/domain/usecases/edit_registration.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';
import '../../domain/usecases/submit_registration_test.dart'
    show TestRegistrationStore, validRegistration;

class _Repository implements RegistrationDraftRepository {
  _Repository({this.organisation = true});
  final bool organisation;
  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async =>
      Right(
        organisation
            ? validRegistration()
            : validRegistration().copyWith(services: [], rooms: []),
      );
}

void main() {
  test(
    'les saisies rapides sont traitées dans l’ordre et sauvegardées',
    () async {
      final store = TestRegistrationStore();
      final bloc = EstablishmentBloc.fromDraft(
        GetRegistrationDraft(_Repository(organisation: false)),
        save: SaveRegistration(store),
      );
      bloc.add(const EstablishmentRequested());
      await bloc.stream.firstWhere((s) => s.data != null);
      bloc.add(
        const RegistrationEdited(
          RegistrationField.addService,
          'Service fictif A',
        ),
      );
      bloc.add(
        const RegistrationEdited(
          RegistrationField.addService,
          'Service fictif B',
        ),
      );
      await bloc.stream.firstWhere((s) => s.data?.services.length == 2);
      await bloc.close();
      expect(bloc.state.data!.services, [
        'Service fictif A',
        'Service fictif B',
      ]);
      expect(store.saved.last.services.length, 2);
    },
  );
  test('ne déclare pas la création terminée avant confirmation', () async {
    final store = TestRegistrationStore();
    final bloc = EstablishmentBloc.fromDraft(
      GetRegistrationDraft(_Repository()),
      submit: SubmitRegistration(store),
      verify: VerifyRegistration(store),
    );
    bloc.add(const EstablishmentRequested());
    await bloc.stream.firstWhere((s) => s.data != null);
    bloc.add(const RegistrationPasswordChanged('Fictif12345'));
    bloc.add(const RegistrationSubmitted());
    await bloc.stream.firstWhere((s) => s.submitted);
    expect(bloc.state.completed, isFalse);
    store.result = Left(ConnectionFailure(message: 'Code invalide'));
    bloc.add(const RegistrationVerified('000000'));
    await bloc.stream.firstWhere((s) => s.message == 'Code invalide');
    expect(bloc.state.completed, isFalse);
    await bloc.close();
  });
}

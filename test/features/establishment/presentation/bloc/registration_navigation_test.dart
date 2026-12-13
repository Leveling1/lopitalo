import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/registration_draft_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/edit_registration.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';

class _EmptyRepository implements RegistrationDraftRepository {
  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async =>
      const Right(EstablishmentFixtures.data);
}

void main() {
  test(
    'traite les saisies avant la navigation et revalide les étapes après suppression',
    () async {
      final bloc = EstablishmentBloc.fromDraft(
        GetRegistrationDraft(_EmptyRepository()),
      );
      addTearDown(bloc.close);
      bloc.add(const EstablishmentRequested());
      await bloc.stream.firstWhere((s) => s.data != null);
      bloc.add(const RegistrationStepRequested(5));
      await bloc.stream.firstWhere((s) => s.message.isNotEmpty);
      expect(bloc.state.step, 0);
      bloc.add(
        const RegistrationEdited(
          RegistrationField.name,
          'Établissement fictif',
        ),
      );
      bloc.add(const RegistrationStepRequested(1));
      await bloc.stream.firstWhere((s) => s.step == 1);
      bloc.add(
        const RegistrationEdited(
          RegistrationField.addService,
          'Service fictif',
        ),
      );
      bloc.add(const RegistrationStepRequested(2));
      await bloc.stream.firstWhere((s) => s.step == 2);
      bloc.add(
        const RegistrationEdited(RegistrationField.addRoom, {
          'name': 'Salle fictive',
          'prefix': 'F',
          'count': '2',
        }),
      );
      bloc.add(const RegistrationStepRequested(5));
      await bloc.stream.firstWhere((s) => s.step == 5);
      bloc.add(const RegistrationStepRequested(1));
      await bloc.stream.firstWhere((s) => s.step == 1);
      bloc.add(
        const RegistrationEdited(RegistrationField.removeService, '', index: 0),
      );
      bloc.add(const RegistrationStepRequested(5));
      await bloc.stream.firstWhere(
        (s) => s.message.contains('au moins un service'),
      );
      expect(bloc.state.step, 1);
      expect(bloc.state.data!.rooms, isEmpty);
      bloc.add(const RegistrationStepRequested(0));
      await bloc.stream.firstWhere((s) => s.step == 0);
      expect(bloc.state.message, isEmpty);
    },
  );
}

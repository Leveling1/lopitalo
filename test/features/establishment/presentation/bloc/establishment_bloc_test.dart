import 'package:lopitalo/features/establishment/domain/usecases/edit_registration.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_location.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/establishment/data/templates/general_hospital_template.dart';
import 'package:lopitalo/features/establishment/domain/entities/establishment_setup.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_template.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_template.dart';
import 'package:lopitalo/features/establishment/domain/usecases/register_establishment.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';

class _FakeRepository implements EstablishmentRepository {
  EstablishmentSetup? registered;

  @override
  Future<Either<Failure, RegistrationTemplate>> getTemplate() async =>
      Right(GeneralHospitalTemplate.template);

  @override
  Future<Either<Failure, (RegistrationResult, Session)>> register(
    EstablishmentSetup setup,
  ) async {
    registered = setup;
    return const Right((
      RegistrationResult(establishmentCode: 'HDT2K', ownerUsername: 'x'),
      Session(
        workspace: WorkspaceKind.direction,
        initials: 'AT',
        fullName: 'Testeur Alice',
        roleLabel: 'Administrateur',
        serviceName: "Tout l'établissement",
        establishmentName: 'Hôpital de Test',
        syncStatus: 'Hors ligne',
      ),
    ));
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _FakeRepository repo;
  late EstablishmentBloc bloc;

  setUp(() async {
    repo = _FakeRepository();
    bloc = EstablishmentBloc(
      GetRegistrationTemplate(repo),
      RegisterEstablishment(repo),
    );
    bloc.add(const EstablishmentRequested());
    await _settle();
  });
  tearDown(() => bloc.close());

  void field(SetupField f, String v) =>
      bloc.add(EstablishmentFieldChanged(f, v));

  test('part du modèle, champs vides', () {
    expect(bloc.state.status, LoadStatus.success);
    expect(bloc.state.data!.name, isEmpty);
    expect(bloc.state.data!.roles, hasLength(5));
  });

  test('ajoute un service saisi puis une suggestion', () async {
    field(SetupField.newService, 'Néonatologie');
    bloc.add(const EstablishmentServiceAdded());
    bloc.add(const EstablishmentServiceAdded('Urgences'));
    await _settle();
    final data = bloc.state.data!;
    expect(data.services, containsAll(['Néonatologie', 'Urgences']));
    expect(data.suggestions, isNot(contains('Urgences')));
    expect(data.newService, isEmpty);
  });

  test('ajoute une salle et ses lits au service choisi', () async {
    bloc.add(const EstablishmentServiceSelected(1));
    bloc.add(const EstablishmentRoomAdded('Salle A', 'A', 3));
    await _settle();
    expect(bloc.state.data!.rooms.single.beds, ['A1', 'A2', 'A3']);
    expect(bloc.state.data!.organisation[1].roomCount, 1);
  });

  test("l'administrateur garde la gestion du personnel", () async {
    bloc.add(const EstablishmentRightToggled(0, 5, false));
    await _settle();
    expect(bloc.state.data!.matrix.first.rights[5], isTrue);
    bloc.add(const EstablishmentRightToggled(2, 0, false));
    await _settle();
    expect(bloc.state.data!.matrix[2].rights[0], isFalse);
  });

  test('refuse une inscription incomplète', () async {
    bloc.add(const EstablishmentSubmitted());
    await _settle();
    expect(bloc.state.submitStatus, LoadStatus.failure);
    expect(bloc.state.submitFailure, isA<ValidationFailure>());
    expect(repo.registered, isNull);
  });

  test('crée l’établissement', () async {
    field(SetupField.name, 'Hôpital de Test');
    field(SetupField.ownerLastName, 'Testeur');
    field(SetupField.ownerFirstName, 'Alice');
    field(SetupField.ownerEmail, 'alice@exemple.test');
    field(SetupField.ownerPassword, 'MotDePasse1');
    bloc.add(const EstablishmentSubmitted());
    await _settle();
    await _settle();
    expect(bloc.state.submitFailure?.message, isNull);
    expect(bloc.state.submitStatus, LoadStatus.success);
    expect(bloc.state.data!.session?.fullName, 'Testeur Alice');
    expect(repo.registered!.owner.email, 'alice@exemple.test');
  });
  test(
    'le nouvel assistant crée une vraie session locale après les modifications',
    () async {
      final ready = bloc.stream.firstWhere(
        (s) => s.completed || s.message.isNotEmpty,
      );
      for (final (f, v) in [
        (RegistrationField.name, 'Établissement fictif'),
        (RegistrationField.country, RegistrationLocation.defaultCountry),
        (RegistrationField.city, RegistrationLocation.defaultCity),
        (RegistrationField.lastName, 'Testeur'),
        (RegistrationField.firstName, 'Alice'),
        (RegistrationField.email, 'alice@example.invalid'),
      ]) {
        bloc.add(RegistrationEdited(f, v));
      }
      bloc.add(
        const RegistrationEdited(RegistrationField.addRoom, {
          'name': 'Salle fictive',
          'prefix': 'F',
          'count': '2',
        }),
      );
      bloc.add(const RegistrationPasswordChanged('MotDePasseFictif42'));
      bloc.add(const RegistrationSubmitted());
      await ready;
      expect(bloc.state.message, isEmpty);
      expect(bloc.state.completed, isTrue);
      expect(bloc.state.data!.session?.fullName, 'Testeur Alice');
      expect(repo.registered!.services.first.rooms.single.beds, ['F1', 'F2']);
      expect(repo.registered!.roles.first.isSystem, isTrue);
      expect(repo.registered!.services.last.technical, isTrue);
      expect(repo.registered!.owner.password, 'MotDePasseFictif42');
    },
  );
}

import 'package:lopitalo/core/enums/enums.dart';
import '../../../domain/entities/registration_location.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Valeurs initiales : aucune organisation ni identité préremplie.
abstract final class EstablishmentFixtures {
  static const data = RegistrationDraft(
    name: '',
    types: ['Hôpital', 'Clinique', 'Centre de santé', 'Autre'],
    type: '',
    country: RegistrationLocation.defaultCountry,
    city: RegistrationLocation.defaultCity,
    timezone: RegistrationLocation.defaultTimezone,
    services: [],
    newService: '',
    suggestions: [],
    organisation: [],
    selectedService: 0,
    rooms: [],
    newRoom: RoomDraft(name: '', prefix: '', beds: []),
    roles: [],
    rights: [
      'Voir les patients',
      'Admettre, faire sortir',
      'Saisir les constantes',
      'Demander un examen',
      'Saisir un résultat',
      'Gérer le personnel',
      'Paramètres',
    ],
    matrix: [],
    levels: [],
    labReminder: '',
    labReminderDetail: '',
    admin: AdminDraft(lastName: '', firstName: '', function: '', email: ''),
    codeDigits: '',
    codeLength: 6,
    resendIn: '',
    summary: [],
    session: Session(
      workspace: WorkspaceKind.direction,
      initials: '',
      fullName: '',
      roleLabel: '',
      serviceName: '',
      establishmentName: '',
    ),
  );
}

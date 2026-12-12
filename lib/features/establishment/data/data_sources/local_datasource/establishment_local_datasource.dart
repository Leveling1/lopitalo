import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';

/// Base locale de la feature « Inscription d'un établissement ».
///
/// Pour l'instant, renvoie des données fictives ([EstablishmentFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class EstablishmentLocalDataSource {
  Future<RegistrationDraft> readRegistrationDraft() async =>
      EstablishmentFixtures.data;
}

part of 'register_screen_test.dart';

class _RegistrationRepository implements RegistrationDraftRepository {
  _RegistrationRepository({this.complete = false});
  final bool complete;
  @override
  Future<Either<Failure, RegistrationDraft>> getRegistrationDraft() async =>
      Right(
        complete
            ? EstablishmentFixtures.data.copyWith(
                name: 'Établissement fictif',
                services: ['Service fictif'],
                organisation: const [
                  ServiceDraft(
                    name: 'Service fictif',
                    shortName: 'Service fictif',
                    roomCount: 1,
                  ),
                ],
                rooms: const [
                  RoomDraft(
                    name: 'Salle fictive',
                    prefix: 'F',
                    beds: ['F1'],
                    service: 'Service fictif',
                  ),
                ],
              )
            : EstablishmentFixtures.data,
      );
}

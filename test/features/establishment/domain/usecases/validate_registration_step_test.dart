import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_fixtures.dart';
import 'package:lopitalo/features/establishment/domain/usecases/validate_registration_step.dart';
import 'submit_registration_test.dart' show validRegistration;

void main() {
  final validate = ValidateRegistrationStep();
  test(
    'ne saute aucune étape obligatoire via une destination plus loin',
    () async {
      final empty = EstablishmentFixtures.data;
      for (var target = 1; target <= 5; target++) {
        expect((await validate((empty, target))).isLeft(), isTrue);
      }
      final named = empty.copyWith(name: 'Établissement fictif');
      expect((await validate((named, 1))).isRight(), isTrue);
      expect((await validate((named, 2))).isLeft(), isTrue);
      final service = named.copyWith(services: ['Service fictif']);
      expect((await validate((service, 2))).isRight(), isTrue);
      expect((await validate((service, 3))).isLeft(), isTrue);
      expect((await validate((validRegistration(), 5))).isRight(), isTrue);
    },
  );
  test(
    'refuse les valeurs vides, la ville étrangère et un fuseau incohérent',
    () async {
      final valid = validRegistration();
      for (final draft in [
        valid.copyWith(name: ' '),
        valid.copyWith(country: ''),
        valid.copyWith(city: ''),
        valid.copyWith(city: 'Kigali'),
        valid.copyWith(timezone: 'UTC'),
      ]) {
        expect((await validate((draft, 1))).isLeft(), isTrue);
      }
    },
  );
}

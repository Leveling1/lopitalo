import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';
import 'package:lopitalo/features/vitals/domain/usecases/vitals_usecases.dart';

class _Repository implements VitalsRepository {
  String? readingId;
  Map<String, (double, double?)>? values;
  @override
  Future<Either<Failure, VitalsData>> getVitalsData() =>
      throw UnimplementedError();
  @override
  Future<Either<Failure, Unit>> record(
    Map<String, (double, double?)> values, {
    String? readingId,
  }) async {
    this.values = values;
    this.readingId = readingId;
    return const Right(unit);
  }
}

void main() {
  const fields = [VitalInputField('Température', '', '°C', code: 'temp')];
  late _Repository repository;
  late CurrentAccountHolder current;
  late RecordVitals record;
  setUp(() {
    repository = _Repository();
    current = CurrentAccountHolder()
      ..value = const CurrentAccount(
        accountId: 'compte-fictif',
        establishmentId: 'hopital-fictif',
        permissions: {Permissions.vitalsWrite},
        wholeEstablishment: true,
        unitIds: {},
      );
    record = RecordVitals(repository, current);
  });
  test('la correction garde la cible et lit la virgule décimale', () async {
    final result = await record((
      const VitalsEntry(values: {'temp': '37,2'}, readingId: 'releve-fictif'),
      fields,
    ));
    expect(result.isRight(), isTrue);
    expect(repository.readingId, 'releve-fictif');
    expect(repository.values, {'temp': (37.2, null)});
  });
  test(
    'une correction vide ou illisible ne parvient pas au repository',
    () async {
      for (final value in ['', 'illisible']) {
        final result = await record((
          VitalsEntry(values: {'temp': value}, readingId: 'releve-fictif'),
          fields,
        ));
        expect(result.fold((f) => f, (_) => null), isA<ValidationFailure>());
      }
      expect(repository.values, isNull);
    },
  );
  test('la correction demande le droit de saisie des constantes', () async {
    current.value = const CurrentAccount(
      accountId: 'compte-fictif',
      establishmentId: 'hopital-fictif',
      permissions: {Permissions.patientRead},
      wholeEstablishment: true,
      unitIds: {},
    );
    final result = await record((
      const VitalsEntry(values: {'temp': '37'}, readingId: 'releve-fictif'),
      fields,
    ));
    expect(result.fold((f) => f, (_) => null), isA<PermissionFailure>());
    expect(repository.values, isNull);
  });
  test('une valeur impossible est arrêtée, une valeur grave passe', () async {
    for (final value in ['395', '95', '3,9']) {
      final result = await record((
        VitalsEntry(values: {'temp': value}),
        fields,
      ));
      expect(
        result.fold((f) => f.message, (_) => ''),
        contains('valeur impossible'),
      );
    }
    expect(repository.values, isNull);
    expect(
      (await record((
        const VitalsEntry(values: {'temp': '41,8'}),
        fields,
      ))).isRight(),
      isTrue,
    );
  });
}

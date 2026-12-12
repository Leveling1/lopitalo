import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';

/// Recherche un patient par nom, lit ou diagnostic (sans tenir compte des
/// majuscules ni des accents).
class SearchPatients extends UseCase<List<PatientRow>, SearchPatientsParams> {
  @override
  Future<Either<Failure, List<PatientRow>>> call(
    SearchPatientsParams params,
  ) async {
    final query = _normalize(params.query.trim());
    if (query.isEmpty) return Right(params.patients);
    return Right([
      for (final p in params.patients)
        if (_normalize('${p.name} ${p.bed} ${p.diagnosis}').contains(query)) p,
    ]);
  }

  static const _accents = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
  };

  static String _normalize(String text) {
    final lower = text.toLowerCase();
    final buffer = StringBuffer();
    for (final char in lower.split('')) {
      buffer.write(_accents[char] ?? char);
    }
    return buffer.toString();
  }
}

class SearchPatientsParams extends Equatable {
  const SearchPatientsParams({required this.patients, required this.query});

  final List<PatientRow> patients;
  final String query;

  @override
  List<Object?> get props => [patients, query];
}

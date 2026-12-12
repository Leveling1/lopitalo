import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/repositories/settings_repository.dart';

/// Lit les données affichées par la feature « Paramètres ».
class GetSettingsData extends UseCase<SettingsData, NoParams> {
  GetSettingsData(this._repository);

  final SettingsRepository _repository;

  @override
  Future<Either<Failure, SettingsData>> call(NoParams params) =>
      _repository.getSettingsData();
}

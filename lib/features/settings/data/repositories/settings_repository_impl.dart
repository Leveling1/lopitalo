import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_local_datasource.dart';
import 'package:lopitalo/features/settings/domain/entities/settings_data.dart';
import 'package:lopitalo/features/settings/domain/repositories/settings_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._local);

  final SettingsLocalDataSource _local;

  @override
  Future<Either<Failure, SettingsData>> getSettingsData() async {
    try {
      return Right(await _local.readSettingsData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}

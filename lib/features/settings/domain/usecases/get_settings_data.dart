import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/settings_data.dart';
import '../repositories/settings_repository.dart';

class GetSettingsData extends UseCase<SettingsData, NoParams> {
  GetSettingsData(this._repository, this._current);
  final SettingsRepository _repository;
  final CurrentAccountHolder _current;
  @override
  Future<Either<Failure, SettingsData>> call(NoParams params) async {
    if (_current.valueOrNull == null) return const Left(PermissionFailure());
    return _repository.getSettingsData();
  }
}

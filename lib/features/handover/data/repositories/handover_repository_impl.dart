import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_local_datasource.dart';
import 'package:lopitalo/features/handover/domain/entities/handover_data.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';

/// Lit et écrit dans la base locale ; la synchronisation se fait à part.
class HandoverRepositoryImpl implements HandoverRepository {
  HandoverRepositoryImpl(this._local);

  final HandoverLocalDataSource _local;

  @override
  Future<Either<Failure, HandoverData>> getHandoverData() async {
    try {
      return Right(await _local.readHandoverData());
    } catch (_) {
      return Left(CasheFailure());
    }
  }
}

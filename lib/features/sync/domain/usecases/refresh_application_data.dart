import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/backend_sync.dart';
import '../repositories/backend_sync_repository.dart';

/// Actualise le serveur puis réveille les lecteurs locaux, même hors ligne.
class RefreshApplicationData extends UseCase<BackendSyncResult, NoParams> {
  RefreshApplicationData(this.repository, this.clinical);
  final BackendSyncRepository repository;
  final ClinicalContext clinical;

  @override
  Future<Either<Failure, BackendSyncResult>> call(NoParams params) async {
    final result = await repository.synchronize();
    clinical.notify(ClinicalChange.data);
    return result;
  }
}

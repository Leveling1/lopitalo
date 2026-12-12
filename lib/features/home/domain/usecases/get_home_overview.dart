import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';

/// Lit les données affichées par la feature « Accueil ».
class GetHomeOverview extends UseCase<HomeOverview, NoParams> {
  GetHomeOverview(this._repository);

  final HomeRepository _repository;

  @override
  Future<Either<Failure, HomeOverview>> call(NoParams params) =>
      _repository.getHomeOverview();
}

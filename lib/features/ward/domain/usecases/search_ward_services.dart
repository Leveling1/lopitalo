import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/search/normalize_search.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/ward_plan.dart';

class SearchWardServicesParams {
  const SearchWardServicesParams(
    this.services,
    this.query, {
    this.onlyFree = false,
  });
  final bool onlyFree;
  final List<WardService> services;
  final String query;
}

class SearchWardServices
    extends UseCase<List<WardService>, SearchWardServicesParams> {
  @override
  Future<Either<Failure, List<WardService>>> call(
    SearchWardServicesParams params,
  ) async {
    final query = normalizeSearch(params.query);
    return Right(
      params.services
          .where(
            (service) =>
                (!params.onlyFree || service.freeCount > 0) &&
                normalizeSearch(service.name).contains(query),
          )
          .toList(),
    );
  }
}

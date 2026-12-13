import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/ward_plan.dart';

class FilterWardBedsParams {
  const FilterWardBedsParams(this.rooms, this.filter);
  final List<WardRoom> rooms;
  final WardBedFilter filter;
}

/// Garde les lits qui correspondent au filtre choisi sur le plan.
/// Une salle sans lit correspondant est retirée ; « Tous » garde tout.
class FilterWardBeds extends UseCase<List<WardRoom>, FilterWardBedsParams> {
  @override
  Future<Either<Failure, List<WardRoom>>> call(
    FilterWardBedsParams params,
  ) async {
    if (params.filter == WardBedFilter.all) return Right(params.rooms);
    return Right([
      for (final room in params.rooms)
        if (room.beds.any((bed) => matches(bed, params.filter)))
          WardRoom(
            id: room.id,
            prefix: room.prefix,
            name: room.name,
            occupancy: room.occupancy,
            summary: room.summary,
            beds: [
              for (final bed in room.beds)
                if (matches(bed, params.filter)) bed,
            ],
          ),
    ]);
  }

  /// Règle d'appartenance d'un lit à un filtre.
  static bool matches(WardBed bed, WardBedFilter filter) => switch (filter) {
    WardBedFilter.all => true,
    WardBedFilter.priority =>
      bed.state == BedState.occupied && bed.tone == PriorityTone.urgent,
    WardBedFilter.watch =>
      bed.state == BedState.occupied && bed.tone == PriorityTone.watch,
    WardBedFilter.free => bed.state == BedState.free,
  };
}

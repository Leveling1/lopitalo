import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/access/permission_check.dart';
import 'package:lopitalo/core/access/permissions.dart';
import 'package:lopitalo/core/errors/app_failures.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/organization/bed_labels.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';

class EditWardRoomParams extends Equatable {
  const EditWardRoomParams(this.roomId, this.name, this.prefix, this.bedCount);

  final String roomId;
  final String name;
  final String prefix;
  final int bedCount;

  @override
  List<Object?> get props => [roomId, name, prefix, bedCount];
}

/// Modifie une salle en conservant les identifiants des lits existants.
class UpdateWardRoom extends UseCase<Unit, EditWardRoomParams> {
  UpdateWardRoom(this._repository, this._current);
  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(EditWardRoomParams params) async {
    final denied = _current.deniedUnless({Permissions.organizationManage});
    if (denied != null) return Left(denied);
    if (params.name.trim().isEmpty) {
      return const Left(ValidationFailure('Indiquez le nom de la salle.'));
    }
    if (params.bedCount < 1 || params.bedCount > BedLabels.maxBeds) {
      return Left(
        ValidationFailure(
          'Indiquez un nombre de lits entre 1 et ${BedLabels.maxBeds}.',
        ),
      );
    }
    return _repository.updateRoom(
      params.roomId,
      params.name.trim(),
      params.prefix.trim(),
      BedLabels.series(params.prefix, params.bedCount),
    );
  }
}

/// Supprime une salle vide ; les données restent dans le journal local.
class DeleteWardRoom extends UseCase<Unit, String> {
  DeleteWardRoom(this._repository, this._current);
  final WardRepository _repository;
  final CurrentAccountHolder _current;

  @override
  Future<Either<Failure, Unit>> call(String roomId) async {
    final denied = _current.deniedUnless({Permissions.organizationManage});
    if (denied != null) return Left(denied);
    return _repository.deleteRoom(roomId);
  }
}

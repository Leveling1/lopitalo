import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/search/normalize_search.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/staff_data.dart';

enum StaffStatusFilter { all, pending, disabled }

class FilterStaffParams {
  const FilterStaffParams({
    required this.staff,
    this.query = '',
    this.status = StaffStatusFilter.all,
    this.role = '',
    this.service = '',
  });
  final List<StaffMember> staff;
  final String query;
  final StaffStatusFilter status;
  final String role;
  final String service;
}

/// Combine la recherche avec les filtres sur les comptes locaux.
class FilterStaff extends UseCase<List<StaffMember>, FilterStaffParams> {
  @override
  Future<Either<Failure, List<StaffMember>>> call(
    FilterStaffParams params,
  ) async {
    final query = normalizeSearch(params.query);
    return Right(
      params.staff.where((member) {
        if (params.status == StaffStatusFilter.pending && !member.isPending) {
          return false;
        }
        if (params.status == StaffStatusFilter.disabled && !member.isDisabled) {
          return false;
        }
        if (params.role.isNotEmpty && !member.roleNames.contains(params.role)) {
          return false;
        }
        if (params.service.isNotEmpty &&
            member.serviceNames.isNotEmpty &&
            !member.serviceNames.contains(params.service)) {
          return false;
        }
        return normalizeSearch(
          '${member.name} ${member.username} ${member.role} ${member.service}',
        ).contains(query);
      }).toList(),
    );
  }
}

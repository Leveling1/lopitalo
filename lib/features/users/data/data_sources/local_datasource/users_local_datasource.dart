import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_fixtures.dart';
import 'package:lopitalo/features/users/domain/entities/staff_data.dart';

/// Base locale de la feature « Personnel ».
///
/// Pour l'instant, renvoie des données fictives ([UsersFixtures]) : la base
/// locale et la synchronisation seront branchées plus tard.
class UsersLocalDataSource {
  Future<StaffData> readStaffData() async => UsersFixtures.data;
}

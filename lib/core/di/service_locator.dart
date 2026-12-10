import 'package:get_it/get_it.dart';
import 'package:lopitalo/features/sync/data/data_sources/local_datasource/sync_local_datasource.dart';
import 'package:lopitalo/features/sync/data/data_sources/remote_datasource/sync_remote_datasource.dart';
import 'package:lopitalo/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/auth_remote_datasource.dart';
import 'package:lopitalo/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_local_datasource.dart';
import 'package:lopitalo/features/home/data/data_sources/remote_datasource/home_remote_datasource.dart';
import 'package:lopitalo/features/home/data/repositories/home_repository_impl.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/data/data_sources/remote_datasource/users_remote_datasource.dart';
import 'package:lopitalo/features/users/data/repositories/users_repository_impl.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';
import 'package:lopitalo/features/ward/data/data_sources/remote_datasource/ward_remote_datasource.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/patients/data/data_sources/remote_datasource/patients_remote_datasource.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import 'package:lopitalo/features/vitals/data/data_sources/remote_datasource/vitals_remote_datasource.dart';
import 'package:lopitalo/features/vitals/data/repositories/vitals_repository_impl.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_local_datasource.dart';
import 'package:lopitalo/features/handover/data/data_sources/remote_datasource/handover_remote_datasource.dart';
import 'package:lopitalo/features/handover/data/repositories/handover_repository_impl.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_local_datasource.dart';
import 'package:lopitalo/features/lab/data/data_sources/remote_datasource/lab_remote_datasource.dart';
import 'package:lopitalo/features/lab/data/repositories/lab_repository_impl.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/data_sources/remote_datasource/alerts_remote_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/alerts_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_local_datasource.dart';
import 'package:lopitalo/features/audit/data/data_sources/remote_datasource/audit_remote_datasource.dart';
import 'package:lopitalo/features/audit/data/repositories/audit_repository_impl.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';

final sl = GetIt.instance;

/// Enregistre toutes les dépendances de l'application.
///
/// À appeler une seule fois, dans `main()`, avant `runApp`.
/// Règles (voir AGENTS.md) : `registerFactory` pour les blocs,
/// `registerLazySingleton` pour les use cases, repositories et datasources.
Future<void> initDi() async {
  /* =============================REPOSITORIES=========================== */
  sl.registerLazySingleton<SyncRepository>(() => SyncRepositoryImpl());
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl());
  sl.registerLazySingleton<HomeRepository>(() => HomeRepositoryImpl());
  sl.registerLazySingleton<UsersRepository>(() => UsersRepositoryImpl());
  sl.registerLazySingleton<WardRepository>(() => WardRepositoryImpl());
  sl.registerLazySingleton<PatientsRepository>(() => PatientsRepositoryImpl());
  sl.registerLazySingleton<VitalsRepository>(() => VitalsRepositoryImpl());
  sl.registerLazySingleton<HandoverRepository>(() => HandoverRepositoryImpl());
  sl.registerLazySingleton<LabRepository>(() => LabRepositoryImpl());
  sl.registerLazySingleton<AlertsRepository>(() => AlertsRepositoryImpl());
  sl.registerLazySingleton<AuditRepository>(() => AuditRepositoryImpl());

  /* =============================USECASES=============================== */
  // Aucun use case pour l'instant.

  /* =============================BLOC=================================== */
  sl.registerFactory<SyncBloc>(() => SyncBloc());
  sl.registerFactory<AuthBloc>(() => AuthBloc());
  sl.registerFactory<HomeBloc>(() => HomeBloc());
  sl.registerFactory<UsersBloc>(() => UsersBloc());
  sl.registerFactory<WardBloc>(() => WardBloc());
  sl.registerFactory<PatientsBloc>(() => PatientsBloc());
  sl.registerFactory<VitalsBloc>(() => VitalsBloc());
  sl.registerFactory<HandoverBloc>(() => HandoverBloc());
  sl.registerFactory<LabBloc>(() => LabBloc());
  sl.registerFactory<AlertsBloc>(() => AlertsBloc());
  sl.registerFactory<AuditBloc>(() => AuditBloc());

  /* =============================DATASOURCES========================= */
  sl.registerLazySingleton<SyncLocalDataSource>(() => SyncLocalDataSource());
  sl.registerLazySingleton<SyncRemoteDataSource>(
    () => SyncRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(() => AuthLocalDataSource());
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<HomeLocalDataSource>(() => HomeLocalDataSource());
  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<UsersLocalDataSource>(() => UsersLocalDataSource());
  sl.registerLazySingleton<UsersRemoteDataSource>(
    () => UsersRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<WardLocalDataSource>(() => WardLocalDataSource());
  sl.registerLazySingleton<WardRemoteDataSource>(
    () => WardRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<PatientsLocalDataSource>(
    () => PatientsLocalDataSource(),
  );
  sl.registerLazySingleton<PatientsRemoteDataSource>(
    () => PatientsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<VitalsLocalDataSource>(
    () => VitalsLocalDataSource(),
  );
  sl.registerLazySingleton<VitalsRemoteDataSource>(
    () => VitalsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<HandoverLocalDataSource>(
    () => HandoverLocalDataSource(),
  );
  sl.registerLazySingleton<HandoverRemoteDataSource>(
    () => HandoverRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<LabLocalDataSource>(() => LabLocalDataSource());
  sl.registerLazySingleton<LabRemoteDataSource>(
    () => LabRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AlertsLocalDataSource>(
    () => AlertsLocalDataSource(),
  );
  sl.registerLazySingleton<AlertsRemoteDataSource>(
    () => AlertsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuditLocalDataSource>(() => AuditLocalDataSource());
  sl.registerLazySingleton<AuditRemoteDataSource>(
    () => AuditRemoteDataSourceImpl(),
  );

  /* =============================EXTERNAL=========================== */
  // Base locale, client Supabase… quand ils seront ajoutés.
}

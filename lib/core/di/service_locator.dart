import 'package:lopitalo/features/establishment/domain/repositories/registration_store.dart';
import 'package:lopitalo/features/establishment/data/repositories/registration_store_impl.dart';
import 'package:lopitalo/features/establishment/domain/usecases/save_registration.dart';
import 'package:lopitalo/features/establishment/domain/usecases/submit_registration.dart';
import 'package:get_it/get_it.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/data_sources/remote_datasource/alerts_remote_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/alerts_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/get_alerts_data.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_local_datasource.dart';
import 'package:lopitalo/features/audit/data/data_sources/remote_datasource/audit_remote_datasource.dart';
import 'package:lopitalo/features/audit/data/repositories/audit_repository_impl.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/auth_remote_datasource.dart';
import 'package:lopitalo/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';
import 'package:lopitalo/features/establishment/data/data_sources/remote_datasource/establishment_remote_datasource.dart';
import 'package:lopitalo/features/establishment/data/repositories/establishment_repository_impl.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_local_datasource.dart';
import 'package:lopitalo/features/handover/data/data_sources/remote_datasource/handover_remote_datasource.dart';
import 'package:lopitalo/features/handover/data/repositories/handover_repository_impl.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';
import 'package:lopitalo/features/handover/domain/usecases/get_handover_data.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_local_datasource.dart';
import 'package:lopitalo/features/home/data/data_sources/remote_datasource/home_remote_datasource.dart';
import 'package:lopitalo/features/home/data/repositories/home_repository_impl.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';
import 'package:lopitalo/features/home/domain/usecases/get_home_overview.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_local_datasource.dart';
import 'package:lopitalo/features/lab/data/data_sources/remote_datasource/lab_remote_datasource.dart';
import 'package:lopitalo/features/lab/data/repositories/lab_repository_impl.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';
import 'package:lopitalo/features/lab/domain/usecases/get_lab_data.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/onboarding/data/data_sources/local_datasource/onboarding_local_datasource.dart';
import 'package:lopitalo/features/onboarding/data/data_sources/remote_datasource/onboarding_remote_datasource.dart';
import 'package:lopitalo/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:lopitalo/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:lopitalo/features/onboarding/domain/usecases/get_onboarding_content.dart';
import 'package:lopitalo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:lopitalo/features/patients/data/data_sources/local_datasource/patients_local_datasource.dart';
import 'package:lopitalo/features/patients/data/data_sources/remote_datasource/patients_remote_datasource.dart';
import 'package:lopitalo/features/patients/data/repositories/patients_repository_impl.dart';
import 'package:lopitalo/features/patients/domain/repositories/patients_repository.dart';
import 'package:lopitalo/features/patients/domain/usecases/get_patients_data.dart';
import 'package:lopitalo/features/patients/domain/usecases/search_patients.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_local_datasource.dart';
import 'package:lopitalo/features/settings/data/data_sources/remote_datasource/settings_remote_datasource.dart';
import 'package:lopitalo/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:lopitalo/features/settings/domain/repositories/settings_repository.dart';
import 'package:lopitalo/features/settings/domain/usecases/get_settings_data.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/sync/data/data_sources/local_datasource/sync_local_datasource.dart';
import 'package:lopitalo/features/sync/data/data_sources/remote_datasource/sync_remote_datasource.dart';
import 'package:lopitalo/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/get_sync_data.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/users_local_datasource.dart';
import 'package:lopitalo/features/users/data/data_sources/remote_datasource/users_remote_datasource.dart';
import 'package:lopitalo/features/users/data/repositories/users_repository_impl.dart';
import 'package:lopitalo/features/users/domain/repositories/users_repository.dart';
import 'package:lopitalo/features/users/domain/usecases/get_staff_data.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import 'package:lopitalo/features/vitals/data/data_sources/remote_datasource/vitals_remote_datasource.dart';
import 'package:lopitalo/features/vitals/data/repositories/vitals_repository_impl.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';
import 'package:lopitalo/features/vitals/domain/usecases/get_vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';
import 'package:lopitalo/features/ward/data/data_sources/remote_datasource/ward_remote_datasource.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';
import 'package:lopitalo/features/ward/domain/usecases/get_ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

final sl = GetIt.instance;

/// Enregistre toutes les dépendances de l'application.
///
/// À appeler une seule fois, dans `main()`, avant `runApp`.
/// Règles (voir AGENTS.md) : `registerFactory` pour les blocs,
/// `registerLazySingleton` pour les use cases, repositories et datasources.
Future<void> initDi() async {
  await EstablishmentRemoteDataSourceImpl.initialize();
  sl.registerLazySingleton<RegistrationStore>(
    () => RegistrationStoreImpl(sl(), sl()),
  );
  sl.registerLazySingleton(() => SaveRegistration(sl()));
  sl.registerLazySingleton(() => SubmitRegistration(sl()));
  sl.registerLazySingleton(() => VerifyRegistration(sl()));
  sl.registerLazySingleton(() => ResendRegistration(sl()));
  /* =============================REPOSITORIES=========================== */
  sl.registerLazySingleton<OnboardingRepository>(
    () => OnboardingRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
  sl.registerLazySingleton<EstablishmentRepository>(
    () => EstablishmentRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<HomeRepository>(() => HomeRepositoryImpl(sl()));
  sl.registerLazySingleton<WardRepository>(() => WardRepositoryImpl(sl()));
  sl.registerLazySingleton<PatientsRepository>(
    () => PatientsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<VitalsRepository>(() => VitalsRepositoryImpl(sl()));
  sl.registerLazySingleton<HandoverRepository>(
    () => HandoverRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<LabRepository>(() => LabRepositoryImpl(sl()));
  sl.registerLazySingleton<AlertsRepository>(() => AlertsRepositoryImpl(sl()));
  sl.registerLazySingleton<UsersRepository>(() => UsersRepositoryImpl(sl()));
  sl.registerLazySingleton<AuditRepository>(() => AuditRepositoryImpl(sl()));
  sl.registerLazySingleton<SyncRepository>(() => SyncRepositoryImpl(sl()));
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl()),
  );

  /* =============================USECASES=============================== */
  sl.registerLazySingleton(() => GetOnboardingContent(sl()));
  sl.registerLazySingleton(() => GetAccessContext(sl()));
  sl.registerLazySingleton(() => SignIn(sl()));
  sl.registerLazySingleton(() => GetRegistrationDraft(sl()));
  sl.registerLazySingleton(() => GetHomeOverview(sl()));
  sl.registerLazySingleton(() => GetWardPlan(sl()));
  sl.registerLazySingleton(() => GetPatientsData(sl()));
  sl.registerLazySingleton(SearchPatients.new);
  sl.registerLazySingleton(() => GetVitalsData(sl()));
  sl.registerLazySingleton(() => GetHandoverData(sl()));
  sl.registerLazySingleton(() => GetLabData(sl()));
  sl.registerLazySingleton(() => GetAlertsData(sl()));
  sl.registerLazySingleton(() => GetStaffData(sl()));
  sl.registerLazySingleton(() => GetAuditData(sl()));
  sl.registerLazySingleton(() => GetSyncData(sl()));
  sl.registerLazySingleton(() => GetSettingsData(sl()));

  /* =============================BLOC=================================== */
  sl.registerFactory<SessionCubit>(() => SessionCubit());
  sl.registerFactory<OnboardingBloc>(() => OnboardingBloc(sl()));
  sl.registerFactory<AuthBloc>(() => AuthBloc(sl(), sl()));
  sl.registerFactory<EstablishmentBloc>(
    () => EstablishmentBloc(
      sl(),
      save: sl(),
      submit: sl(),
      verify: sl(),
      resend: sl(),
    ),
  );
  sl.registerFactory<HomeBloc>(() => HomeBloc(sl()));
  sl.registerFactory<WardBloc>(() => WardBloc(sl()));
  sl.registerFactory<PatientsBloc>(() => PatientsBloc(sl(), sl()));
  sl.registerFactory<VitalsBloc>(() => VitalsBloc(sl()));
  sl.registerFactory<HandoverBloc>(() => HandoverBloc(sl()));
  sl.registerFactory<LabBloc>(() => LabBloc(sl()));
  sl.registerFactory<AlertsBloc>(() => AlertsBloc(sl()));
  sl.registerFactory<UsersBloc>(() => UsersBloc(sl()));
  sl.registerFactory<AuditBloc>(() => AuditBloc(sl()));
  sl.registerFactory<SyncBloc>(() => SyncBloc(sl()));
  sl.registerFactory<SettingsBloc>(() => SettingsBloc(sl()));

  /* =============================DATASOURCES========================= */
  sl.registerLazySingleton<OnboardingLocalDataSource>(
    () => OnboardingLocalDataSource(),
  );
  sl.registerLazySingleton<OnboardingRemoteDataSource>(
    () => OnboardingRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(() => AuthLocalDataSource());
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<EstablishmentLocalDataSource>(
    () => EstablishmentLocalDataSource(),
  );
  sl.registerLazySingleton<EstablishmentRemoteDataSource>(
    () => EstablishmentRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<HomeLocalDataSource>(() => HomeLocalDataSource());
  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(),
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
  sl.registerLazySingleton<UsersLocalDataSource>(() => UsersLocalDataSource());
  sl.registerLazySingleton<UsersRemoteDataSource>(
    () => UsersRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuditLocalDataSource>(() => AuditLocalDataSource());
  sl.registerLazySingleton<AuditRemoteDataSource>(
    () => AuditRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<SyncLocalDataSource>(() => SyncLocalDataSource());
  sl.registerLazySingleton<SyncRemoteDataSource>(
    () => SyncRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSource(),
  );
  sl.registerLazySingleton<SettingsRemoteDataSource>(
    () => SettingsRemoteDataSourceImpl(),
  );

  /* =============================EXTERNAL=========================== */
  // Base locale, client Supabase… quand ils seront ajoutés.
}

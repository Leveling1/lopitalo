import 'package:lopitalo/features/sync/data/background/push_notifications.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/unseen_notifications_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/unseen_notifications_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/repositories/unseen_notifications_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_unseen_notifications.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/unseen_notifications_cubit.dart';
import 'package:lopitalo/features/sync/presentation/bloc/application_refresh_cubit.dart';
import 'package:lopitalo/features/sync/domain/usecases/refresh_application_data.dart';
import 'package:lopitalo/features/sync/data/backend/sync_backend_factory.dart';
import 'package:lopitalo/core/sync/backend_credentials.dart';
import 'package:lopitalo/features/sync/data/background/backend_sync_scheduler.dart';
import 'package:lopitalo/features/sync/data/repositories/backend_sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/repositories/backend_sync_repository.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_backend.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_backend_sync.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/lab_result_notifications_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/lab_result_notifications_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/repositories/lab_result_notifications_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_lab_result_notifications.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/lab_result_notifications_cubit.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/discharge_notification_gateway.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/discharge_notifications_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/discharge_notifications_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/repositories/discharge_notifications_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/reconcile_discharge_notifications.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/discharge_notifications_cubit.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/notification_taps_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/notification_taps_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/repositories/notification_taps_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/notification_taps.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/notification_taps_cubit.dart';
import 'package:lopitalo/features/users/data/data_sources/local_datasource/invitation_revocations.dart';
import 'package:lopitalo/features/ward/domain/usecases/manage_ward_rooms.dart';
import 'package:lopitalo/features/sync/domain/repositories/sync_control_repository.dart';
import 'package:lopitalo/features/sync/domain/usecases/resolve_sync_conflict.dart';
import 'package:lopitalo/features/sync/data/local_engine/enrollment_service.dart';
import 'package:lopitalo/features/sync/data/local_engine/local_sync_engine.dart';
import 'package:lopitalo/features/sync/data/local_engine/transit_cipher.dart';
import 'package:lopitalo/features/sync/data/transport/peer_transport_factory.dart';
import 'package:lopitalo/features/sync/data/repositories/local_sync_repository_impl.dart';
import 'package:lopitalo/features/sync/domain/repositories/local_sync_repository.dart';
import 'package:lopitalo/features/sync/domain/repositories/peer_transport.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_local_sync.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_draft.dart';
import 'package:lopitalo/features/establishment/domain/repositories/registration_draft_repository.dart';
import 'package:lopitalo/features/establishment/domain/repositories/registration_store.dart';
import 'package:lopitalo/features/establishment/data/repositories/registration_store_impl.dart';
import 'package:lopitalo/features/establishment/domain/usecases/save_registration.dart';
import 'package:lopitalo/features/establishment/domain/usecases/submit_registration.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:lopitalo/core/access/current_account.dart';
import 'package:lopitalo/core/database/database_manager.dart';
import 'package:lopitalo/core/database/device_context.dart';
import 'package:lopitalo/core/database/local_writer.dart';
import 'package:lopitalo/core/database/services/owner_copy_installer.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/owner_copy_installer_impl.dart';
import 'package:lopitalo/core/clinical/clinical_context.dart';
import 'package:lopitalo/core/database/services/account_directory.dart';
import 'package:lopitalo/core/database/services/care_task_store.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import 'package:lopitalo/core/usecases/watch_clinical_changes.dart';
import 'package:lopitalo/core/database/services/local_session_store.dart';
import 'package:lopitalo/core/security/device_keys.dart';
import 'package:lopitalo/core/security/device_lock.dart';
import 'package:lopitalo/core/security/password_hasher.dart';
import 'package:lopitalo/core/security/secret_store.dart';
import 'package:lopitalo/core/session/session_gate.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/features/alerts/data/data_sources/local_datasource/alerts_local_datasource.dart';
import 'package:lopitalo/features/alerts/data/data_sources/remote_datasource/alerts_remote_datasource.dart';
import 'package:lopitalo/features/alerts/data/repositories/alerts_repository_impl.dart';
import 'package:lopitalo/features/alerts/domain/repositories/alerts_repository.dart';
import 'package:lopitalo/features/alerts/domain/usecases/alerts_usecases.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/features/audit/data/data_sources/local_datasource/audit_local_datasource.dart';
import 'package:lopitalo/features/audit/data/data_sources/remote_datasource/audit_remote_datasource.dart';
import 'package:lopitalo/features/audit/data/repositories/audit_repository_impl.dart';
import 'package:lopitalo/features/audit/domain/repositories/audit_repository.dart';
import 'package:lopitalo/features/audit/domain/usecases/get_audit_data.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/auth_local_datasource.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/auth_remote_datasource.dart';
import 'package:lopitalo/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lopitalo/features/auth/data/data_sources/local_datasource/invite_claim_store.dart';
import 'package:lopitalo/features/auth/data/data_sources/remote_datasource/staff_invite_remote_datasource.dart';
import 'package:lopitalo/features/auth/domain/repositories/auth_repository.dart';
import 'package:lopitalo/features/auth/data/repositories/auth_session_gate.dart';
import 'package:lopitalo/features/auth/domain/usecases/activate_account.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_establishment_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/check_invite_code.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_access_context.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_current_session.dart';
import 'package:lopitalo/features/auth/domain/usecases/get_start_point.dart';
import 'package:lopitalo/features/auth/domain/usecases/unlock_session.dart';
import 'package:lopitalo/features/auth/domain/usecases/sign_in.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/establishment/data/data_sources/local_datasource/establishment_local_datasource.dart';
import 'package:lopitalo/features/establishment/data/data_sources/remote_datasource/establishment_remote_datasource.dart';
import 'package:lopitalo/features/establishment/data/repositories/establishment_repository_impl.dart';
import 'package:lopitalo/features/establishment/domain/repositories/establishment_repository.dart';
import 'package:lopitalo/features/establishment/domain/usecases/get_registration_template.dart';
import 'package:lopitalo/features/establishment/domain/usecases/register_establishment.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';
import 'package:lopitalo/features/handover/data/data_sources/local_datasource/handover_local_datasource.dart';
import 'package:lopitalo/features/handover/data/data_sources/remote_datasource/handover_remote_datasource.dart';
import 'package:lopitalo/features/handover/data/repositories/handover_repository_impl.dart';
import 'package:lopitalo/features/handover/domain/repositories/handover_repository.dart';
import 'package:lopitalo/features/handover/domain/usecases/handover_usecases.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:lopitalo/features/home/data/data_sources/local_datasource/home_local_datasource.dart';
import 'package:lopitalo/features/home/data/data_sources/remote_datasource/home_remote_datasource.dart';
import 'package:lopitalo/features/home/data/repositories/home_repository_impl.dart';
import 'package:lopitalo/features/home/domain/repositories/home_repository.dart';
import 'package:lopitalo/features/home/domain/usecases/home_usecases.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
import 'package:lopitalo/features/lab/data/data_sources/local_datasource/lab_local_datasource.dart';
import 'package:lopitalo/features/lab/data/data_sources/remote_datasource/lab_remote_datasource.dart';
import 'package:lopitalo/features/lab/data/repositories/lab_repository_impl.dart';
import 'package:lopitalo/features/lab/domain/repositories/lab_repository.dart';
import 'package:lopitalo/features/lab/domain/usecases/lab_usecases.dart';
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
import 'package:lopitalo/features/patients/domain/usecases/patient_usecases.dart';
import 'package:lopitalo/features/patients/domain/usecases/search_patients.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/settings/data/data_sources/local_datasource/settings_local_datasource.dart';
import 'package:lopitalo/features/settings/data/data_sources/remote_datasource/settings_remote_datasource.dart';
import 'package:lopitalo/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:lopitalo/features/settings/domain/repositories/settings_repository.dart';
import 'package:lopitalo/features/settings/domain/usecases/get_settings_data.dart';
import 'package:lopitalo/features/settings/domain/usecases/settings_usecases.dart';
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
import 'package:lopitalo/features/users/domain/usecases/staff_usecases.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/vitals/data/data_sources/local_datasource/vitals_local_datasource.dart';
import 'package:lopitalo/features/vitals/data/data_sources/remote_datasource/vitals_remote_datasource.dart';
import 'package:lopitalo/features/vitals/data/repositories/vitals_repository_impl.dart';
import 'package:lopitalo/features/vitals/domain/repositories/vitals_repository.dart';
import 'package:lopitalo/features/vitals/domain/usecases/vitals_usecases.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:lopitalo/features/ward/data/data_sources/local_datasource/ward_local_datasource.dart';
import 'package:lopitalo/features/ward/data/data_sources/remote_datasource/ward_remote_datasource.dart';
import 'package:lopitalo/features/ward/data/repositories/ward_repository_impl.dart';
import 'package:lopitalo/features/ward/domain/repositories/ward_repository.dart';
import 'package:lopitalo/features/ward/domain/usecases/ward_usecases.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

final sl = GetIt.instance;

/// Échange avec le serveur demandé par une invitation : le journal doit être
/// parti avant le code, et un code récent doit être arrivé. Sans réseau,
/// l'invitation continue avec ce que le téléphone connaît.
Future<void> _refreshFromServer() =>
    sl<RunBackendSync>()(NoParams()).timeout(const Duration(seconds: 20));

/// Enregistre toutes les dépendances de l'application.
///
/// À appeler une seule fois, dans `main()`, avant `runApp`.
/// Règles (voir AGENTS.md) : `registerFactory` pour les blocs,
/// `registerLazySingleton` pour les use cases, repositories et datasources.
Future<void> initDi() async {
  /* =============================EXTERNAL=============================== */
  // Base locale chiffrée, clés de l'appareil, compte connecté.
  sl.registerLazySingleton<SecretStore>(DeviceSecretStore.new);
  sl.registerLazySingleton(() => DatabaseManager(sl()));
  sl.registerLazySingleton(() => DeviceKeys(sl()));
  sl.registerLazySingleton(() => BackendCredentials(sl(), sl()));
  sl.registerLazySingleton(
    () => PushNotifications(sl(), sl()),
    dispose: (push) => push.dispose(),
  );
  sl.registerLazySingleton<SyncBackend>(
    () => createSyncBackend(
      keys: sl(),
      credentials: sl(),
      registration: sl<PushNotifications>().registration,
    ),
  );
  sl.registerLazySingleton<BackendSyncRepository>(
    () => BackendSyncRepositoryImpl(
      manager: sl(),
      context: sl(),
      backend: sl(),
      clinical: sl(),
      writer: sl(),
    ),
  );
  sl.registerLazySingleton(() => RunBackendSync(sl()));
  sl.registerLazySingleton(() => RefreshApplicationData(sl(), sl()));
  sl.registerFactory(() => ApplicationRefreshCubit(sl()));
  sl.registerLazySingleton(
    () => BackendSyncScheduler(sl(), sl(), sl(), sl()),
    dispose: (scheduler) => scheduler.stop(),
  );
  sl.registerLazySingleton(DeviceContextHolder.new);
  sl.registerLazySingleton(CurrentAccountHolder.new);
  sl.registerLazySingleton(PasswordHasher.new);
  sl.registerLazySingleton<DeviceLock>(SystemDeviceLock.new);
  sl.registerLazySingleton(() => LocalWriter(sl(), sl(), sl()));
  sl.registerLazySingleton(() => LocalSessionStore(sl(), sl()));
  sl.registerLazySingleton(() => AccountDirectory(sl()));
  sl.registerLazySingleton<SessionGate>(
    () => AuthSessionGate(sl(), sl(), sl()),
  );
  sl.registerLazySingleton(() => WatchClinicalChanges(sl()));
  sl.registerLazySingleton(ClinicalContext.new);
  sl.registerLazySingleton(() => ClinicalReader(sl(), sl(), sl()));
  sl.registerLazySingleton(() => CareTaskStore(sl(), sl()));

  sl.registerLazySingleton<RegistrationStore>(
    () => RegistrationStoreImpl(sl(), sl()),
  );
  sl.registerLazySingleton<RegistrationDraftRepository>(
    () => EstablishmentRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetRegistrationDraft(sl()));
  sl.registerLazySingleton(() => SaveRegistration(sl()));
  sl.registerLazySingleton(() => SubmitRegistration(sl()));
  sl.registerLazySingleton(() => VerifyRegistration(sl()));
  sl.registerLazySingleton(() => ResendRegistration(sl()));

  /* =============================REPOSITORIES=========================== */
  sl.registerLazySingleton<OnboardingRepository>(
    () => OnboardingRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      sl(),
      sl(),
      platform: kIsWeb ? 'web' : defaultTargetPlatform.name,
      invites: sl(),
      claims: sl(),
      refresh: _refreshFromServer,
    ),
  );
  sl.registerLazySingleton<EstablishmentRepository>(
    () => EstablishmentRepositoryImpl(sl(), sl()),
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
  sl.registerLazySingleton(() => InvitationRevocations(sl()));
  sl.registerLazySingleton<UsersRepository>(
    () => UsersRepositoryImpl(sl(), sl(), sl(), _refreshFromServer),
  );
  sl.registerLazySingleton<AuditRepository>(() => AuditRepositoryImpl(sl()));
  sl.registerLazySingleton<SyncRepository>(() => SyncRepositoryImpl(sl()));
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl()),
  );

  /* =============================USECASES=============================== */
  sl.registerLazySingleton(() => GetOnboardingContent(sl()));
  sl.registerLazySingleton(() => GetAccessContext(sl()));
  sl.registerLazySingleton(() => GetStartPoint(sl()));
  sl.registerLazySingleton(() => GetCurrentSession(sl()));
  sl.registerLazySingleton(() => SignIn(sl()));
  sl.registerLazySingleton(() => CheckEstablishmentCode(sl()));
  sl.registerLazySingleton(() => CheckInviteCode(sl()));
  sl.registerLazySingleton(() => ActivateAccount(sl()));
  sl.registerLazySingleton(() => UnlockSession(sl()));
  sl.registerLazySingleton(() => GetRegistrationTemplate(sl()));
  sl.registerLazySingleton(() => RegisterEstablishment(sl()));
  sl.registerLazySingleton(() => GetHomeOverview(sl(), sl()));
  sl.registerLazySingleton(() => OpenHomePatient(sl(), sl()));
  sl.registerLazySingleton(() => OpenHomeExam(sl(), sl()));
  sl.registerLazySingleton(() => CompleteHomeTask(sl(), sl()));
  sl.registerLazySingleton(() => GetWardPlan(sl(), sl()));
  sl.registerLazySingleton(() => SelectWardBed(sl(), sl()));
  sl.registerLazySingleton(() => SelectWardService(sl(), sl()));
  sl.registerLazySingleton(() => MarkBedSeen(sl(), sl()));
  sl.registerLazySingleton(() => ChangeBed(sl(), sl()));
  sl.registerLazySingleton(() => SetBedAvailable(sl(), sl()));
  sl.registerLazySingleton(() => AddWardRoom(sl(), sl()));
  sl.registerLazySingleton(() => UpdateWardRoom(sl(), sl()));
  sl.registerLazySingleton(() => DeleteWardRoom(sl(), sl()));
  sl.registerLazySingleton(() => GetPatientsData(sl(), sl()));
  sl.registerLazySingleton(() => OpenPatientFile(sl(), sl()));
  sl.registerLazySingleton(() => AdmitPatient(sl(), sl()));
  sl.registerLazySingleton(() => MarkPatientSeen(sl(), sl()));
  sl.registerLazySingleton(() => AddClinicalFollowup(sl(), sl()));
  sl.registerLazySingleton(() => UpdatePatient(sl(), sl()));
  sl.registerLazySingleton(() => DischargePatient(sl(), sl()));
  sl.registerLazySingleton(SearchPatients.new);
  sl.registerLazySingleton(() => GetVitalsData(sl(), sl()));
  sl.registerLazySingleton(() => RecordVitals(sl(), sl()));
  sl.registerLazySingleton(() => GetHandoverData(sl(), sl()));
  sl.registerLazySingleton(() => AddHandover(sl(), sl()));
  sl.registerLazySingleton(() => SetTaskDone(sl(), sl()));
  sl.registerLazySingleton(() => OpenTaskPatient(sl(), sl()));
  sl.registerLazySingleton(() => GetLabData(sl(), sl()));
  sl.registerLazySingleton(() => RequestExams(sl(), sl()));
  sl.registerLazySingleton(() => ReceiveSample(sl(), sl()));
  sl.registerLazySingleton(() => RecordLabResult(sl(), sl()));
  sl.registerLazySingleton(() => GetAlertsData(sl(), sl()));
  sl.registerLazySingleton(() => MarkAlertSeen(sl(), sl()));
  sl.registerLazySingleton(() => OpenAlert(sl(), sl()));
  sl.registerLazySingleton(() => ReceiveUrgentExam(sl(), sl()));
  sl.registerLazySingleton(() => SnoozeAlert(sl(), sl()));
  sl.registerLazySingleton(() => CreateReminder(sl(), sl()));
  sl.registerLazySingleton(() => SetAlertRule(sl(), sl()));
  sl.registerLazySingleton(() => GetStaffData(sl(), sl()));
  sl.registerLazySingleton(() => CreateStaffAccount(sl(), sl()));
  sl.registerLazySingleton(() => IssueActivationCode(sl(), sl()));
  sl.registerLazySingleton(() => PublishStaffInvitation(sl(), sl()));
  sl.registerLazySingleton(() => SetAccountSuspended(sl(), sl()));
  sl.registerLazySingleton(() => UpdateStaffAssignment(sl(), sl()));
  sl.registerLazySingleton(() => GetAuditData(sl(), sl()));
  sl.registerLazySingleton(() => GetAuditLog(sl(), sl()));
  sl.registerLazySingleton(() => GetStayHistory(sl(), sl()));
  sl.registerLazySingleton(() => GetRecordAccesses(sl(), sl()));
  sl.registerLazySingleton(() => GetAccessesByAccount(sl(), sl()));
  sl.registerLazySingleton(() => GetSyncData(sl()));
  sl.registerLazySingleton<SyncControlRepository>(
    () => sl<SyncRepository>() as SyncControlRepository,
  );
  sl.registerLazySingleton(() => ResolveSyncConflict(sl()));
  sl.registerLazySingleton(() => WatchSyncActivity(sl()));
  sl.registerLazySingleton<PeerTransport>(createPeerTransport);
  sl.registerLazySingleton(() => EstablishmentKeyStore(sl()));
  sl.registerLazySingleton(
    () => EnrollmentService(
      manager: sl(),
      context: sl(),
      current: sl(),
      keys: sl(),
      keyStore: sl(),
      writer: sl(),
      sessions: sl(),
      transport: sl(),
      platform: kIsWeb ? 'web' : defaultTargetPlatform.name,
    ),
  );
  sl.registerLazySingleton(
    () => LocalSyncEngine(
      manager: sl(),
      context: sl(),
      keys: sl(),
      keyStore: sl(),
      writer: sl(),
      clinical: sl(),
      transport: sl(),
      enrollment: sl(),
    ),
  );
  sl.registerLazySingleton<LocalSyncRepository>(
    () => LocalSyncRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => RunLocalSync(sl()));
  sl.registerLazySingleton(() => GetSettingsData(sl(), sl()));
  sl.registerLazySingleton(() => SavePriority(sl(), sl()));
  sl.registerLazySingleton(() => SavePriorities(sl(), sl()));
  sl.registerLazySingleton(() => SaveSettingsRole(sl(), sl()));
  sl.registerLazySingleton(() => SetSettingsTextSize(sl(), sl()));
  sl.registerLazySingleton(() => SaveShiftHours(sl(), sl()));

  /* =============================BLOC=================================== */
  sl.registerFactory<SessionCubit>(
    () => SessionCubit(sl(), refresh: sl<GetCurrentSession>(), watch: sl()),
  );
  sl.registerFactory<OnboardingBloc>(() => OnboardingBloc(sl()));
  sl.registerFactory<AuthBloc>(
    () => AuthBloc(
      getAccessContext: sl(),
      getStartPoint: sl(),
      getCurrentSession: sl(),
      signIn: sl(),
      checkEstablishment: sl(),
      checkInvite: sl(),
      activate: sl(),
      unlock: sl(),
    ),
  );
  sl.registerFactory<EstablishmentBloc>(
    () => EstablishmentBloc(
      sl(),
      sl(),
      save: sl(),
      getDraft: sl(),
      submit: sl(),
      verify: sl(),
      resend: sl(),
    ),
  );
  sl.registerFactory<HomeBloc>(
    () => HomeBloc(
      getHomeOverview: sl(),
      openExam: sl(),
      openPatient: sl(),
      completeTask: sl(),
      watch: sl(),
    ),
  );
  sl.registerFactory<WardBloc>(
    () => WardBloc(
      getWardPlan: sl(),
      selectService: sl(),
      selectBed: sl(),
      markSeen: sl(),
      changeBed: sl(),
      setAvailable: sl(),
      addRoom: sl(),
      updateRoom: sl(),
      deleteRoom: sl(),
      watch: sl(),
    ),
  );
  sl.registerFactory<PatientsBloc>(
    () => PatientsBloc(
      getPatientsData: sl(),
      selectAdmissionService: sl(),
      openFile: sl(),
      admit: sl(),
      addClinicalFollowup: sl(),
      updatePatient: sl(),
      markSeen: sl(),
      discharge: sl(),
      searchPatients: sl(),
      watch: sl(),
    ),
  );
  sl.registerFactory<VitalsBloc>(
    () => VitalsBloc(getVitalsData: sl(), record: sl(), watch: sl()),
  );
  sl.registerFactory<HandoverBloc>(
    () => HandoverBloc(
      getHandoverData: sl(),
      addHandover: sl(),
      setTaskDone: sl(),
      openTask: sl(),
      watch: sl(),
    ),
  );
  sl.registerFactory<LabBloc>(
    () => LabBloc(
      getLabData: sl(),
      requestExams: sl(),
      receiveSample: sl(),
      recordResult: sl(),
      watch: sl(),
    ),
  );
  sl.registerFactory<AlertsBloc>(
    () => AlertsBloc(
      getAlertsData: sl(),
      markSeen: sl(),
      openAlert: sl(),
      receiveExam: sl(),
      snooze: sl(),
      createReminder: sl(),
      setRule: sl(),
      watch: sl(),
    ),
  );
  sl.registerLazySingleton(
    () => NotificationTapsLocalDataSource(
      manager: sl(),
      reader: sl(),
      context: sl(),
    ),
  );
  sl.registerLazySingleton<NotificationTapsRepository>(
    () => NotificationTapsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => WatchNotificationTaps(sl()));
  sl.registerLazySingleton(() => OpenNotificationTarget(sl(), sl()));
  sl.registerFactory(() => NotificationTapsCubit(sl(), sl()));
  sl.registerLazySingleton<LabResultNotificationGateway>(
    SystemLabResultNotificationGateway.new,
  );
  sl.registerLazySingleton(
    () => LabResultNotificationsLocalDataSource(
      manager: sl(),
      current: sl(),
      gateway: sl(),
    ),
  );
  sl.registerLazySingleton<LabResultNotificationsRepository>(
    () => LabResultNotificationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => ReconcileLabResultNotifications(sl()));
  sl.registerFactory(() => LabResultNotificationsCubit(sl(), sl()));
  sl.registerLazySingleton<DischargeNotificationGateway>(
    SystemDischargeNotificationGateway.new,
  );
  sl.registerLazySingleton(
    () => DischargeNotificationsLocalDataSource(
      manager: sl(),
      current: sl(),
      gateway: sl(),
    ),
  );
  sl.registerLazySingleton<DischargeNotificationsRepository>(
    () => DischargeNotificationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => ReconcileDischargeNotifications(sl()));
  sl.registerFactory(() => DischargeNotificationsCubit(sl(), sl()));
  sl.registerLazySingleton<UnseenNotificationGateway>(
    SystemUnseenNotificationGateway.new,
  );
  sl.registerLazySingleton(
    () => UnseenNotificationsLocalDataSource(
      manager: sl(),
      current: sl(),
      reader: sl(),
      gateway: sl(),
    ),
  );
  sl.registerLazySingleton<UnseenNotificationsRepository>(
    () => UnseenNotificationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => ReconcileUnseenNotifications(sl()));
  sl.registerFactory(() => UnseenNotificationsCubit(sl(), sl()));
  sl.registerFactory<UsersBloc>(
    () => UsersBloc(
      getStaffData: sl(),
      createAccount: sl(),
      issueCode: sl(),
      publishInvitation: sl(),
      setSuspended: sl(),
      updateAssignment: sl(),
      watch: sl(),
    ),
  );
  sl.registerFactory<AuditBloc>(
    () => AuditBloc(getAuditLog: sl(), getRecordAccesses: sl(), watch: sl()),
  );
  sl.registerFactory<SyncBloc>(
    () => SyncBloc(
      sl(),
      runLocal: sl(),
      watch: sl(),
      resolveConflict: sl(),
      watchActivity: sl(),
    ),
  );
  sl.registerLazySingleton(() => SaveSettingsService(sl(), sl()));
  sl.registerFactory<SettingsBloc>(
    () => SettingsBloc(
      getData: sl(),
      savePriorities: sl(),
      saveService: sl(),
      saveRole: sl(),
      setTextSize: sl(),
      saveShifts: sl(),
      watch: sl(),
    ),
  );

  /* =============================DATASOURCES========================= */
  sl.registerLazySingleton<OnboardingLocalDataSource>(
    () => OnboardingLocalDataSource(),
  );
  sl.registerLazySingleton<OnboardingRemoteDataSource>(
    () => OnboardingRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSource(
      manager: sl(),
      keys: sl(),
      writer: sl(),
      sessions: sl(),
      accounts: sl(),
      current: sl(),
      context: sl(),
      hasher: sl(),
      deviceLock: sl(),
    ),
  );
  sl.registerLazySingleton(() => InviteClaimStore(sl(), sl()));
  sl.registerLazySingleton<StaffInviteRemoteDataSource>(
    () => StaffInviteRemoteDataSourceImpl(credentials: sl()),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<OwnerCopyInstaller>(
    () => OwnerCopyInstallerImpl(sl(), sl()),
  );
  sl.registerLazySingleton<EstablishmentLocalDataSource>(
    () => EstablishmentLocalDataSource(
      copies: sl(),
      manager: sl(),
      keys: sl(),
      writer: sl(),
      sessions: sl(),
      accounts: sl(),
      current: sl(),
      hasher: sl(),
      platform: kIsWeb ? 'web' : defaultTargetPlatform.name,
    ),
  );
  sl.registerLazySingleton<EstablishmentRemoteDataSource>(
    () => EstablishmentRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<HomeLocalDataSource>(
    () => HomeLocalDataSource(
      manager: sl(),
      reader: sl(),
      context: sl(),
      current: sl(),
      sessions: sl(),
      tasks: sl(),
    ),
  );
  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<WardLocalDataSource>(
    () => WardLocalDataSource(
      manager: sl(),
      writer: sl(),
      reader: sl(),
      context: sl(),
    ),
  );
  sl.registerLazySingleton<WardRemoteDataSource>(
    () => WardRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<PatientsLocalDataSource>(
    () => PatientsLocalDataSource(
      manager: sl(),
      writer: sl(),
      reader: sl(),
      context: sl(),
      device: sl(),
      current: sl(),
      sessions: sl(),
    ),
  );
  sl.registerLazySingleton<PatientsRemoteDataSource>(
    () => PatientsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<VitalsLocalDataSource>(
    () => VitalsLocalDataSource(
      manager: sl(),
      writer: sl(),
      reader: sl(),
      context: sl(),
      current: sl(),
    ),
  );
  sl.registerLazySingleton<VitalsRemoteDataSource>(
    () => VitalsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<HandoverLocalDataSource>(
    () => HandoverLocalDataSource(
      manager: sl(),
      writer: sl(),
      reader: sl(),
      context: sl(),
      current: sl(),
      sessions: sl(),
      tasks: sl(),
    ),
  );
  sl.registerLazySingleton<HandoverRemoteDataSource>(
    () => HandoverRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<LabLocalDataSource>(
    () => LabLocalDataSource(
      manager: sl(),
      writer: sl(),
      reader: sl(),
      context: sl(),
      current: sl(),
    ),
  );
  sl.registerLazySingleton<LabRemoteDataSource>(
    () => LabRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AlertsLocalDataSource>(
    () => AlertsLocalDataSource(
      manager: sl(),
      writer: sl(),
      reader: sl(),
      context: sl(),
      current: sl(),
    ),
  );
  sl.registerLazySingleton<AlertsRemoteDataSource>(
    () => AlertsRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<UsersLocalDataSource>(
    () => UsersLocalDataSource(manager: sl(), writer: sl(), sessions: sl()),
  );
  sl.registerLazySingleton<UsersRemoteDataSource>(
    () => UsersRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuditLocalDataSource>(
    () => AuditLocalDataSource(manager: sl(), current: sl(), context: sl()),
  );
  sl.registerLazySingleton<AuditRemoteDataSource>(
    () => AuditRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<SyncLocalDataSource>(
    () => SyncLocalDataSource(manager: sl(), context: sl(), writer: sl()),
  );
  sl.registerLazySingleton<SyncRemoteDataSource>(
    () => SyncRemoteDataSourceImpl(keys: sl(), credentials: sl()),
  );
  sl.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSource(
      manager: sl(),
      writer: sl(),
      current: sl(),
      context: sl(),
    ),
  );
  sl.registerLazySingleton<SettingsRemoteDataSource>(
    () => SettingsRemoteDataSourceImpl(),
  );

  /* =============================EXTERNAL=========================== */
  // Base locale, client Supabase… quand ils seront ajoutés.
}

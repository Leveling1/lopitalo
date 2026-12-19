import 'package:lopitalo/features/alerts/presentation/bloc/unseen_notifications_cubit.dart';
import 'package:lopitalo/features/sync/presentation/bloc/application_refresh_cubit.dart';
import 'package:lopitalo/features/sync/presentation/widgets/application_refresh_boundary.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/lab_result_notifications_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/di/service_locator.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/discharge_notifications_cubit.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/notification_taps_cubit.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

/// Fournit les blocs de toutes les features à toute l'application.
///
/// Les blocs sont créés à la première utilisation (`lazy` par défaut),
/// donc une feature jamais ouverte ne coûte rien au démarrage. Chaque bloc
/// lit ses données dès sa création.
/// Une nouvelle feature ajoute ici son `BlocProvider`.
class BlocScope extends StatelessWidget {
  final Widget child;

  const BlocScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ApplicationRefreshCubit>(
          create: (_) => sl<ApplicationRefreshCubit>(),
        ),
        BlocProvider<NotificationTapsCubit>(
          // Dès le lancement : une notification a pu ouvrir l'application.
          lazy: false,
          create: (_) => sl<NotificationTapsCubit>(),
        ),
        BlocProvider<LabResultNotificationsCubit>(
          lazy: false,
          create: (_) => sl<LabResultNotificationsCubit>(),
        ),
        BlocProvider<UnseenNotificationsCubit>(
          lazy: false,
          create: (_) => sl<UnseenNotificationsCubit>(),
        ),
        BlocProvider<DischargeNotificationsCubit>(
          lazy: false,
          create: (_) => sl<DischargeNotificationsCubit>(),
        ),
        BlocProvider<SessionCubit>(create: (_) => sl<SessionCubit>()),
        BlocProvider<OnboardingBloc>(
          create: (_) => sl<OnboardingBloc>()..add(const OnboardingRequested()),
        ),
        BlocProvider<AuthBloc>(
          // Lu dès le lancement : où commencer, puis les écrans d'accès.
          lazy: false,
          create: (_) => sl<AuthBloc>()..add(const AuthStartRequested()),
        ),
        BlocProvider<EstablishmentBloc>(
          create: (_) =>
              sl<EstablishmentBloc>()..add(const EstablishmentRequested()),
        ),
        BlocProvider<HomeBloc>(
          create: (_) => sl<HomeBloc>()..add(const HomeRequested()),
        ),
        BlocProvider<WardBloc>(
          create: (_) => sl<WardBloc>()..add(const WardRequested()),
        ),
        BlocProvider<PatientsBloc>(
          create: (_) => sl<PatientsBloc>()..add(const PatientsRequested()),
        ),
        BlocProvider<VitalsBloc>(
          create: (_) => sl<VitalsBloc>()..add(const VitalsRequested()),
        ),
        BlocProvider<HandoverBloc>(
          create: (_) => sl<HandoverBloc>()..add(const HandoverRequested()),
        ),
        BlocProvider<LabBloc>(
          create: (_) => sl<LabBloc>()..add(const LabRequested()),
        ),
        BlocProvider<AlertsBloc>(
          create: (_) => sl<AlertsBloc>()..add(const AlertsRequested()),
        ),
        BlocProvider<UsersBloc>(
          create: (_) => sl<UsersBloc>()..add(const UsersRequested()),
        ),
        BlocProvider<AuditBloc>(
          create: (_) => sl<AuditBloc>()..add(const AuditRequested()),
        ),
        BlocProvider<SyncBloc>(
          lazy: false,
          create: (_) => sl<SyncBloc>()..add(const SyncRequested()),
        ),
        BlocProvider<SettingsBloc>(
          create: (_) => sl<SettingsBloc>()..add(const SettingsRequested()),
        ),
      ],
      child: ApplicationRefreshBoundary(child: child),
    );
  }
}

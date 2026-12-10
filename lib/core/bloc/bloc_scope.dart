import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/di/service_locator.dart';
import 'package:lopitalo/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:lopitalo/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
import 'package:lopitalo/features/users/presentation/bloc/users_bloc.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:lopitalo/features/handover/presentation/bloc/handover_bloc.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';

/// Fournit les blocs de toutes les features à toute l'application.
///
/// Les blocs sont créés à la première utilisation (`lazy` par défaut),
/// donc une feature jamais ouverte ne coûte rien au démarrage.
/// Une nouvelle feature ajoute ici son `BlocProvider`.
class BlocScope extends StatelessWidget {
  final Widget child;

  const BlocScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SyncBloc>(create: (_) => sl<SyncBloc>()),
        BlocProvider<AuthBloc>(create: (_) => sl<AuthBloc>()),
        BlocProvider<HomeBloc>(create: (_) => sl<HomeBloc>()),
        BlocProvider<UsersBloc>(create: (_) => sl<UsersBloc>()),
        BlocProvider<WardBloc>(create: (_) => sl<WardBloc>()),
        BlocProvider<PatientsBloc>(create: (_) => sl<PatientsBloc>()),
        BlocProvider<VitalsBloc>(create: (_) => sl<VitalsBloc>()),
        BlocProvider<HandoverBloc>(create: (_) => sl<HandoverBloc>()),
        BlocProvider<LabBloc>(create: (_) => sl<LabBloc>()),
        BlocProvider<AlertsBloc>(create: (_) => sl<AlertsBloc>()),
        BlocProvider<AuditBloc>(create: (_) => sl<AuditBloc>()),
      ],
      child: child,
    );
  }
}

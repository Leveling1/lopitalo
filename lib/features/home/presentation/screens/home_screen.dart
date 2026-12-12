import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/session/session.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/presentation/widgets/care_home_panes.dart';
import 'package:lopitalo/features/home/presentation/widgets/care_home_view.dart';
import 'package:lopitalo/features/home/presentation/widgets/direction_home_view.dart';
import 'package:lopitalo/features/home/presentation/widgets/home_builder.dart';
import 'package:lopitalo/features/home/presentation/widgets/lab_home_view.dart';
import 'package:lopitalo/features/home/presentation/widgets/overview_desktop.dart';

/// Accueil : s'adapte au rôle (soignant, laborantin, direction) et à la
/// taille d'écran.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.select<SessionCubit, Session?>((c) => c.state);
    final workspace = session?.workspace ?? WorkspaceKind.care;
    final layout = AppLayout.of(context);
    final MainTopBar bar = switch (workspace) {
      WorkspaceKind.direction => MainTopBar(
        title: session?.establishmentName ?? '',
        subtitle: 'Vue de la direction',
        desktopTitle: "Vue d'ensemble",
        search: layout.isDesktop,
        serviceSelector: false,
      ),
      _ => MainTopBar(
        title: session?.serviceName ?? '',
        desktopTitle: 'Accueil',
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar,
        Expanded(
          child: HomeBuilder(
            builder: (context, data) =>
                _HomeBody(workspace: workspace, layout: layout, data: data),
          ),
        ),
      ],
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.workspace,
    required this.layout,
    required this.data,
  });

  final WorkspaceKind workspace;
  final AppLayout layout;
  final HomeOverview data;

  @override
  Widget build(BuildContext context) {
    if (layout.isDesktop && workspace == WorkspaceKind.direction) {
      return OverviewDesktop(data: data);
    }
    return switch (workspace) {
      WorkspaceKind.lab => LabHomeView(data: data),
      WorkspaceKind.direction => DirectionHomeView(data: data),
      WorkspaceKind.care =>
        layout.isPhone ? CareHomeView(data: data) : CareHomePanes(data: data),
    };
  }
}

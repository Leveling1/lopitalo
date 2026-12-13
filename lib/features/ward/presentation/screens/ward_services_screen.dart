import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:flutter/material.dart';
import 'ward_service_search_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/navigation/main_top_bar.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:lopitalo/features/ward/presentation/widgets/ward_builder.dart';
import 'package:lopitalo/core/routes/page_location.dart';

/// Services accessibles : ouvrir leur plan pour agir sur les lits.
class WardServicesScreen extends StatelessWidget {
  const WardServicesScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocListener<WardBloc, WardState>(
    listenWhen: (a, b) => a.serviceStatus != b.serviceStatus,
    listener: (context, state) {
      if (ModalRoute.of(context)?.isCurrent != true) return;
      if (state.serviceStatus == LoadStatus.success) {
        context.read<SessionCubit>().reflectService(state.data!.service);
        context.push(AppRoutes.ward);
      } else if (state.serviceStatus == LoadStatus.failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.failure?.message ?? 'Impossible d’ouvrir ce service.',
            ),
          ),
        );
      }
    },
    child: WardBuilder(
      builder: (context, data) => AppPage(
        navigation: true,
        topBar: MainTopBar(
          title: context.pageUri.queryParameters['filter'] == 'free'
              ? 'Services avec lits libres'
              : 'Services',
          serviceSelector: false,
          searchHint: 'Rechercher un service',
          onSearch: () => WardServiceSearchScreen.open(context),
        ),
        body: BlocSelector<WardBloc, WardState, List<WardService>>(
          selector: (state) => state.visibleServices,
          builder: (context, services) => services.isEmpty
              ? const Center(
                  child: EmptyState(
                    icon: AppIcons.hospital,
                    title: 'Aucun service accessible',
                  ),
                )
              : CenteredContent(
                  child: ListView.builder(
                    itemCount: services.length,
                    itemBuilder: (context, i) {
                      final service = services[i];
                      return ListRow(
                        leading: const AppIcon(AppIcons.hospital),
                        title: service.name,
                        subtitle: service.availability,
                        chevron: true,
                        onTap: () => context.read<WardBloc>().add(
                          WardServiceSelected(service.id),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ),
    ),
  );
}

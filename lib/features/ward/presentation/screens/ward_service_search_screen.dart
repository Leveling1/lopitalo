import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/session/session_cubit.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/layout/search_results_page.dart';
import '../bloc/ward_bloc.dart';

class WardServiceSearchScreen extends StatelessWidget {
  const WardServiceSearchScreen({super.key});

  static Future<void> open(BuildContext context) async {
    final bloc = context.read<WardBloc>();
    bloc.add(const WardServicesSearchChanged(''));
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: const WardServiceSearchScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<WardBloc, WardState>(
    listenWhen: (a, b) => a.serviceStatus != b.serviceStatus,
    listener: (context, state) {
      if (state.serviceStatus == LoadStatus.success) {
        context.read<SessionCubit>().reflectService(state.data!.service);
        final router = GoRouter.of(context);
        Navigator.of(context).pop();
        router.push(AppRoutes.ward);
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
    builder: (context, state) => SearchResultsPage(
      placeholder: 'Rechercher un service',
      onChanged: (query) =>
          context.read<WardBloc>().add(WardServicesSearchChanged(query)),
      items: state.visibleServices,
      emptyMessage: 'Aucun service ne correspond à votre recherche.',
      itemBuilder: (context, service) => ListRow(
        title: service.name,
        subtitle: service.availability,
        chevron: true,
        onTap: () =>
            context.read<WardBloc>().add(WardServiceSelected(service.id)),
      ),
    ),
  );
}

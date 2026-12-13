import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/toggles.dart';
import 'package:lopitalo/core/widgets/layout/pane.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/presentation/widgets/care_home_view.dart';

/// Accueil soignant sur grand écran : ce qui presse, et l'état du service.
class CareHomePanes extends StatelessWidget {
  const CareHomePanes({super.key, required this.data});

  final HomeOverview data;

  @override
  Widget build(BuildContext context) {
    final canCheck = context.allows(AppAction.writeCare);
    return SplitPanes(
      children: [
        Pane(
          flex: 23,
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppDimens.space16),
            children: [UrgentColumn(data: data)],
          ),
        ),
        Pane(
          flex: 20,
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppDimens.space16),
            children: [
              const SectionHeader(title: 'Mon service', meta: "aujourd'hui"),
              ServiceFigures(figures: data.serviceFigures, columns: 2),
              SectionHeader(
                title: 'À faire avant ${data.tasksDeadline}',
                action: 'Tout voir',
                onAction: () => context.push(AppRoutes.handoverTodo),
              ),
              DividedColumn(
                children: [
                  for (final task in data.tasks)
                    ListRow(
                      leading: AppCheckbox(
                        value: false,
                        onChanged: canCheck
                            ? (_) => context.read<HomeBloc>().add(
                                HomeTaskCompleted(task.id),
                              )
                            : null,
                      ),
                      title: task.title,
                      subtitle: task.detail,
                      onTap: () => context.push(AppRoutes.handoverTodo),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

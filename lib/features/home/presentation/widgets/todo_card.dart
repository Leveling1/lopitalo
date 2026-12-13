import 'package:flutter/widgets.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Patient à voir : lit, nom, priorité en haut à droite, raison écrite.
class TodoCard extends StatelessWidget {
  const TodoCard({super.key, required this.todo});

  final HomeTodo todo;

  static AppIcons _icon(TodoReason reason) => switch (reason) {
    TodoReason.notSeen => AppIcons.clock,
    TodoReason.temperature => AppIcons.thermometer,
    TodoReason.result => AppIcons.lab,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final reasonStyle = todo.alert ? t.subtitleAlert : t.subtitle;
    return AppCard(
      style: AppCardStyle.outlined,
      padding: EdgeInsets.zero,
      onTap: () {
        final id = todo.patientId;
        if (id != null) {
          context.read<HomeBloc>().add(HomePatientOpened(id, todo.admissionId));
        }
        context.push(AppRoutes.patientFile);
      },
      semanticLabel:
          'Lit ${todo.bed}, ${todo.patient}, ${todo.priority}, ${todo.reason}',
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space16,
              vertical: AppDimens.space14,
            ),
            child: Row(
              children: [
                BedNumber(todo.bed, width: AppDimens.todoBedWidth),
                const SizedBox(width: AppDimens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          right: AppDimens.todoTitleReserve,
                        ),
                        child: Text(todo.patient, style: t.item),
                      ),
                      const SizedBox(height: AppDimens.space4),
                      Row(
                        children: [
                          AppIcon(
                            _icon(todo.reasonKind),
                            size: AppDimens.iconMd,
                            color: reasonStyle.color,
                          ),
                          const SizedBox(width: AppDimens.space6),
                          Expanded(
                            child: Text(todo.reason, style: reasonStyle),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: AppDimens.todoTagInset,
            right: AppDimens.todoTagInset,
            child: PriorityTag(
              label: todo.priority,
              tone: todo.tone,
              size: PriorityTagSize.compact,
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste des patients à voir, espacés de 12.
class TodoList extends StatelessWidget {
  const TodoList({super.key, required this.todos});

  final List<HomeTodo> todos;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < todos.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.listGap),
          TodoCard(todo: todos[i]),
        ],
      ],
    ),
  );
}

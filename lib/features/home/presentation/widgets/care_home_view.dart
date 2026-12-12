import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/data/stat_tiles.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/presentation/widgets/todo_card.dart';

/// Alarme en tête de l'accueil soignant.
class HomeAlarmBanner extends StatelessWidget {
  const HomeAlarmBanner({super.key, required this.alarm});

  final HomeAlarm alarm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space16,
      AppDimens.space0,
    ),
    child: AlarmBanner(
      tone: AlarmTone.strong,
      icon: AppIcons.bell,
      title: alarm.title,
      subtitle: alarm.subtitle,
      trailing: const AppIcon(AppIcons.chevronRight),
      onTap: () => context.push(AppRoutes.alertReminder),
    ),
  );
}

/// Ce qui presse : alarme et patients à voir.
class UrgentColumn extends StatelessWidget {
  const UrgentColumn({super.key, required this.data});

  final HomeOverview data;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HomeAlarmBanner(alarm: data.alarm),
      SectionHeader(
        title: 'À voir maintenant',
        meta: '${data.todos.length} patients',
      ),
      TodoList(todos: data.todos),
    ],
  );
}

/// Chiffres simples du service.
class ServiceFigures extends StatelessWidget {
  const ServiceFigures({super.key, required this.figures, this.columns = 3});

  final List<HomeFigure> figures;
  final int columns;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
    child: StatTiles(
      columns: columns,
      items: [
        for (final f in figures) StatItem(f.value, f.label, alert: f.alert),
      ],
    ),
  );
}

/// Accueil soignant sur téléphone.
class CareHomeView extends StatelessWidget {
  const CareHomeView({super.key, required this.data});

  final HomeOverview data;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: AppDimens.space16),
    children: [
      UrgentColumn(data: data),
      const SectionHeader(title: 'Mon service', meta: "aujourd'hui"),
      ServiceFigures(figures: data.serviceFigures.take(3).toList()),
    ],
  );
}

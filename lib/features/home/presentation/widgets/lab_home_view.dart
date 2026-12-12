import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/queue_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';

/// Accueil laborantin : demandes triées par urgence puis par attente.
class LabHomeView extends StatelessWidget {
  const LabHomeView({super.key, required this.data});

  final HomeOverview data;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: AppDimens.space16),
    children: [
      SectionHeader(
        title: 'Urgent',
        meta: data.labReminder,
        titleColor: context.palette.urgent,
      ),
      _Queue(entries: data.urgentQueue),
      SectionHeader(title: 'À recevoir', meta: '5'),
      _Queue(entries: data.pendingQueue),
      SectionHeader(title: 'En cours', meta: '${data.inProgressCount}'),
    ],
  );
}

class _Queue extends StatelessWidget {
  const _Queue({required this.entries});

  final List<QueueEntry> entries;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
    child: Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.listGap),
          QueueRow(
            exam: entries[i].exam,
            where: entries[i].where,
            wait: entries[i].wait,
            step: entries[i].step,
            urgent: entries[i].urgent,
            onTap: () => context.push(AppRoutes.labEntry),
          ),
        ],
      ],
    ),
  );
}

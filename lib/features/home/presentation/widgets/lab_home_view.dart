import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';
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
  Widget build(BuildContext context) => BlocListener<HomeBloc, HomeState>(
    listenWhen: (a, b) => a.examStatus != b.examStatus,
    listener: (context, state) {
      if (state.examStatus == LoadStatus.success) {
        context.push(AppRoutes.labEntry);
      } else if (state.examStatus == LoadStatus.failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.failure?.message ?? 'Impossible d’ouvrir cet examen.',
            ),
          ),
        );
      }
    },
    child: ListView(
      padding: const EdgeInsets.only(bottom: AppDimens.space16),
      children: [
        SectionHeader(
          title: 'Urgent',
          meta: data.labReminder,
          titleColor: context.palette.urgent,
        ),
        _Queue(entries: data.urgentQueue),
        SectionHeader(title: 'À recevoir', meta: '${data.pendingQueue.length}'),
        _Queue(entries: data.pendingQueue),
        SectionHeader(title: 'En cours', meta: '${data.inProgressCount}'),
      ],
    ),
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
            onTap: () => context.read<HomeBloc>().add(
              HomeExamOpened(entries[i].requestId),
            ),
          ),
        ],
      ],
    ),
  );
}

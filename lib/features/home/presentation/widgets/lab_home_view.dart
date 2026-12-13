import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/queue_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/features/home/domain/entities/home_overview.dart';
import 'package:lopitalo/features/home/presentation/bloc/home_bloc.dart';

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
    child: CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'Urgent',
            meta: data.labReminder,
            titleColor: context.palette.urgent,
          ),
        ),
        _Queue(entries: data.urgentQueue),
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'À recevoir',
            meta: '${data.pendingQueue.length}',
          ),
        ),
        _Queue(entries: data.pendingQueue),
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'En cours',
            meta: '${data.inProgressCount}',
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppDimens.space16)),
      ],
    ),
  );
}

class _Queue extends StatelessWidget {
  const _Queue({required this.entries});

  final List<QueueEntry> entries;

  @override
  Widget build(BuildContext context) {
    // Sans le droit de saisir un résultat, la file se consulte seulement.
    final canEnter = context.allows(AppAction.enterLabResult);
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
      sliver: SliverList.separated(
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppDimens.listGap),
        itemBuilder: (context, i) => QueueRow(
          exam: entries[i].exam,
          where: entries[i].where,
          wait: entries[i].wait,
          step: entries[i].step,
          urgent: entries[i].urgent,
          onTap: canEnter
              ? () => context.read<HomeBloc>().add(
                  HomeExamOpened(entries[i].requestId),
                )
              : null,
        ),
      ),
    );
  }
}

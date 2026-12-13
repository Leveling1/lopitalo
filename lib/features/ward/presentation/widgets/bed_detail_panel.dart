import 'package:flutter/widgets.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/key_value_list.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';

/// Panneau du lit sélectionné (tablette, ordinateur) : on agit sans quitter
/// le plan.
class BedDetailPanel extends StatelessWidget {
  const BedDetailPanel({super.key, required this.detail});

  final BedDetail detail;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final p = context.palette;
    final children = <Widget>[
      Row(
        children: [
          BedNumber(detail.bed, fontSize: AppDimens.bedDetailNumber),
          const SizedBox(width: AppDimens.space12),
          PriorityTag(label: detail.priority, tone: detail.tone),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(detail.patient, style: t.headlineSmall),
          Text(detail.identity, style: t.subtitle),
        ],
      ),
      AlarmBanner(
        tone: AlarmTone.soft,
        icon: AppIcons.clock,
        title: detail.alarm,
        subtitle: detail.alarmDetailShort,
      ),
      KeyValueList(
        items: [
          for (final (label, value, mono) in detail.facts)
            KeyValue(label, value, mono: mono),
          KeyValue(
            'Dernier relevé',
            '',
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: detail.lastReading,
                    style: t.monoSmall
                        .withWeight(t.monoStrong.fontWeight!)
                        .copyWith(color: p.urgent),
                  ),
                  TextSpan(text: ' ${detail.lastReadingTime}'),
                ],
              ),
              style: t.tableCell,
            ),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            label: 'Marquer « vu »',
            icon: AppIcons.checkCircle,
            style: AppButtonStyle.secondary,
            onPressed: () =>
                context.read<WardBloc>().add(WardSeen(detail.admissionId)),
          ),
          const SizedBox(height: AppDimens.space10),
          AppButton(
            label: 'Ouvrir la fiche',
            style: AppButtonStyle.secondary,
            onPressed: () => context.push(AppRoutes.patientFile),
          ),
        ],
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppDimens.space24),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDimens.space16),
          children[i],
        ],
      ],
    );
  }
}

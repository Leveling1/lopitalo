import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_data.dart';
import 'package:lopitalo/features/audit/domain/entities/audit_filter.dart';
import 'package:lopitalo/features/audit/presentation/bloc/audit_bloc.dart';

/// Les choix sont des événements du bloc, sans filtrage dans le widget.
class AuditFilterSheet extends StatelessWidget {
  const AuditFilterSheet({super.key, required this.data});
  final AuditData data;

  static Future<void> show(BuildContext context, AuditData data) {
    final bloc = context.read<AuditBloc>();
    return showAppSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: AuditFilterSheet(data: data),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuditBloc, AuditState>(
    builder: (context, state) => AppSheet(
      children: [
        Text('Filtrer', style: context.text.titleLarge),
        AppField(
          label: 'Journal',
          child: ChipWrap(
            children: [
              AppChip(
                label: 'Modifications',
                selected: !state.accesses,
                onTap: () => context.read<AuditBloc>().add(
                  AuditFilterChanged(state.filter),
                ),
              ),
              if (data.canReadAccesses)
                AppChip(
                  label: 'Consultations du dossier',
                  selected: state.accesses,
                  onTap: () => context.read<AuditBloc>().add(
                    AuditFilterChanged(state.filter, accesses: true),
                  ),
                ),
            ],
          ),
        ),
        AppField(
          label: 'Période',
          child: ChipWrap(
            children: [
              for (final (period, label) in const [
                (AuditPeriod.all, 'Tout'),
                (AuditPeriod.today, 'Aujourd’hui'),
                (AuditPeriod.week, '7 jours'),
              ])
                AppChip(
                  label: label,
                  selected: state.filter.period == period,
                  onTap: () => context.read<AuditBloc>().add(
                    AuditFilterChanged(
                      state.filter.copyWith(period: period),
                      accesses: state.accesses,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!state.accesses)
          AppField(
            label: 'Type',
            child: ChipWrap(
              children: [
                for (final type in data.types)
                  AppChip(
                    label: type,
                    selected: state.filter.type == type,
                    onTap: () => context.read<AuditBloc>().add(
                      AuditFilterChanged(state.filter.copyWith(type: type)),
                    ),
                  ),
              ],
            ),
          ),
        AppField(
          label: 'Personne',
          child: ChipWrap(
            children: [
              AppChip(
                label: 'Toutes',
                selected: state.filter.accountId == null,
                onTap: () => context.read<AuditBloc>().add(
                  AuditFilterChanged(
                    state.filter.copyWith(clearAccount: true),
                    accesses: state.accesses,
                  ),
                ),
              ),
              for (final (id, name) in (state.data ?? data).accounts)
                AppChip(
                  label: name,
                  selected: state.filter.accountId == id,
                  onTap: () => context.read<AuditBloc>().add(
                    AuditFilterChanged(
                      state.filter.copyWith(accountId: id),
                      accesses: state.accesses,
                    ),
                  ),
                ),
            ],
          ),
        ),
        AppButton(label: 'Fermer', onPressed: Navigator.of(context).pop),
      ],
    ),
  );
}

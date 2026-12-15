import 'package:lopitalo/core/enums/enums.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/features/lab/domain/entities/lab_data.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_queue_parts.dart';

/// Saisie de l'examen choisi, à droite de la file.
class LabEntryPane extends StatelessWidget {
  const LabEntryPane({super.key, required this.entry, this.desktop = false});

  final LabEntry? entry;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    if (e == null) {
      return const Center(
        child: EmptyState(
          icon: AppIcons.checkCircle,
          title: 'Aucune demande en attente',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              SectionHeader(
                title: '${e.exam} · ${e.patient}',
                meta: desktop ? null : e.place,
                padding: EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  desktop ? AppDimens.space20 : AppDimens.space18,
                  AppDimens.space16,
                  AppDimens.space10,
                ),
              ),
              ResultFields(
                entry: e,
                gap: desktop ? AppDimens.space12 : AppDimens.space14,
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space0,
                  AppDimens.space16,
                  AppDimens.space16,
                ),
              ),
            ],
          ),
        ),
        LabEntryFooter(entry: e),
      ],
    );
  }
}

/// « Marquer reçu » tant que l'échantillon n'est pas arrivé, puis
/// « Valider le résultat ».
class LabEntryFooter extends StatelessWidget {
  const LabEntryFooter({super.key, required this.entry});

  final LabEntry entry;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LabBloc>();
    return BlocBuilder<LabBloc, LabState>(
      buildWhen: (a, b) =>
          a.actionStatus != b.actionStatus || a.action != b.action,
      builder: (context, state) {
        final busy = state.actionStatus == LoadStatus.loading;
        return FormFooter(
          children: [
            if (!entry.received)
              AppButton(
                label: 'Marquer reçu',
                isLoading: busy && state.action == LabAction.receive,
                style: AppButtonStyle.secondary,
                onPressed: busy
                    ? null
                    : () => bloc.add(const LabSampleReceived()),
              ),
            AppButton(
              label: 'Valider le résultat',
              isLoading: busy && state.action == LabAction.result,
              onPressed: busy
                  ? null
                  : () => bloc.add(const LabResultSubmitted()),
            ),
          ],
        );
      },
    );
  }
}

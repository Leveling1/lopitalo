import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/overlays/sheet_actions.dart';
import '../../domain/entities/vitals_data.dart';
import '../bloc/vitals_bloc.dart';
import 'vital_entry.dart';

/// Corrige les mesures du relevé choisi, avec validation explicite.
class ReadingEditSheet extends StatelessWidget {
  const ReadingEditSheet({super.key});

  static Future<void> show(BuildContext context, ReadingEntry entry) async {
    final bloc = context.read<VitalsBloc>();
    bloc.add(VitalsEditStarted(entry));
    await showAppSheet<void>(
      context: context,
      builder: (_) =>
          BlocProvider.value(value: bloc, child: const ReadingEditSheet()),
    );
    if (!bloc.isClosed) bloc.add(const VitalsEditStarted(null));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<VitalsBloc, VitalsState>(
    listenWhen: (a, b) =>
        a.submitStatus == LoadStatus.loading &&
        b.submitStatus == LoadStatus.success,
    listener: (context, _) => Navigator.of(context).pop(),
    builder: (context, state) {
      final bloc = context.read<VitalsBloc>();
      final saving = state.submitStatus == LoadStatus.loading;
      return PopScope(
        canPop: !saving,
        child: AppSheet(
          children: [
            Text('Modifier le relevé', style: context.text.titleLarge),
            if (state.editing != null)
              Text(
                '${state.editing!.time} · ${state.editing!.author}',
                style: context.text.subtitle,
              ),
            Text(
              'La correction conserve le relevé initial et sa date.',
              style: context.text.subtitle,
            ),
            for (final field in state.editInputs)
              field.pair
                  ? VitalPressureFields(
                      field: field,
                      onSystolicChanged: (v) => bloc.add(
                        VitalPressureChanged(field.code, v, systolic: true),
                      ),
                      onDiastolicChanged: (v) => bloc.add(
                        VitalPressureChanged(field.code, v, systolic: false),
                      ),
                    )
                  : VitalEntryField(
                      field: field,
                      onChanged: (v) =>
                          bloc.add(VitalInputChanged(field.code, v)),
                    ),
            if (state.editing?.pain != null)
              PainScale(
                selected: state.pain ?? state.editing!.pain!,
                onChanged: (v) => bloc.add(VitalPainChanged(v)),
              ),
            if (state.submitStatus == LoadStatus.failure)
              Text(
                state.submitFailure?.message ?? 'Modification impossible.',
                style: context.text.bodyInk.copyWith(
                  color: context.palette.urgent,
                ),
              ),
            SheetActions(
              children: [
                AppButton(
                  label: 'Annuler',
                  style: AppButtonStyle.secondary,
                  onPressed: saving ? null : () => Navigator.of(context).pop(),
                ),
                AppButton(
                  label: 'Valider la modification',
                  isLoading: saving,
                  onPressed: saving
                      ? null
                      : () => bloc.add(const VitalsSubmitted()),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

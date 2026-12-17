import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';
import 'package:lopitalo/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/vital_entry.dart';
import 'package:lopitalo/features/vitals/presentation/widgets/vitals_builder.dart';

/// Nouveau relevé : une valeur hors norme passe tout de suite en rouge, avec
/// le mot et la plage normale.
class VitalsNewScreen extends StatefulWidget {
  const VitalsNewScreen({super.key});

  @override
  State<VitalsNewScreen> createState() => _VitalsNewScreenState();
}

class _VitalsNewScreenState extends State<VitalsNewScreen> {
  late final VitalsBloc bloc = context.read<VitalsBloc>();

  @override
  void initState() {
    super.initState();
    bloc;
  }

  @override
  void dispose() {
    if (!bloc.isClosed) bloc.add(const VitalsEntryDiscarded());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VitalsBloc, VitalsState>(
      listenWhen: (a, b) => a.submitStatus != b.submitStatus,
      listener: (context, state) {
        if (state.submitStatus == LoadStatus.success) {
          context.pop();
        } else if (state.submitStatus == LoadStatus.failure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(state.submitFailure?.message ?? '')),
            );
        }
      },
      child: VitalsBuilder(
        builder: (context, data) => AppPage(
          topBar: AppTopBar(
            title: 'Nouveau relevé',
            subtitle: '${data.patient} · ${data.readingTime}',
            leading: TopBarLeading.close,
          ),
          footer: !data.canRecord
              ? null
              : FormFooter(
                  children: [
                    BlocSelector<VitalsBloc, VitalsState, bool>(
                      selector: (s) => s.submitStatus == LoadStatus.loading,
                      builder: (context, busy) => AppButton(
                        isLoading: busy,
                        label: 'Enregistrer',
                        onPressed: () => bloc.add(const VitalsSubmitted()),
                      ),
                    ),
                  ],
                ),
          body: CenteredContent(
            child: ListView(
              children: [
                if (!data.canRecord)
                  const EmptyState(
                    icon: AppIcons.pulse,
                    title: 'Aucune constante configurée pour ce service.',
                  ),
                if (data.canRecord)
                  FormStack(
                    gap: AppDimens.space14,
                    children: [
                      for (final row in _rows(data.inputs))
                        row.length == 1
                            ? _Entry(
                                key: ValueKey(row.first.code),
                                field: row.first,
                              )
                            : TwoColumns(
                                left: _Entry(
                                  key: ValueKey(row.first.code),
                                  field: row.first,
                                ),
                                right: _Entry(
                                  key: ValueKey(row.last.code),
                                  field: row.last,
                                ),
                              ),
                      if (data.painEnabled)
                        BlocSelector<VitalsBloc, VitalsState, int?>(
                          selector: (s) => s.pain,
                          builder: (context, pain) => PainScale(
                            label: data.painLabel,
                            selected: pain ?? data.pain,
                            onChanged: (k) => bloc.add(VitalPainChanged(k)),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Deux champs par ligne ; la tension (deux valeurs) prend toute la ligne.
  static List<List<VitalInputField>> _rows(List<VitalInputField> inputs) {
    final rows = <List<VitalInputField>>[];
    for (final f in inputs) {
      final last = rows.isEmpty ? null : rows.last;
      if (!f.pair && last != null && last.length == 1 && !last.first.pair) {
        last.add(f);
      } else {
        rows.add([f]);
      }
    }
    return rows;
  }
}

class _Entry extends StatelessWidget {
  const _Entry({super.key, required this.field});

  final VitalInputField field;

  @override
  Widget build(BuildContext context) => field.pair
      ? VitalPressureFields(
          field: field,
          onSystolicChanged: (text) => context.read<VitalsBloc>().add(
            VitalPressureChanged(field.code, text, systolic: true),
          ),
          onDiastolicChanged: (text) => context.read<VitalsBloc>().add(
            VitalPressureChanged(field.code, text, systolic: false),
          ),
        )
      : VitalEntryField(
          field: field,
          onChanged: (text) => context.read<VitalsBloc>().add(
            VitalInputChanged(field.code, text),
          ),
        );
}

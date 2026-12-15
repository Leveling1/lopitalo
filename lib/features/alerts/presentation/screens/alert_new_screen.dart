import 'package:flutter/material.dart';
import 'package:lopitalo/features/alerts/presentation/bloc/alerts_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/reminder_patient_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/alerts/presentation/widgets/alerts_builder.dart';

/// Créer un rappel : quoi, pour qui, quand, combien de fois.
class AlertNewScreen extends StatefulWidget {
  const AlertNewScreen({super.key});

  @override
  State<AlertNewScreen> createState() => _AlertNewScreenState();
}

class _AlertNewScreenState extends State<AlertNewScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AlertsBloc>().add(const AlertReminderStarted());
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AlertsBloc>();
    final draft = context.watch<AlertsBloc>().state.draft;
    return BlocListener<AlertsBloc, AlertsState>(
      listenWhen: (a, b) => a.actionStatus != b.actionStatus,
      listener: (context, state) {
        if (state.actionStatus == LoadStatus.success) {
          context.pop();
        } else if (state.actionStatus == LoadStatus.failure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(state.actionFailure?.message ?? '')),
            );
        }
      },
      child: AlertsBuilder(
        builder: (context, data) => AppPage(
          topBar: const AppTopBar(
            title: 'Nouveau rappel',
            leading: TopBarLeading.close,
          ),
          footer: FormFooter(
            children: [
              BlocSelector<AlertsBloc, AlertsState, bool>(
                selector: (s) => s.actionStatus == LoadStatus.loading,
                builder: (context, busy) => AppButton(
                  isLoading: busy,
                  label: 'Créer le rappel',
                  onPressed: () => bloc.add(const AlertReminderSubmitted()),
                ),
              ),
            ],
          ),
          body: CenteredContent(
            child: ListView(
              children: [
                FormStack(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space16,
                    AppDimens.space20,
                    AppDimens.space16,
                    AppDimens.space16,
                  ),
                  children: [
                    AppField(
                      label: 'Rappel',
                      child: AppInput(
                        placeholder: 'Par ex. : contrôler la température',
                        onChanged: (v) =>
                            bloc.add(AlertReminderDraftChanged(text: v)),
                      ),
                    ),
                    AppField(
                      label: 'Patient',
                      child: ReminderPatientPicker(data: data, draft: draft),
                    ),
                    AppField(
                      label: 'Quand',
                      child: _Choices(
                        labels: data.newWhen,
                        selected: draft.customTime == null ? draft.when : -1,
                        onTap: (i) =>
                            bloc.add(AlertReminderDraftChanged(when: i)),
                        extra: AppChip(
                          label: draft.customTime == null
                              ? 'Heure'
                              : TimeOfDay.fromDateTime(
                                  draft.customTime!,
                                ).format(context),
                          selected: draft.customTime != null,
                          onTap: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: draft.customTime == null
                                  ? TimeOfDay.now()
                                  : TimeOfDay.fromDateTime(draft.customTime!),
                              helpText: 'Heure du rappel',
                              cancelText: 'Annuler',
                              confirmText: 'Choisir',
                            );
                            if (time != null && context.mounted) {
                              bloc.add(
                                AlertReminderTimeChosen(time.hour, time.minute),
                              );
                            }
                          },
                          icon: AppIcons.clock,
                        ),
                      ),
                    ),
                    AppField(
                      label: 'Répéter',
                      child: _Choices(
                        labels: data.newRepeat,
                        selected: draft.repeat,
                        onTap: (i) =>
                            bloc.add(AlertReminderDraftChanged(repeat: i)),
                      ),
                    ),
                    AppField(
                      label: 'Pour',
                      child: _Choices(
                        labels: data.newFor,
                        selected: draft.recipient,
                        onTap: (i) =>
                            bloc.add(AlertReminderDraftChanged(recipient: i)),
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
}

class _Choices extends StatelessWidget {
  const _Choices({
    required this.labels,
    required this.selected,
    required this.onTap,
    this.extra,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onTap;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => ChipWrap(
    children: [
      for (final (i, l) in labels.indexed)
        AppChip(label: l, selected: i == selected, onTap: () => onTap(i)),
      ?extra,
    ],
  );
}

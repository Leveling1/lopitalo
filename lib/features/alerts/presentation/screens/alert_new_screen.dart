import 'package:flutter/material.dart';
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
  int _when = 1;
  int _repeat = 0;
  int _for = 0;

  @override
  Widget build(BuildContext context) {
    return AlertsBuilder(
      builder: (context, data) => AppPage(
        topBar: const AppTopBar(
          title: 'Nouveau rappel',
          leading: TopBarLeading.close,
        ),
        footer: FormFooter(
          children: [
            AppButton(label: 'Créer le rappel', onPressed: () => context.pop()),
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
                    child: AppInput(initialValue: data.newText),
                  ),
                  AppField(
                    label: 'Patient',
                    hint: 'Facultatif',
                    child: AppInput(
                      initialValue: data.newPatient,
                      leadingIcon: AppIcons.user,
                      trailingIcon: AppIcons.chevronDown,
                      onTap: () {},
                    ),
                  ),
                  AppField(
                    label: 'Quand',
                    child: _Choices(
                      labels: data.newWhen,
                      selected: _when,
                      onTap: (i) => setState(() => _when = i),
                      extra: const AppChip(
                        label: 'Heure',
                        icon: AppIcons.clock,
                      ),
                    ),
                  ),
                  AppField(
                    label: 'Répéter',
                    child: _Choices(
                      labels: data.newRepeat,
                      selected: _repeat,
                      onTap: (i) => setState(() => _repeat = i),
                    ),
                  ),
                  AppField(
                    label: 'Pour',
                    child: _Choices(
                      labels: data.newFor,
                      selected: _for,
                      onTap: (i) => setState(() => _for = i),
                    ),
                  ),
                ],
              ),
            ],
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

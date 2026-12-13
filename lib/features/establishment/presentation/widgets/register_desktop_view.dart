import 'package:flutter/material.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/brand/app_wordmark.dart';
import 'package:lopitalo/features/establishment/domain/entities/registration_draft.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/vertical_steps.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/registration_footer.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/wizard_steps.dart';

/// Inscription sur ordinateur : les étapes restent visibles à gauche.
class RegisterDesktopView extends StatelessWidget {
  const RegisterDesktopView({
    super.key,
    required this.data,
    required this.step,
    required this.nextLabel,
    required this.onNext,
    required this.onStep,
    this.onBack,
  });

  final RegistrationDraft data;
  final int step;
  final String nextLabel;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    final wide = step == 2 || step == 3;
    return AppPage(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: AppDimens.wizardStepsWidth,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimens.space20,
              vertical: AppDimens.space32,
            ),
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: p.line, width: AppDimens.borderThin),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: AppWordmark(size: AppDimens.wordmarkSideNav),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimens.space12,
                    AppDimens.space28,
                    AppDimens.space12,
                    AppDimens.space12,
                  ),
                  child: Text("Inscrire l'établissement", style: t.titleLarge),
                ),
                VerticalSteps(
                  labels: WizardCopy.labels,
                  current: step,
                  onSelected: onStep,
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.space48,
                      AppDimens.space40,
                      AppDimens.space48,
                      AppDimens.space0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(WizardCopy.titles[step], style: t.headlineMedium),
                        const SizedBox(height: AppDimens.space8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AppDimens.formMaxWidth,
                            ),
                            child: Text(
                              WizardCopy.desktopIntros[step],
                              style: t.bodyLarge,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppDimens.space24),
                        Expanded(
                          child: step == 2
                              ? StepBody(step: step, data: data, wide: true)
                              : SingleChildScrollView(
                                  key: ValueKey(step),
                                  child: Align(
                                    alignment: Alignment.topLeft,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: wide
                                            ? double.infinity
                                            : AppDimens.formMaxWidth,
                                      ),
                                      child: StepBody(
                                        step: step,
                                        data: data,
                                        wide: wide,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                RegistrationFooter(
                  label: nextLabel,
                  onNext: onNext,
                  onBack: onBack,
                  wide: true,
                  horizontalPadding: AppDimens.space48,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

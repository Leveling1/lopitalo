import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/establishment_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/layout/wizard_footer.dart';

/// Garde le pied de l'inscription à la hauteur de ses actions.
///
/// Sans cette contrainte, le lien « Retour » peut occuper toute la hauteur
/// proposée par le Scaffold et masquer les étapes du formulaire.
class RegistrationFooter extends StatelessWidget {
  const RegistrationFooter({
    super.key,
    required this.label,
    required this.onNext,
    this.onBack,
    this.wide = false,
    this.horizontalPadding = AppDimens.space24,
  });

  final String label;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final bool wide;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<EstablishmentBloc, EstablishmentState, bool>(
        selector: (state) => state.busy,
        builder: (context, busy) => AbsorbPointer(
          absorbing: busy,
          child: IntrinsicHeight(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BlocBuilder<EstablishmentBloc, EstablishmentState>(
                  buildWhen: (a, b) =>
                      a.message != b.message || a.fieldErrors != b.fieldErrors,
                  builder: (context, state) =>
                      state.message.isNotEmpty &&
                          (state.fieldErrors.isEmpty ||
                              state.fieldErrors.containsKey('rooms'))
                      ? Padding(
                          padding: const EdgeInsets.all(AppDimens.space16),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              state.message,
                              style: context.text.hintError,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                WizardFooter(
                  label: label,
                  isLoading: busy,
                  onNext: onNext,
                  onBack: onBack,
                  wide: wide,
                  horizontalPadding: horizontalPadding,
                ),
              ],
            ),
          ),
        ),
      );
}

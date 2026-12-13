import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/steps_bar.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/register_desktop_view.dart';
import 'package:lopitalo/features/establishment/presentation/bloc/establishment_bloc.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/registration_builder.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/registration_listener.dart';
import 'package:lopitalo/core/widgets/layout/wizard_footer.dart';
import 'package:lopitalo/features/establishment/presentation/widgets/wizard_steps.dart';

/// Inscrire un établissement, en six étapes.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  /// Étape affichée (navigation visuelle dans l'assistant).
  int _step = 0;

  bool get _last => _step == WizardCopy.count - 1;

  void _next() {
    if (_last) {
      context.read<EstablishmentBloc>().add(const EstablishmentSubmitted());
    } else {
      setState(() => _step++);
    }
  }

  void _back() {
    if (_step == 0) {
      context.canPop() ? context.pop() : context.go(AppRoutes.access);
    } else {
      setState(() => _step--);
    }
  }

  String get _nextLabel => _last ? "Créer l'établissement" : 'Suivant';

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    if (layout.isDesktop) {
      return RegistrationListener(
        child: RegistrationBuilder(
          builder: (context, data) => RegisterDesktopView(
            data: data,
            step: _step,
            nextLabel: _nextLabel,
            onNext: _next,
            onBack: _step > 0 ? _back : null,
            onStep: (i) => setState(() => _step = i),
          ),
        ),
      );
    }
    final tablet = layout.isTablet;
    return AppPage(
      topBar: AppTopBar(
        title: "Inscrire l'établissement",
        subtitle:
            'Étape ${_step + 1} sur ${WizardCopy.count} · '
            '${WizardCopy.labels[_step]}',
        leading: _step == 0 ? TopBarLeading.close : TopBarLeading.back,
        onLeading: _back,
      ),
      footer: WizardFooter(
        label: _nextLabel,
        onNext: _next,
        onBack: _step > 0 ? _back : null,
        wide: tablet,
      ),
      body: RegistrationListener(
        child: RegistrationBuilder(
          builder: (context, data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StepsBar(
                total: WizardCopy.count,
                done: _step + 1,
                padding: EdgeInsets.fromLTRB(
                  tablet ? AppDimens.space24 : AppDimens.space16,
                  AppDimens.space12,
                  tablet ? AppDimens.space24 : AppDimens.space16,
                  AppDimens.space0,
                ),
              ),
              Expanded(
                child: tablet && _step == 2
                    ? StepBody(step: _step, data: data, wide: true)
                    : ListView(
                        children: [
                          StepIntro(step: _step),
                          StepBody(step: _step, data: data),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

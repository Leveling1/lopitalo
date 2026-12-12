import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/data/steps_bar.dart';
import 'package:lopitalo/core/widgets/layout/app_layout.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/wizard_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/patients/presentation/widgets/admission_steps.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patients_builder.dart';

/// Admission en trois étapes : identité, motif, prise en charge.
class AdmissionScreen extends StatefulWidget {
  const AdmissionScreen({super.key});

  @override
  State<AdmissionScreen> createState() => _AdmissionScreenState();
}

class _AdmissionScreenState extends State<AdmissionScreen> {
  static const _titles = ['Identité', 'Motif', 'Prise en charge'];

  int _step = 0;
  int? _level;

  @override
  Widget build(BuildContext context) {
    final wide = !AppLayout.of(context).isPhone;
    return PatientsBuilder(
      builder: (context, data) {
        final draft = data.admission;
        final last = _step == _titles.length - 1;
        return AppPage(
          topBar: AppTopBar(
            title: 'Admission',
            subtitle:
                'Étape ${_step + 1} sur ${_titles.length} · ${_titles[_step]}',
            leading: _step == 0 ? TopBarLeading.close : TopBarLeading.back,
            onLeading: _step == 0
                ? () => context.pop()
                : () => setState(() => _step--),
          ),
          footer: WizardFooter(
            label: last ? 'Admettre en ${draft.bed}' : 'Suivant',
            wide: wide,
            onBack: _step == 0 ? null : () => setState(() => _step--),
            onNext: last ? () => context.pop() : () => setState(() => _step++),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StepsBar(total: _titles.length, done: _step + 1),
              Expanded(
                child: CenteredContent(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: AppDimens.space16),
                    children: switch (_step) {
                      0 => [
                        AdmissionBed(draft: draft),
                        AdmissionIdentity(draft: draft),
                      ],
                      1 => [AdmissionReason(draft: draft)],
                      _ => [
                        AdmissionCare(
                          draft: draft,
                          level: _level ?? draft.level,
                          onLevel: (i) => setState(() => _level = i),
                        ),
                      ],
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

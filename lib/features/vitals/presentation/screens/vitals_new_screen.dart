import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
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
  int? _pain;

  @override
  Widget build(BuildContext context) {
    return VitalsBuilder(
      builder: (context, data) {
        final f = data.inputs;
        return AppPage(
          topBar: AppTopBar(
            title: 'Nouveau relevé',
            subtitle: '${data.patient} · ${data.readingTime}',
            leading: TopBarLeading.close,
          ),
          footer: FormFooter(
            children: [
              AppButton(label: 'Enregistrer', onPressed: () => context.pop()),
            ],
          ),
          body: CenteredContent(
            child: ListView(
              children: [
                FormStack(
                  gap: AppDimens.space14,
                  children: [
                    TwoColumns(
                      left: VitalEntryField(field: f[0]),
                      right: VitalEntryField(field: f[1]),
                    ),
                    VitalEntryField(field: f[2]),
                    TwoColumns(
                      left: VitalEntryField(field: f[3]),
                      right: VitalEntryField(field: f[4]),
                    ),
                    PainScale(
                      selected: _pain ?? data.pain,
                      onChanged: (k) => setState(() => _pain = k),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

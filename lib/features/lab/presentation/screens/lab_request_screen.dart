import 'package:flutter/material.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_action_listener.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_request_parts.dart';

/// Demander des examens : catalogue du labo de l'établissement, urgence.
class LabRequestScreen extends StatefulWidget {
  const LabRequestScreen({super.key});

  @override
  State<LabRequestScreen> createState() => _LabRequestScreenState();
}

class _LabRequestScreenState extends State<LabRequestScreen> {
  Set<int>? _chosen;
  bool _urgent = true;

  @override
  Widget build(BuildContext context) {
    return LabActionListener(
      actions: const {LabAction.order},
      onSuccess: () => context.pop(),
      child: LabBuilder(
        builder: (context, data) {
          final chosen = _chosen ??= {
            for (var i = 0; i < data.catalog.length; i++)
              if (data.catalog[i].selected) i,
          };
          final bloc = context.read<LabBloc>();
          final n = chosen.length;
          return AppPage(
            topBar: AppTopBar(
              title: 'Demander des examens',
              subtitle: data.patient,
              leading: TopBarLeading.close,
            ),
            footer: FormFooter(
              children: [
                AppButton(
                  label: n > 1 ? 'Envoyer $n demandes' : 'Envoyer la demande',
                  onPressed: n == 0
                      ? null
                      : () => bloc.add(
                          LabExamsOrdered([
                            for (final i in chosen) data.catalog[i].id,
                          ], urgent: _urgent),
                        ),
                ),
              ],
            ),
            body: CenteredContent(
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppDimens.space16),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppDimens.space16,
                      AppDimens.space16,
                      AppDimens.space16,
                      AppDimens.space4,
                    ),
                    child: AppInput(
                      placeholder: 'Chercher un examen',
                      leadingIcon: AppIcons.search,
                    ),
                  ),
                  SectionHeader(
                    title: 'Examens',
                    meta: n > 1 ? '$n choisis' : '$n choisi',
                  ),
                  DividedColumn(
                    children: [
                      for (var i = 0; i < data.catalog.length; i++)
                        ExamCheckRow(
                          name: data.catalog[i].name,
                          selected: chosen.contains(i),
                          onChanged: (v) => setState(
                            () => v ? chosen.add(i) : chosen.remove(i),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.space16,
                      AppDimens.space12,
                      AppDimens.space16,
                      AppDimens.space0,
                    ),
                    child: UrgentToggle(
                      hint: data.urgentHint,
                      value: _urgent,
                      onChanged: (v) => setState(() => _urgent = v),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

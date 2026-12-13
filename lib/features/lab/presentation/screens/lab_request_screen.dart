import 'package:flutter/material.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_action_listener.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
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
  @override
  void initState() {
    super.initState();
    context.read<LabBloc>().add(const LabCatalogOpened());
  }

  @override
  Widget build(BuildContext context) {
    return LabActionListener(
      actions: const {LabAction.order},
      onSuccess: () => context.pop(),
      child: LabBuilder(
        builder: (context, data) {
          final state = context.watch<LabBloc>().state;
          final chosen = state.chosenExamIds;
          final catalog = state.catalog;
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
                      : () => bloc.add(const LabOrderSubmitted()),
                ),
              ],
            ),
            body: CenteredContent(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: AppDimens.space16),
                    sliver: SliverList.list(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppDimens.space16,
                            AppDimens.space16,
                            AppDimens.space16,
                            AppDimens.space4,
                          ),
                          child: AppInput(
                            placeholder: 'Chercher un examen',
                            leadingIcon: AppIcons.search,
                            onChanged: (query) =>
                                bloc.add(LabCatalogQueryChanged(query)),
                          ),
                        ),
                        SectionHeader(
                          title: 'Examens',
                          meta: n > 1 ? '$n choisis' : '$n choisi',
                        ),
                      ],
                    ),
                  ),
                  SliverList.separated(
                    itemCount: catalog.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: AppDimens.borderThin),
                    itemBuilder: (context, i) => ExamCheckRow(
                      name: catalog[i].name,
                      selected: chosen.contains(catalog[i].id),
                      onChanged: (_) =>
                          bloc.add(LabCatalogExamToggled(catalog[i].id)),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimens.space16,
                        AppDimens.space12,
                        AppDimens.space16,
                        AppDimens.space0,
                      ),
                      child: UrgentToggle(
                        hint: data.urgentHint,
                        value: state.orderUrgent,
                        onChanged: (v) => bloc.add(LabOrderUrgencyChanged(v)),
                      ),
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

import 'package:flutter/material.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_action_listener.dart';
import 'package:lopitalo/features/lab/presentation/bloc/lab_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/layout/centered_content.dart';
import 'package:lopitalo/core/widgets/layout/form_footer.dart';
import 'package:lopitalo/core/widgets/navigation/app_top_bar.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_builder.dart';
import 'package:lopitalo/features/lab/presentation/widgets/lab_request_parts.dart';

/// Demander des examens en saisie libre, avec un nouveau champ automatique.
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
        builder: (context, data) => BlocBuilder<LabBloc, LabState>(
          buildWhen: (a, b) =>
              a.examNames != b.examNames ||
              a.orderUrgent != b.orderUrgent ||
              a.actionStatus != b.actionStatus,
          builder: (context, state) {
            final bloc = context.read<LabBloc>();
            final n = state.examCount;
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
                    isLoading: state.actionStatus == LoadStatus.loading,
                    onPressed:
                        n == 0 || state.actionStatus == LoadStatus.loading
                        ? null
                        : () => bloc.add(const LabOrderSubmitted()),
                  ),
                ],
              ),
              body: CenteredContent(
                child: CustomScrollView(
                  slivers: [
                    const SliverToBoxAdapter(
                      child: SectionHeader(title: 'Examens demandés'),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.space16,
                      ),
                      sliver: SliverList.separated(
                        itemCount: state.examNames.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppDimens.space12),
                        itemBuilder: (context, i) => AppField(
                          key: ValueKey(i),
                          label: 'Examen ${i + 1}',
                          child: AppInput(
                            initialValue: state.examNames[i],
                            placeholder: 'Ex. : NFS, échographie abdominale…',
                            onChanged: (text) =>
                                bloc.add(LabExamNameChanged(i, text)),
                          ),
                        ),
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
      ),
    );
  }
}

import 'package:lopitalo/features/patients/presentation/widgets/admission_location.dart';
import 'package:lopitalo/features/patients/presentation/bloc/admission_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/widgets/admission_fields.dart';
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

  final _wizard = AdmissionBloc();
  int get _step => _wizard.state.step;

  @override
  void dispose() {
    _wizard.close();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    context.read<PatientsBloc>().add(const PatientsRequested());
  }

  final _fields = AdmissionFields();

  void _submit(AdmissionDraft draft) => context.read<PatientsBloc>().add(
    PatientAdmitted(
      _fields.toAdmission(
        draft,
        plannedDischargeAt: _wizard.state.plannedDischargeAt,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final wide = !AppLayout.of(context).isPhone;
    return BlocListener<PatientsBloc, PatientsState>(
      listenWhen: (a, b) =>
          (b.action == PatientAction.admit ||
              b.action == PatientAction.service) &&
          (a.action != b.action || a.actionStatus != b.actionStatus),
      listener: (context, state) {
        if (state.action == PatientAction.admit &&
            state.actionStatus == LoadStatus.success) {
          context.pushReplacement(AppRoutes.patientFile);
        } else if (state.actionStatus == LoadStatus.failure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(state.actionFailure?.message ?? '')),
            );
        }
      },
      child: BlocConsumer<AdmissionBloc, AdmissionState>(
        bloc: _wizard,
        listener: (context, state) {
          if (state.failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
          }
        },
        builder: (context, state) => PatientsBuilder(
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
                    : () => _wizard.add(const AdmissionBack()),
              ),
              footer: IntrinsicHeight(
                child: BlocSelector<PatientsBloc, PatientsState, bool>(
                  selector: (s) => s.actionStatus == LoadStatus.loading,
                  builder: (context, busy) => WizardFooter(
                    isLoading: busy,
                    label: last ? 'Admettre en ${draft.bed}' : 'Suivant',
                    wide: wide,
                    onBack: _step == 0
                        ? null
                        : () => _wizard.add(const AdmissionBack()),
                    onNext: last
                        ? () => _submit(draft)
                        : () => _wizard.add(
                            AdmissionNext(
                              _fields.toAdmission(
                                draft,
                                plannedDischargeAt:
                                    _wizard.state.plannedDischargeAt,
                              ),
                              step: state.step,
                            ),
                          ),
                  ),
                ),
              ),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StepsBar(total: _titles.length, done: _step + 1),
                  Expanded(
                    child: CenteredContent(
                      child: SizedBox(
                        width: double.infinity,
                        child: ListView(
                          key: ValueKey(_step),
                          padding: const EdgeInsets.only(
                            bottom: AppDimens.space16,
                          ),
                          children: switch (_step) {
                            0 => [
                              AdmissionLocation(data: data),
                              AdmissionIdentity(
                                draft: draft,
                                fields: _fields,
                                onChanged: () => setState(() {}),
                              ),
                            ],
                            1 => [AdmissionReason(fields: _fields)],
                            _ => [
                              AdmissionCare(
                                draft: draft,
                                level: _fields.level ?? draft.level,
                                onLevel: (i) =>
                                    setState(() => _fields.level = i),
                                plannedDischargeAt: state.plannedDischargeAt,
                                onDischargeDate: (date) => _wizard.add(
                                  AdmissionDischargeDateChanged(date),
                                ),
                              ),
                            ],
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

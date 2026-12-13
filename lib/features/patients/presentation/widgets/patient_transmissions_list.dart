import 'package:lopitalo/core/enums/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/feedback/empty_state.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';

class PatientTransmissionsList extends StatefulWidget {
  const PatientTransmissionsList({super.key, required this.entries});
  final List<PatientTransmission> entries;

  @override
  State<PatientTransmissionsList> createState() =>
      _PatientTransmissionsListState();
}

class _PatientTransmissionsListState extends State<PatientTransmissionsList> {
  String? _openingAdmission;

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: AppIcons.edit,
          title: 'Aucune transmission',
          detail: 'Les tâches et les notes des patients apparaîtront ici.',
        ),
      );
    }
    return BlocListener<PatientsBloc, PatientsState>(
      listenWhen: (_, state) =>
          _openingAdmission != null &&
          state.status == LoadStatus.success &&
          state.selectedId == _openingAdmission,
      listener: (context, state) {
        _openingAdmission = null;
        context.push(AppRoutes.handoverThread);
      },
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: AppDimens.fabClearance),
        itemCount: entries.length,
        separatorBuilder: (_, _) =>
            Divider(height: AppDimens.borderThin, color: context.palette.line),
        itemBuilder: (context, index) {
          final entry = entries[index];
          final patient = entry.patient;
          return ListRow(
            leading: BedNumber(patient.bed),
            title: patient.name,
            trailing: PriorityTag(
              label: patient.priority,
              tone: patient.tone,
              size: PriorityTagSize.small,
            ),
            subtitleWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.meta, style: context.text.caption),
                Text(entry.text, style: context.text.body),
              ],
            ),
            onTap: () {
              _openingAdmission = patient.admissionId;
              context.read<PatientsBloc>().add(
                PatientSelected(patient.admissionId),
              );
            },
          );
        },
      ),
    );
  }
}

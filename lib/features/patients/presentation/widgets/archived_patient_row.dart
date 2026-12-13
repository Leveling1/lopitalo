import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';

/// Résumé d'un séjour archivé ouvrant la fiche du patient.
class ArchivedPatientRow extends StatelessWidget {
  const ArchivedPatientRow({super.key, required this.stay});

  final ArchivedStay stay;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: context.palette.line,
          width: AppDimens.borderThin,
        ),
      ),
    ),
    child: ListRow(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      titleWidget: Row(
        children: [
          Expanded(child: Text(stay.name, style: context.text.item)),
          const SizedBox(width: AppDimens.space8),
          Text(stay.length, style: context.text.monoSmall),
        ],
      ),
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimens.space4),
          Text(stay.diagnosis, style: context.text.subtitle),
          const SizedBox(height: AppDimens.space4),
          Text('${stay.dates} · ${stay.outcome}', style: context.text.caption),
        ],
      ),
      onTap: () {
        context.read<PatientsBloc>().add(PatientSelected(stay.admissionId));
        context.push(AppRoutes.patientFile);
      },
    ),
  );
}

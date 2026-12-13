import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/app_table.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/widgets/file_parts.dart';

/// Filtres de la liste ; « Archives » ouvre les séjours terminés.
class PatientFilters extends StatelessWidget {
  const PatientFilters({super.key, required this.filters});

  final List<(String, int?)> filters;

  @override
  Widget build(BuildContext context) => ChipWrap(
    children: [
      for (var i = 0; i < filters.length; i++)
        AppChip(
          label: filters[i].$2 == null
              ? filters[i].$1
              : '${filters[i].$1} · ${filters[i].$2}',
          selected: i == 0,
          onTap: filters[i].$2 == null
              ? () => context.push(AppRoutes.archives)
              : () {},
        ),
    ],
  );
}

/// Patients en liste (téléphone, tablette).
class PatientList extends StatelessWidget {
  const PatientList({super.key, required this.patients});

  final List<PatientRow> patients;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return DividedColumn(
      children: [
        for (final r in patients)
          ListRow(
            leading: BedNumber(r.bed),
            title: r.name,
            subtitle: '${r.diagnosis} · ${r.day}',
            trailing: PriorityTag(
              label: r.priority,
              tone: r.tone,
              size: PriorityTagSize.small,
            ),
            titleStyle: t.item,
            onTap: () {
              context.read<PatientsBloc>().add(PatientSelected(r.admissionId));
              context.push(AppRoutes.patientFile);
            },
          ),
      ],
    );
  }
}

/// Patients en tableau (ordinateur) ; la température hors norme en rouge.
class PatientTable extends StatelessWidget {
  const PatientTable({
    super.key,
    required this.patients,
    required this.selectedId,
  });

  final List<PatientRow> patients;
  final String? selectedId;

  @override
  Widget build(BuildContext context) => AppTable(
    columns: const [
      AppTableColumn('Lit'),
      AppTableColumn('Patient', flex: 1.4),
      AppTableColumn('Priorité'),
      AppTableColumn('Motif', flex: 1.6),
      AppTableColumn('Jour'),
      AppTableColumn('Temp. °C', alignEnd: true),
    ],
    rows: [
      for (final r in patients)
        AppTableRow(
          [
            BedNumber(r.bed),
            AppTableText(r.name, bold: true),
            PriorityTag(
              label: r.priority,
              tone: r.tone,
              size: PriorityTagSize.small,
            ),
            AppTableText(r.diagnosis),
            AppTableText(r.day, mono: true),
            AppTableText(r.temperature, mono: true, alert: r.feverish),
          ],
          highlighted: r.admissionId == selectedId,
          onTap: () =>
              context.read<PatientsBloc>().add(PatientSelected(r.admissionId)),
        ),
    ],
  );
}

/// Aperçu du patient sélectionné, à droite du tableau.
class PatientPreview extends StatelessWidget {
  const PatientPreview({super.key, required this.file});

  final PatientFile file;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.space16,
          AppDimens.space20,
          AppDimens.space16,
          AppDimens.space0,
        ),
        child: Row(
          children: [
            Expanded(child: Text(file.name, style: context.text.headlineSmall)),
            AppLinkButton(
              label: 'Ouvrir',
              dense: true,
              onPressed: () => context.push(AppRoutes.patientFile),
            ),
          ],
        ),
      ),
      FileHeader(
        file: file,
        showDiagnosis: false,
        topPadding: AppDimens.space8,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.space16,
          AppDimens.space12,
          AppDimens.space16,
          AppDimens.space0,
        ),
        child: FileAlarm(file: file),
      ),
      LastReading(file: file, withAuthor: false),
    ],
  );
}

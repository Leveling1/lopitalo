import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';

/// Statut du séjour et service : filtres propres à la liste des patients.
class PatientFilters extends StatelessWidget {
  const PatientFilters({super.key, required this.data, this.showStatus = true});

  final PatientsData data;
  final bool showStatus;

  @override
  Widget build(BuildContext context) => ChipWrap(
    children: [
      if (showStatus)
        for (var i = 0; i < data.filters.length; i++)
          AppChip(
            label: '${data.filters[i].$1} · ${data.filters[i].$2}',
            selected: data.showArchives == (i == 1),
            onTap: () => context.read<PatientsBloc>().add(
              PatientsFilterChanged(archived: i == 1),
            ),
          ),
      AppChip(
        label: data.selectedService.isEmpty
            ? 'Tous les services'
            : data.service,
        icon: AppIcons.filter,
        selected: data.selectedService.isNotEmpty,
        onTap: () async {
          final bloc = context.read<PatientsBloc>();
          final selected = await showAppSheet<String>(
            context: context,
            builder: (context) => AppSheet(
              children: [
                Text('Filtrer par service', style: context.text.headlineSmall),
                ListRow(
                  title: 'Tous les services',
                  highlighted: data.selectedService.isEmpty,
                  onTap: () => Navigator.of(context).pop(''),
                ),
                for (final service in data.services)
                  ListRow(
                    title: service.$2,
                    highlighted: data.selectedService == service.$1,
                    onTap: () => Navigator.of(context).pop(service.$1),
                  ),
              ],
            ),
          );
          if (selected != null && !bloc.isClosed) {
            bloc.add(PatientsFilterChanged(serviceId: selected));
          }
        },
      ),
    ],
  );
}

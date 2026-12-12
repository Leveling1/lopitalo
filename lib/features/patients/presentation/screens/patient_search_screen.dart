import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/layout/app_shell.dart';
import 'package:lopitalo/core/widgets/navigation/app_search_bar.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patient_list.dart';
import 'package:lopitalo/features/patients/presentation/widgets/patients_builder.dart';

/// Recherche d'un patient du service, par nom, lit ou diagnostic.
class PatientSearchScreen extends StatefulWidget {
  const PatientSearchScreen({super.key});

  @override
  State<PatientSearchScreen> createState() => _PatientSearchScreenState();
}

class _PatientSearchScreenState extends State<PatientSearchScreen> {
  @override
  void initState() {
    super.initState();
    // Chaque ouverture repart d'une recherche vide.
    context.read<PatientsBloc>().add(const PatientsSearchChanged(''));
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      topBar: AppSearchBar(
        placeholder: 'Rechercher un patient, un lit',
        onChanged: (query) =>
            context.read<PatientsBloc>().add(PatientsSearchChanged(query)),
      ),
      body: PatientsBuilder(builder: (context, data) => _Results(data: data)),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.data});

  final PatientsData data;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      PatientsBloc,
      PatientsState,
      (String, List<PatientRow>?)
    >(
      selector: (s) => (s.query, s.results),
      builder: (context, search) {
        final (query, results) = search;
        final found = query.isEmpty ? data.patients : results ?? data.patients;
        if (found.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(AppDimens.space24),
            child: Text(
              'Aucun patient ne correspond à « $query ».',
              style: context.text.subtitle,
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView(
          children: [
            SectionHeader(
              title: query.isEmpty ? 'Patients du service' : 'Résultats',
              meta: '${found.length}',
            ),
            PatientList(patients: found),
          ],
        );
      },
    );
  }
}

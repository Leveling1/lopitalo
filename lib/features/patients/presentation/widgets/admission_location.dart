import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/widgets/forms/app_dropdown.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'admission_steps.dart';

/// Le service détermine les lits disponibles pour l'admission.
class AdmissionLocation extends StatelessWidget {
  const AdmissionLocation({super.key, required this.data});
  final PatientsData data;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.all(AppDimens.space16),
        child: AppField(
          label: 'Service',
          required: true,
          child: AppDropdown(
            label: 'Service',
            value: data.admission.serviceId,
            options: [for (final service in data.services) service.$1],
            optionLabel: (id) =>
                data.services.firstWhere((service) => service.$1 == id).$2,
            onChanged: (id) =>
                context.read<PatientsBloc>().add(AdmissionServiceSelected(id)),
          ),
        ),
      ),
      AdmissionBed(draft: data.admission),
    ],
  );
}

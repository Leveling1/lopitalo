import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/list_row.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';

/// « Y transférer un patient » : choisir d'abord qui change de lit.
///
/// Sans ce choix, le transfert porterait sur le dernier dossier ouvert.
class TransferPatientSheet extends StatelessWidget {
  const TransferPatientSheet({
    super.key,
    required this.target,
    required this.patients,
  });

  /// Lit libre qui va recevoir le patient.
  final WardBed target;

  /// Lits occupés du service.
  final List<WardBed> patients;

  static Future<void> show(
    BuildContext context,
    WardBed target,
    WardBloc bloc,
  ) => showAppSheet<void>(
    context: context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: TransferPatientSheet(
        target: target,
        patients: bloc.state.data?.occupiedBeds ?? const [],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return AppSheet(
      children: [
        Text('Quel patient va en ${target.bed} ?', style: t.titleLarge),
        if (patients.isEmpty)
          Text('Aucun patient dans ce service.', style: t.subtitle)
        else
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height / 2,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: patients.length,
              itemBuilder: (context, i) => ListRow(
                leading: BedNumber(patients[i].bed),
                title: patients[i].patient ?? '',
                subtitle: patients[i].diagnosis,
                chevron: true,
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimens.space12,
                ),
                onTap: () {
                  context.read<WardBloc>().add(WardBedSelected(patients[i]));
                  Navigator.of(context).pop();
                  context.push(AppRoutes.changeBed);
                },
              ),
            ),
          ),
      ],
    );
  }
}

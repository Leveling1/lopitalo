import 'package:lopitalo/core/widgets/access/access_gate.dart';
import 'package:lopitalo/core/access/app_access.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/features/ward/presentation/bloc/ward_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/data/action_row.dart';
import 'package:lopitalo/core/widgets/data/bed_number.dart';
import 'package:lopitalo/core/widgets/data/priority_tag.dart';
import 'package:lopitalo/core/widgets/feedback/alarm_banner.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/overlays/app_sheet.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/presentation/widgets/transfer_patient_sheet.dart';

/// Ouvre la feuille d'un lit : gestes courants (occupé) ou admission (libre).
void showBedSheet(BuildContext context, WardBed bed, BedDetail? detail) {
  final bloc = context.read<WardBloc>();
  showAppSheet<void>(
    context: context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: bed.state == BedState.occupied && detail != null
          ? _OccupiedSheet(bed: bed, detail: detail)
          : _FreeSheet(bed: bed),
    ),
  );
}

void _send(BuildContext context, WardEvent event) {
  context.read<WardBloc>().add(event);
  Navigator.of(context).pop();
}

void _go(BuildContext context, String route) {
  Navigator.of(context).pop();
  context.push(route);
}

class _Header extends StatelessWidget {
  const _Header({required this.bed, required this.title, required this.sub});

  final WardBed bed;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Row(
      children: [
        BedNumber(bed.bed, fontSize: AppDimens.bedSheetNumber),
        const SizedBox(width: AppDimens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.item),
              Text(sub, style: t.subtitle),
            ],
          ),
        ),
        if (bed.priority != null)
          PriorityTag(
            label: bed.priority!,
            tone: bed.tone,
            size: PriorityTagSize.small,
          ),
      ],
    );
  }
}

class _OccupiedSheet extends StatelessWidget {
  const _OccupiedSheet({required this.bed, required this.detail});

  final WardBed bed;
  final BedDetail detail;

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      children: [
        _Header(
          bed: bed,
          title: bed.patient ?? '',
          sub: '${bed.diagnosis} · ${bed.day}',
        ),
        if (bed.late != null)
          AlarmBanner(
            tone: AlarmTone.soft,
            icon: AppIcons.clock,
            title: 'Non vu depuis ${bed.late}',
            subtitle: detail.alarmDetail,
          ),
        Column(
          children: [
            if (context.allows(AppAction.recordVitals))
              ActionRow(
                icon: AppIcons.vitalSigns,
                label: 'Saisir des constantes',
                onTap: () => _go(context, AppRoutes.vitalsNew),
              ),
            ActionRow(
              icon: AppIcons.user,
              label: 'Ouvrir la fiche',
              onTap: () => _go(context, AppRoutes.patientFile),
            ),
            if (context.allows(AppAction.admitPatient))
              ActionRow(
                icon: AppIcons.transfer,
                label: 'Changer de lit',
                onTap: () => _go(context, AppRoutes.changeBed),
              ),
          ],
        ),
      ],
    );
  }
}

class _FreeSheet extends StatelessWidget {
  const _FreeSheet({required this.bed});

  final WardBed bed;

  @override
  Widget build(BuildContext context) {
    final unavailable = bed.state == BedState.unavailable;
    final canAdmit = context.allows(AppAction.admitPatient);
    return AppSheet(
      children: [
        _Header(
          bed: bed,
          title: unavailable ? 'Lit indisponible' : 'Lit libre',
          sub: bed.room,
        ),
        if (!unavailable && canAdmit)
          AppButton(
            label: 'Admettre un patient',
            icon: AppIcons.add,
            expand: true,
            onPressed: () => _go(context, AppRoutes.admission),
          ),
        Column(
          children: [
            if (!unavailable && canAdmit)
              ActionRow(
                icon: AppIcons.transfer,
                label: 'Y transférer un patient',
                onTap: () {
                  final bloc = context.read<WardBloc>();
                  final navigator = Navigator.of(context)..pop();
                  TransferPatientSheet.show(navigator.context, bed, bloc);
                },
              ),
            if (context.allows(AppAction.freeBed))
              ActionRow(
                icon: AppIcons.snooze,
                label: unavailable
                    ? 'Remettre en service'
                    : 'Indisponible (nettoyage, panne)',
                onTap: () => _send(context, WardBedAvailabilityToggled(bed)),
              ),
          ],
        ),
      ],
    );
  }
}

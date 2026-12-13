import 'package:lopitalo/core/widgets/forms/app_date_input.dart';
import 'admission_pediatric_fields.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/features/patients/presentation/bloc/patients_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_link_button.dart';
import 'package:lopitalo/core/widgets/data/section_header.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/core/widgets/forms/app_phone_input.dart';
import 'package:lopitalo/core/widgets/forms/priority_option.dart';
import 'package:lopitalo/core/widgets/forms/segmented_control.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/core/widgets/surfaces/app_card.dart';
import 'package:lopitalo/features/patients/domain/entities/patients_data.dart';
import 'package:lopitalo/features/patients/presentation/widgets/admission_fields.dart';

/// Rappel du lit choisi sur le plan, avec « Changer ».
class AdmissionBed extends StatelessWidget {
  const AdmissionBed({super.key, required this.draft});

  final AdmissionDraft draft;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.space16,
        AppDimens.space16,
        AppDimens.space16,
        AppDimens.space0,
      ),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space12,
        ),
        child: Row(
          children: [
            AppIcon(AppIcons.bed, color: context.palette.ink),
            const SizedBox(width: AppDimens.space12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: draft.bedId == null
                          ? 'Aucun lit disponible'
                          : 'Lit ${draft.bed}',
                      style: t.item,
                    ),
                    TextSpan(text: ' · ${draft.bedPlace}', style: t.subtitle),
                  ],
                ),
              ),
            ),
            AppLinkButton(
              label: 'Changer',
              dense: true,
              onPressed: () => context
                  .push('${AppRoutes.changeBed}?mode=admission')
                  .then((_) {
                    if (context.mounted) {
                      context.read<PatientsBloc>().add(
                        const PatientsRequested(),
                      );
                    }
                  }),
            ),
          ],
        ),
      ),
    );
  }
}

/// Étape 1 : identité.
class AdmissionIdentity extends StatelessWidget {
  const AdmissionIdentity({
    super.key,
    required this.draft,
    required this.fields,
    required this.onChanged,
  });

  final AdmissionDraft draft;
  final AdmissionFields fields;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => FormStack(
    children: [
      TwoColumns(
        left: AppField(
          label: 'Nom',
          required: true,
          child: AppInput(
            initialValue: fields.lastName,
            onChanged: (v) => fields.lastName = v,
          ),
        ),
        right: AppField(
          label: 'Prénom',
          required: true,
          child: AppInput(
            initialValue: fields.firstName,
            onChanged: (v) => fields.firstName = v,
          ),
        ),
      ),
      AppField(
        label: 'Sexe',
        required: !draft.pediatric,
        child: SegmentedControl(
          labels: [...draft.sexes, if (draft.pediatric) 'Non renseigné'],
          selected: fields.sex ?? (draft.pediatric ? draft.sexes.length : -1),
          onChanged: (i) {
            fields.sex = i == draft.sexes.length ? null : i;
            onChanged();
          },
        ),
      ),
      TwoColumns(
        left: AppField(
          label: 'Âge',
          hint: draft.pediatric ? 'Si la date de naissance est inconnue' : null,
          required: !draft.pediatric,
          child: AppInput(
            initialValue: fields.age,
            onChanged: (v) => fields.age = v,
            mono: true,
            unit: 'ans',
            keyboardType: TextInputType.number,
          ),
        ),
        right: AppField(
          label: 'N° de dossier',
          child: AppInput(
            initialValue: draft.fileNumber,
            mono: true,
            look: AppInputLook.readOnly,
          ),
        ),
      ),
      AppField(
        label: draft.pediatric
            ? "Téléphone de l’accompagnant"
            : "Téléphone d'un proche",
        child: AppPhoneInput(
          initialValue: fields.contactPhone,
          placeholder: 'Facultatif',
          onChanged: (p) => fields.contactPhone = p?.international,
        ),
      ),
      if (draft.pediatric)
        AdmissionPediatricFields(fields: fields, onChanged: onChanged),
    ],
  );
}

/// Étape 2 : motif d'hospitalisation.
class AdmissionReason extends StatelessWidget {
  const AdmissionReason({super.key, required this.fields});

  final AdmissionFields fields;

  @override
  Widget build(BuildContext context) => FormStack(
    children: [
      AppField(
        label: "Motif d'hospitalisation",
        required: true,
        child: AppInput(
          initialValue: fields.reason,
          onChanged: (v) => fields.reason = v,
        ),
      ),
      AppField(
        label: 'Antécédents, allergies',
        hint: 'Facultatif. Visible de toute l’équipe.',
        child: AppInput(
          initialValue: fields.history,
          onChanged: (v) => fields.history = v,
          placeholder: 'Rien à signaler',
          multiline: true,
        ),
      ),
    ],
  );
}

/// Étape 3 : priorité, médecin, sortie prévue.
class AdmissionCare extends StatelessWidget {
  const AdmissionCare({
    super.key,
    required this.draft,
    required this.level,
    required this.onLevel,
    required this.plannedDischargeAt,
    required this.onDischargeDate,
  });

  final AdmissionDraft draft;
  final int level;
  final ValueChanged<int> onLevel;
  final DateTime? plannedDischargeAt;
  final ValueChanged<DateTime?> onDischargeDate;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionHeader(
        title: 'Priorité',
        meta: "niveaux de l'établissement",
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimens.space16),
        child: Column(
          children: [
            for (var i = 0; i < draft.levels.length; i++) ...[
              if (i > 0) const SizedBox(height: AppDimens.space8),
              PriorityOption(
                label: draft.levels[i].label,
                detail: draft.levels[i].alarm,
                tone: draft.levels[i].tone,
                selected: i == level,
                onTap: () => onLevel(i),
              ),
            ],
          ],
        ),
      ),
      FormStack(
        children: [
          AppField(
            label: 'Médecin responsable',
            child: AppInput(
              initialValue: draft.doctor,
              look: AppInputLook.readOnly,
            ),
          ),
          AppField(
            label: 'Sortie prévue',
            hint: 'Facultatif',
            child: AppDateInput(
              label: 'Sortie prévue',
              value: plannedDischargeAt,
              onChanged: onDischargeDate,
            ),
          ),
        ],
      ),
    ],
  );
}

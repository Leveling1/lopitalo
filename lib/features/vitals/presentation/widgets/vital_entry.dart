import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/animations/press/pressable.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/forms/app_input.dart';
import 'package:lopitalo/features/vitals/domain/entities/vitals_data.dart';

/// Saisie d'une constante : gros chiffres, unité, interprétation écrite.
class VitalEntryField extends StatelessWidget {
  const VitalEntryField({super.key, required this.field, this.onChanged});

  final VitalInputField field;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => AppField(
    label: field.label,
    hint: field.hint,
    error: field.alert,
    child: AppInput(
      initialValue: field.value.isEmpty ? null : field.value,
      onChanged: onChanged,
      placeholder: field.placeholder,
      size: AppInputSize.vital,
      unit: field.unit,
      look: field.alert ? AppInputLook.error : AppInputLook.normal,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    ),
  );
}

/// Deux champs numériques pour les deux composantes de la tension.
class VitalPressureFields extends StatelessWidget {
  const VitalPressureFields({
    super.key,
    required this.field,
    required this.onSystolicChanged,
    required this.onDiastolicChanged,
  });

  final VitalInputField field;
  final ValueChanged<String> onSystolicChanged;
  final ValueChanged<String> onDiastolicChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      TwoColumns(
        left: VitalEntryField(
          field: VitalInputField(
            '${field.label} systolique',
            field.systolic,
            field.unit,
            alert: field.alert,
            placeholder: field.systolicPlaceholder,
          ),
          onChanged: onSystolicChanged,
        ),
        right: VitalEntryField(
          field: VitalInputField(
            '${field.label} diastolique',
            field.diastolic,
            field.unit,
            placeholder: field.diastolicPlaceholder,
          ),
          onChanged: onDiastolicChanged,
        ),
      ),
      if (field.hint != null) ...[
        const SizedBox(height: AppDimens.space6),
        Text(
          field.hint!,
          style: field.alert ? context.text.hintError : context.text.hint,
        ),
      ],
    ],
  );
}

/// Échelle de douleur de 0 à 10.
class PainScale extends StatelessWidget {
  const PainScale({
    super.key,
    this.label = 'Douleur',
    required this.selected,
    required this.onChanged,
  });

  final String label;

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return AppField(
      label: '$label (0 à 10)',
      child: Row(
        children: [
          for (var k = 0; k <= 10; k++) ...[
            if (k > 0) const SizedBox(width: AppDimens.space4),
            Expanded(
              child: Pressable(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(k);
                },
                selected: k == selected,
                semanticLabel: '$label $k',
                builder: (context, pressed) => Container(
                  height: AppDimens.painBoxHeight,
                  alignment: Alignment.center,
                  decoration: AppShapes.box(
                    color: k == selected
                        ? p.selected
                        : pressed
                        ? p.surfaceTint
                        : p.surface,
                    radius: AppDimens.radiusSm,
                    borderColor: k == selected ? null : p.line,
                    borderWidth: AppDimens.border,
                  ),
                  child: Text(
                    '$k',
                    style: t.monoSmall.copyWith(
                      color: k == selected ? p.onSelected : p.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

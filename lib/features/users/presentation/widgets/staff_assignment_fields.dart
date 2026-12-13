import 'package:flutter/widgets.dart';
import 'package:lopitalo/core/widgets/forms/app_chip.dart';
import 'package:lopitalo/core/widgets/forms/app_field.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';

/// Choix du rôle parmi ceux de l'établissement (création et modification).
class StaffRoleField extends StatelessWidget {
  const StaffRoleField({
    super.key,
    required this.roles,
    required this.selected,
    required this.onSelected,
    this.hint = 'Rôles définis par votre établissement',
  });

  final List<String> roles;
  final int selected;
  final ValueChanged<int> onSelected;
  final String hint;

  @override
  Widget build(BuildContext context) => AppField(
    label: 'Rôle',
    hint: hint,
    child: ChipWrap(
      children: [
        for (final (i, r) in roles.indexed)
          AppChip(
            label: r,
            selected: i == selected,
            onTap: () => onSelected(i),
          ),
      ],
    ),
  );
}

/// Choix des services (plusieurs possibles).
class StaffServicesField extends StatelessWidget {
  const StaffServicesField({
    super.key,
    required this.services,
    required this.selected,
    required this.onToggled,
    this.hint,
  });

  final List<String> services;
  final Set<int> selected;
  final ValueChanged<int> onToggled;
  final String? hint;

  @override
  Widget build(BuildContext context) => AppField(
    label: 'Services',
    hint: hint,
    child: ChipWrap(
      children: [
        for (final (i, s) in services.indexed)
          AppChip(
            label: s,
            selected: selected.contains(i),
            icon: selected.contains(i) ? AppIcons.check : null,
            onTap: () => onToggled(i),
          ),
      ],
    ),
  );
}

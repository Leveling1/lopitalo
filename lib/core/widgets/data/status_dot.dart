import 'package:flutter/widgets.dart';

import '../../enums/enums.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';

/// État écrit, précédé d'un point de couleur : actif, à activer, suspendu…
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.label, required this.tone});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dot = switch (tone) {
      StatusTone.active => p.statusActive,
      StatusTone.pending => p.statusPending,
      StatusTone.inactive => p.statusInactive,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppDimens.statusDot,
          height: AppDimens.statusDot,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppDimens.space6),
        Flexible(
          child: Text(
            label,
            style: context.text.status.copyWith(
              color: tone == StatusTone.inactive ? p.inkSecondary : p.ink,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

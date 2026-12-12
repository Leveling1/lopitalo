import 'package:flutter/widgets.dart';

import '../../animations/loop/loop_entrance.dart';
import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../icons/app_icon.dart';
import 'ill_beds.dart';
import 'ill_parts.dart';

/// Illustration « Pour chaque établissement » : les services s'ajoutent un à
/// un, puis les rôles. Données fictives.
class EstablishmentIllustration extends StatelessWidget {
  const EstablishmentIllustration({
    super.key,
    this.scale = 1,
    this.halo = true,
  });

  final double scale;
  final bool halo;

  static const _services = [
    ('Chirurgie', '24 lits'),
    ('Médecine interne', '29 lits'),
    ('Pédiatrie', '16 lits'),
  ];
  static const _roles = ['Médecin', 'Infirmier', 'Laborantin'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.text;
    return IllustrationScene(
      scale: scale,
      halo: halo,
      children: [
        const IllGhosts(
          top: AppDimens.illEstablishmentGhostTop,
          height: AppDimens.illEstablishmentCardHeight,
        ),
        Positioned(
          left: AppDimens.illCardInset,
          right: AppDimens.illCardInset,
          top: AppDimens.illCardInset,
          child: IllCard(
            padding: const EdgeInsets.all(AppDimens.illCardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    IllIconBox(AppIcons.hospital),
                    SizedBox(width: AppDimens.space10),
                    Flexible(
                      child: IllTitle(
                        title: 'Hôpital Bonne Espérance',
                        subtitle: '3 services · 69 lits',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space6),
                for (var k = 0; k < _services.length; k++)
                  LoopEntrance(
                    kind: LoopEntranceKind.side,
                    delay: 0.3 + k * 0.25,
                    child: Container(
                      height: AppDimens.illServiceRowHeight,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: p.lineSoft,
                            width: AppDimens.borderThin,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_services[k].$1, style: t.illRow),
                          Text(_services[k].$2, style: t.illMono),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: AppDimens.space6),
                LoopEntrance(
                  kind: LoopEntranceKind.side,
                  delay: 1.05,
                  child: CustomPaint(
                    foregroundPainter: DashedBorderPainter(
                      color: p.lineDashed,
                      radius: AppDimens.radiusSm,
                    ),
                    child: Container(
                      height: AppDimens.illServiceRowHeight,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.space10,
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            AppIcons.add,
                            size: AppDimens.iconSm,
                            color: p.link,
                          ),
                          const SizedBox(width: AppDimens.space6),
                          Text(
                            'Ajouter un service',
                            style: t.illLabel.copyWith(color: p.link),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.space10),
                // Les quatre puces restent sur une ligne : réduites si la
                // police du téléphone est plus large que prévu.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      for (var k = 0; k < _roles.length; k++) ...[
                        LoopEntrance(
                          kind: LoopEntranceKind.pop,
                          delay: 1.5 + k * 0.15,
                          child: _RoleChip(label: _roles[k]),
                        ),
                        const SizedBox(width: AppDimens.space6),
                      ],
                      const LoopEntrance(
                        kind: LoopEntranceKind.pop,
                        delay: 1.95,
                        child: _RoleChip(label: '+ Rôle', add: true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label, this.add = false});

  final String label;
  final bool add;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: AppDimens.illChipHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.illChipPaddingH,
      ),
      decoration: AppShapes.box(
        color: add ? p.surface : p.surfaceTint,
        radius: AppDimens.radiusSm,
        borderColor: add ? p.lineDashed : null,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: context.text.illChip.copyWith(color: add ? p.link : p.ink),
      ),
    );
  }
}

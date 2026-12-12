import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lopitalo/core/routes/app_routes.dart';
import 'package:lopitalo/core/themes/app_diemens.dart';
import 'package:lopitalo/core/themes/app_theme.dart';
import 'package:lopitalo/core/widgets/buttons/app_button.dart';
import 'package:lopitalo/core/widgets/charts/fake_qr_code.dart';
import 'package:lopitalo/core/widgets/icons/app_icon.dart';
import 'package:lopitalo/features/sync/domain/entities/sync_data.dart';

/// Graine du QR fictif de partage.
const int shareQrSeed = 11;

/// « Le code change dans 0:42 ».
class QrCountdown extends StatelessWidget {
  const QrCountdown({super.key, required this.countdown});

  final String countdown;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Le code change dans '),
          TextSpan(
            text: countdown,
            style: t.monoSubtitle.copyWith(
              color: context.palette.ink,
              fontWeight: t.tableCellBold.fontWeight,
            ),
          ),
        ],
      ),
      style: t.subtitle,
      textAlign: TextAlign.center,
    );
  }
}

/// Code de partage toujours visible (tablette : point d'échange).
class QrSharePanel extends StatelessWidget {
  const QrSharePanel({super.key, required this.data});

  final SyncData data;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space20,
        vertical: AppDimens.space24,
      ),
      children: [
        Text(
          'Échanger par QR code',
          style: context.text.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppDimens.space16),
        Center(
          child: Container(
            padding: const EdgeInsets.all(AppDimens.space12),
            decoration: AppShapes.box(
              color: p.surface,
              radius: AppDimens.radiusMd,
              borderColor: p.line,
              borderWidth: AppDimens.border,
            ),
            child: const FakeQrCode(size: AppDimens.qrSize, seed: shareQrSeed),
          ),
        ),
        const SizedBox(height: AppDimens.space16),
        QrCountdown(countdown: data.countdown),
        const SizedBox(height: AppDimens.space16),
        AppButton(
          label: 'Scanner un code',
          icon: AppIcons.qrCode,
          style: AppButtonStyle.secondary,
          expand: true,
          onPressed: () => context.push(AppRoutes.syncScan),
        ),
      ],
    );
  }
}

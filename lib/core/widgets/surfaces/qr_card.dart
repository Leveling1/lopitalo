import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import '../charts/fake_qr_code.dart';

/// Carte d'un QR code à faire scanner, avec ses explications dessous.
class QrCard extends StatelessWidget {
  const QrCard({
    super.key,
    required this.children,
    this.qrSize = AppDimens.qrSize,
    this.seed = 7,
    this.gap = AppDimens.space16,
  });

  final List<Widget> children;
  final double qrSize;
  final int seed;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space20,
        vertical: AppDimens.space24,
      ),
      decoration: AppShapes.box(
        color: p.surface,
        radius: AppDimens.radiusLg,
        borderColor: p.line,
        borderWidth: AppDimens.border,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppDimens.space12),
            child: FakeQrCode(size: qrSize, seed: seed),
          ),
          for (final child in children) ...[SizedBox(height: gap), child],
        ],
      ),
    );
  }
}

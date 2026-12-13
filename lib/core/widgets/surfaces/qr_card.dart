import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';
import '../../themes/app_theme.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Carte d'un QR code à faire scanner, avec ses explications dessous.
class QrCard extends StatelessWidget {
  const QrCard({
    super.key,
    required this.children,
    this.qrSize = AppDimens.qrSize,
    required this.data,
    this.gap = AppDimens.space16,
  });

  final List<Widget> children;
  final double qrSize;
  final String data;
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
            child: QrImageView(
              data: data,
              size: qrSize,
              backgroundColor: p.surface,
              eyeStyle: QrEyeStyle(color: p.ink, eyeShape: QrEyeShape.square),
              dataModuleStyle: QrDataModuleStyle(
                color: p.ink,
                dataModuleShape: QrDataModuleShape.square,
              ),
            ),
          ),
          for (final child in children) ...[SizedBox(height: gap), child],
        ],
      ),
    );
  }
}

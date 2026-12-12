import 'package:flutter/widgets.dart';

import '../../themes/app_diemens.dart';

/// Centre un contenu pensé pour le téléphone sur un écran plus large
/// (tablette, ordinateur), sans dépasser [maxWidth].
class CenteredContent extends StatelessWidget {
  const CenteredContent({
    super.key,
    required this.child,
    this.maxWidth = AppDimens.readableMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

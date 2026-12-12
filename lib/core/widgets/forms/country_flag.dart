import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:phone_input/phone_input_package.dart';

import '../../themes/app_diemens.dart';

/// Drapeau rond d'un pays (fichiers SVG fournis par le package phone_input).
class CountryFlag extends StatelessWidget {
  const CountryFlag(this.country, {super.key, this.size = AppDimens.phoneFlag});

  final IsoCode country;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipOval(
      child: SvgPicture.asset(
        'packages/phone_input/assets/svg/${country.name.toLowerCase()}.svg',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    ),
  );
}

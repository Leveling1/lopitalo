import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lopitalo/app/lopitalo.dart';

void main() {
  LicenseRegistry.addLicense(_fontLicenses);
  runApp(const MyApp());
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final family in ['AtkinsonHyperlegibleNext', 'AtkinsonHyperlegibleMono']) {
    final license = await rootBundle.loadString('assets/fonts/OFL-$family.txt');
    yield LicenseEntryWithLineBreaks([family], license);
  }
}

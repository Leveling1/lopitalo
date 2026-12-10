import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lopitalo/app/lopitalo.dart';

void main() {
  // Les polices sont incluses dans assets/google_fonts/ : l'app ne doit
  // jamais les télécharger (elle fonctionne hors ligne).
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(_fontLicenses);
  runApp(const MyApp());
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final family in ['AtkinsonHyperlegibleNext', 'AtkinsonHyperlegibleMono']) {
    final license = await rootBundle.loadString('assets/google_fonts/OFL-$family.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], license);
  }
}

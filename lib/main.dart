import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/app/lopitalo.dart';
import 'package:lopitalo/core/bloc/bloc_observer.dart';
import 'package:lopitalo/core/di/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  await initDi();
  Bloc.observer = MyBlocObserver();
  runApp(const MyApp());
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final family in [
    'AtkinsonHyperlegibleNext',
    'AtkinsonHyperlegibleMono',
  ]) {
    final license = await rootBundle.loadString('assets/fonts/OFL-$family.txt');
    yield LicenseEntryWithLineBreaks([family], license);
  }
}

import 'package:lopitalo/features/sync/data/background/push_notifications.dart';
import 'package:lopitalo/features/sync/domain/usecases/run_backend_sync.dart';
import 'dart:async';
import 'package:lopitalo/features/sync/data/background/backend_sync_scheduler.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lopitalo/app/lopitalo.dart';
import 'package:lopitalo/core/bloc/bloc_observer.dart';
import 'package:lopitalo/core/di/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Jusqu'aux bords sur tous les Android (imposé à partir d'Android 15) :
  // la page passe sous l'heure et sous la navigation d'Android.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(_fontLicenses);
  await initDi();
  Bloc.observer = MyBlocObserver();
  runApp(const MyApp());
  unawaited(sl<PushNotifications>().start(sl<RunBackendSync>()));
  unawaited(sl<BackendSyncScheduler>().start());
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

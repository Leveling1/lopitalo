import 'package:timezone/data/latest_all.dart' as data;
import 'package:timezone/timezone.dart' as tz;

abstract final class DischargeCalendarZone {
  static bool _initialized = false;

  static tz.Location location(String name) {
    if (!_initialized) {
      data.initializeTimeZones();
      _initialized = true;
    }
    return tz.getLocation(name);
  }

  static tz.TZDateTime at(DateTime instant, String name) =>
      tz.TZDateTime.from(instant, location(name));
}

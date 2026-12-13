/// Formats d'affichage des données cliniques, en français.
abstract final class ClinicalFormat {
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// `14:05`
  static String time(DateTime d) {
    final l = d.toLocal();
    return '${_two(l.hour)}:${_two(l.minute)}';
  }

  /// `11/01`
  static String dayMonth(DateTime d) {
    final l = d.toLocal();
    return '${_two(l.day)}/${_two(l.month)}';
  }

  /// `15/01/2027`
  static String date(DateTime d) => '${dayMonth(d)}/${d.toLocal().year}';

  /// `15/01/2027 10:15`
  static String dateTime(DateTime d) => '${date(d)} ${time(d)}';

  /// « 14:05 » aujourd'hui, « hier 14:05 », sinon « 11/01 14:05 ».
  static String moment(DateTime d, DateTime now) {
    final days = calendarDays(d, now);
    if (days == 0) return time(d);
    if (days == 1) return 'hier ${time(d)}';
    return '${dayMonth(d)} ${time(d)}';
  }

  /// Jours de calendrier entre [from] et [to] (heure locale).
  static int calendarDays(DateTime from, DateTime to) {
    final a = from.toLocal();
    final b = to.toLocal();
    return DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }

  /// `4 h 10`, `25 min`, `3 j`
  static String duration(Duration d) {
    if (d.inDays >= 2) return '${d.inDays} j';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h ${_two(m)}';
  }

  /// `J+1` (jour de l'admission : `J0`).
  static String stayDay(DateTime admittedAt, DateTime now) {
    final days = calendarDays(admittedAt, now);
    return days <= 0 ? 'J0' : 'J+$days';
  }

  /// `34 ans`, `8 mois`, `12 j`.
  static String age(DateTime birth, DateTime now) {
    var years = now.year - birth.year;
    if (now.month < birth.month ||
        (now.month == birth.month && now.day < birth.day)) {
      years--;
    }
    if (years >= 2) return '$years ans';
    final months = (now.year - birth.year) * 12 + now.month - birth.month;
    if (months >= 1) return '$months mois';
    return '${now.difference(birth).inDays} j';
  }

  /// `38,6` (virgule décimale).
  static String number(num value, int decimals) =>
      value.toStringAsFixed(decimals).replaceAll('.', ',');

  /// `Mbuyi G.`
  static String shortName(String lastName, String firstName) =>
      firstName.isEmpty ? lastName : '$lastName ${firstName[0].toUpperCase()}.';

  /// `homme`, `femme`, ou vide.
  static String sex(String? code) => switch (code) {
    'M' => 'homme',
    'F' => 'femme',
    _ => '',
  };
}

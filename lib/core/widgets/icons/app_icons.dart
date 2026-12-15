/// Icônes de Lopitalo : SVG pleins dans `assets/icons/solid/`, et version en
/// contour (trait fin) dans `assets/icons/outline/` pour les onglets inactifs
/// de la navigation.
///
/// Chaque fichier est un seul chemin rempli, dans une grille de 24 : sa
/// couleur se change d'un coup, et il garde la même épaisseur à toutes les
/// tailles.
enum AppIcons {
  add('add', hasOutline: false),
  alert('alert', hasOutline: false),
  arrowLeft('arrow_left', hasOutline: false),
  arrowRight('arrow_right', hasOutline: false),
  bed('bed', hasOutline: true),
  bell('bell', hasOutline: true),
  calendar('calendar', hasOutline: false),
  chart('chart', hasOutline: false),
  check('check', hasOutline: false),
  checkCircle('check_circle', hasOutline: false),
  chevronDown('chevron_down', hasOutline: false),
  chevronLeft('chevron_left', hasOutline: false),
  chevronRight('chevron_right', hasOutline: false),
  clock('clock', hasOutline: false),
  close('close', hasOutline: false),
  cloud('cloud', hasOutline: false),
  copy('copy', hasOutline: false),
  delete('delete', hasOutline: false),
  document('document', hasOutline: false),
  download('download', hasOutline: false),
  drop('drop', hasOutline: false),
  edit('edit', hasOutline: false),
  export('export', hasOutline: false),
  eye('eye', hasOutline: false),
  eyeOff('eye_off', hasOutline: false),
  filter('filter', hasOutline: false),
  fingerprint('fingerprint', hasOutline: false),
  flag('flag', hasOutline: false),
  grid('grid', hasOutline: false),
  handover('handover', hasOutline: true),
  heart('heart', hasOutline: false),
  history('history', hasOutline: true),
  home('home', hasOutline: true),
  hospital('hospital', hasOutline: true),
  info('info', hasOutline: false),
  key('key', hasOutline: false),
  lab('lab', hasOutline: true),
  layers('layers', hasOutline: false),
  list('list', hasOutline: false),
  location('location', hasOutline: false),
  lock('lock', hasOutline: false),
  logout('logout', hasOutline: false),
  mail('mail', hasOutline: false),
  moreVertical('more_vertical', hasOutline: false),
  phone('phone', hasOutline: false),
  printer('printer', hasOutline: false),
  pulse('pulse', hasOutline: false),
  qrCode('qr_code', hasOutline: false),
  search('search', hasOutline: false),
  settings('settings', hasOutline: true),
  share('share', hasOutline: false),
  shield('shield', hasOutline: false),
  snooze('snooze', hasOutline: false),
  sync('sync', hasOutline: true),
  target('target', hasOutline: false),
  thermometer('thermometer', hasOutline: false),
  timer('timer', hasOutline: false),
  transfer('transfer', hasOutline: false),
  user('user', hasOutline: true),
  users('users', hasOutline: true),
  vitalSigns('vital_signs', hasOutline: false),
  wifi('wifi', hasOutline: false),
  wifiOff('wifi_off', hasOutline: false);

  const AppIcons(this.fileName, {required this.hasOutline});

  /// Nom du fichier, sans extension.
  final String fileName;

  /// Vrai si une version en contour existe (onglets de navigation).
  final bool hasOutline;

  String get solidAsset => 'assets/icons/solid/$fileName.svg';

  String get outlineAsset =>
      hasOutline ? 'assets/icons/outline/$fileName.svg' : solidAsset;
}

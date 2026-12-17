/// Nom affiché d'un système (`devices.platform`).
String devicePlatformName(String? platform) => switch (platform) {
  'android' => 'Téléphone Android',
  'ios' => 'iPhone ou iPad',
  'web' => 'Navigateur web',
  'windows' => 'Ordinateur Windows',
  'macos' => 'Ordinateur Mac',
  'linux' => 'Ordinateur Linux',
  _ => 'Appareil',
};

enum SecurityAdviceTopic {
  account,
  password,
  session,
  roles,
  history,
  screen,
  offline,
  lost,
}

/// Animation qui accompagne une explication.
enum SecurityDemo { none, wrongPassword, screenshot, offline }

/// Une protection expliquée au personnel, en mots simples.
///
/// Aucun détail technique ici (méthode de protection, clés…) : seulement ce
/// qui touche la personne et ce qu'elle doit faire. À tenir d'accord avec
/// `docs/securite.md`.
class SecurityAdvice {
  const SecurityAdvice({
    required this.topic,
    required this.title,
    required this.text,
    required this.gesture,
    this.demo = SecurityDemo.none,
  });

  final SecurityAdviceTopic topic;
  final String title;

  /// Ce que fait l'application.
  final String text;

  /// Ce que la personne doit faire.
  final String gesture;
  final SecurityDemo demo;

  static const intro =
      'Vos patients vous confient leur santé. Voici comment Lopitalo protège '
      'leurs informations et les vôtres, et ce que vous pouvez faire.';

  static const List<SecurityAdvice> all = [
    SecurityAdvice(
      topic: SecurityAdviceTopic.account,
      title: 'Votre compte est personnel',
      text:
          'Un téléphone sert à une seule personne. Tout ce qui est fait avec '
          'votre compte est enregistré à votre nom.',
      gesture: 'Ne prêtez pas votre compte, même à un collègue.',
    ),
    SecurityAdvice(
      topic: SecurityAdviceTopic.password,
      title: 'Vous seul connaissez votre mot de passe',
      text:
          'Personne ne peut le lire, pas même l’administration. Après trop '
          'd’erreurs, les informations de ce téléphone sont effacées.',
      gesture:
          'Mot de passe oublié ? Demandez un nouveau code à l’administration '
          'avant d’épuiser vos essais.',
      demo: SecurityDemo.wrongPassword,
    ),
    SecurityAdvice(
      topic: SecurityAdviceTopic.session,
      title: 'Vous restez connecté',
      text:
          'Vous pouvez quitter l’application et y revenir sans retaper votre '
          'mot de passe. Le verrou de votre téléphone est donc important.',
      gesture:
          'Gardez un code, un schéma ou une empreinte sur votre téléphone.',
    ),
    SecurityAdvice(
      topic: SecurityAdviceTopic.roles,
      title: 'Chacun voit ce qui concerne son travail',
      text:
          'L’administration choisit votre rôle et vos services. Les écrans et '
          'les boutons s’adaptent à ce que vous avez le droit de faire.',
      gesture: 'Il vous manque un accès ? Parlez-en à l’administration.',
    ),
    SecurityAdvice(
      topic: SecurityAdviceTopic.history,
      title: 'Les actions laissent une trace',
      text:
          'L’application garde qui a modifié une information et qui a ouvert '
          'un dossier. Personne ne peut effacer cet historique depuis '
          'l’application.',
      gesture: 'Ouvrez seulement les dossiers utiles à votre travail.',
    ),
    SecurityAdvice(
      topic: SecurityAdviceTopic.screen,
      title: 'L’écran est à l’abri des captures',
      text:
          'Les captures et les enregistrements d’écran sont bloqués sur le '
          'téléphone, pour que les dossiers ne finissent pas dans vos photos.',
      gesture:
          'Ne photographiez pas l’écran et évitez les regards autour de vous.',
      demo: SecurityDemo.screenshot,
    ),
    SecurityAdvice(
      topic: SecurityAdviceTopic.offline,
      title: 'Sans Internet, vous continuez à travailler',
      text:
          'Ce que vous écrivez est gardé sur le téléphone, puis envoyé dès '
          'que la connexion revient. Vos collègues le reçoivent ensuite.',
      gesture:
          'Connectez-vous à Internet aussi souvent que possible : ce qui '
          'n’est pas encore envoyé n’existe que sur votre téléphone.',
      demo: SecurityDemo.offline,
    ),
    SecurityAdvice(
      topic: SecurityAdviceTopic.lost,
      title: 'Téléphone perdu ou volé',
      text:
          'L’administration peut suspendre votre compte. Le téléphone perdu '
          'se ferme dès qu’il reçoit cette information.',
      gesture: 'Prévenez l’administration tout de suite, même en cas de doute.',
    ),
  ];
}

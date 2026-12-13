import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let shield = ScreenShield()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WorkmanagerPlugin.registerLaunchHandlers()
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    WorkmanagerPlugin.registerPeriodicTask(withIdentifier: "com.lopitalo.backend-sync")
    WorkmanagerPlugin.registerBGProcessingTask(withIdentifier: "com.lopitalo.backend-sync.pending")
    UNUserNotificationCenter.current().delegate = self
    shield.start()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

/// Protège l'écran des données de santé (docs/securite.md §7.5).
///
/// iOS ne permet pas d'interdire une capture. On affiche donc l'application
/// dans la couche protégée du système (celle des champs de mot de passe) : la
/// capture donne un écran vide. C'est une astuce non officielle, à vérifier à
/// chaque nouvelle version d'iOS. En plus, l'écran est masqué pendant un
/// enregistrement ou un partage d'écran, et dans le sélecteur d'applications.
final class ScreenShield {
  private var protectedWindow: UIWindow?
  private var cover: UIView?

  func start() {
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(didActivate),
      name: UIScene.didActivateNotification, object: nil)
    center.addObserver(
      self, selector: #selector(willDeactivate),
      name: UIScene.willDeactivateNotification, object: nil)
    center.addObserver(
      self, selector: #selector(captureChanged),
      name: UIScreen.capturedDidChangeNotification, object: nil)
  }

  private var window: UIWindow? {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow } ?? UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first
  }

  @objc private func didActivate() {
    if protectedWindow == nil, let window = window {
      protect(window)
    }
    if isCaptured { showCover() } else { hideCover() }
  }

  @objc private func willDeactivate() {
    showCover()
  }

  @objc private func captureChanged() {
    if isCaptured { showCover() } else { hideCover() }
  }

  private var isCaptured: Bool {
    guard let screen = window?.windowScene?.screen else { return false }
    return screen.isCaptured
  }

  private func protect(_ window: UIWindow) {
    let field = UITextField()
    field.isSecureTextEntry = true
    field.isUserInteractionEnabled = false
    window.addSubview(field)
    field.translatesAutoresizingMaskIntoConstraints = false
    // La couche protégée doit partager l'origine et la taille de la fenêtre.
    // Un champ de taille nulle centré décale tout le rendu d'un demi-écran.
    NSLayoutConstraint.activate([
      field.leadingAnchor.constraint(equalTo: window.leadingAnchor),
      field.trailingAnchor.constraint(equalTo: window.trailingAnchor),
      field.topAnchor.constraint(equalTo: window.topAnchor),
      field.bottomAnchor.constraint(equalTo: window.bottomAnchor),
    ])
    window.layoutIfNeeded()
    guard let superlayer = window.layer.superlayer,
      let secure = field.layer.sublayers?.last
    else { return }
    superlayer.addSublayer(field.layer)
    secure.addSublayer(window.layer)
    protectedWindow = window
  }

  private func showCover() {
    guard cover == nil, let window = window else { return }
    let view = UIView(frame: window.bounds)
    view.backgroundColor = .systemBackground
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(view)
    cover = view
  }

  private func hideCover() {
    cover?.removeFromSuperview()
    cover = nil
  }
}

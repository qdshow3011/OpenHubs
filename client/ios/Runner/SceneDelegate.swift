import Flutter
import UIKit

/// UIScene lifecycle entry point.
///
/// Flutter 3.41+ defaults to the UIScene lifecycle, but this project's
/// AppDelegate predates it and was never migrated: the engine built its
/// window for a scene that never connected, so the app presented a
/// black screen with a live process (builds 2026110401-0407). The
/// storyboard implicit engine also never rendered Dart on device
/// (0408-0410 white screen). Creating the engine programmatically here
/// and mounting FlutterViewController(engine:) as the scene window root
/// is the verified fix (0411 green diagnostic page on device).
///
/// Subclassing FlutterSceneDelegate forwards scene lifecycle events
/// to plugins (plan7 item 10); the engine registers with the scene
/// when its FlutterView moves into the window. The engine must run
/// before FlutterViewController(engine:) is created: its initializer
/// dereferences the shell's platform view, which only run() creates
/// (mount-then-run crashed build 2026110438 on launch).
class SceneDelegate: FlutterSceneDelegate {
    private var engine: FlutterEngine?
    private var coreChannel: CoreChannel?

    override func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        super.scene(scene, willConnectTo: session, options: connectionOptions)
        guard let windowScene = scene as? UIWindowScene else { return }
        guard engine == nil else { return }

        let flutterEngine = FlutterEngine(name: "main")
        flutterEngine.run()
        GeneratedPluginRegistrant.register(with: flutterEngine)
        coreChannel = CoreChannel(messenger: flutterEngine.binaryMessenger)
        engine = flutterEngine

        let flutterViewController = FlutterViewController(
            engine: flutterEngine,
            nibName: nil,
            bundle: nil
        )

        let sceneWindow = UIWindow(windowScene: windowScene)
        // Never present a black window while the first frame is on its
        // way; match the launch screen's system background.
        sceneWindow.backgroundColor = .systemBackground
        sceneWindow.rootViewController = flutterViewController
        sceneWindow.makeKeyAndVisible()
        window = sceneWindow

        for context in connectionOptions.urlContexts {
            coreChannel?.handleLink(context.url)
        }
    }

    override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        super.scene(scene, openURLContexts: URLContexts)
        for context in URLContexts {
            coreChannel?.handleLink(context.url)
        }
    }
}

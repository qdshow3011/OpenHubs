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
/// Crash fix (build 2026110438 crashed on iOS 27.3, which was fine on
/// 2026110437): plan7 item 10 changed three never-device-verified
/// things at once for the iOS 27.2.1 black screen -- subclassing
/// FlutterSceneDelegate with super forwarding, running the engine only
/// after the window was mounted, and dropping FLTEnableImpeller=false
/// (Impeller had never run on device; every known-good build used
/// Skia). Subclassing also makes the engine's scene-connect handling
/// find a FlutterPluginSceneLifeCycleDelegate via the scene delegate,
/// so plugins start receiving scene lifecycle/deep-link events they
/// never received in any working build. All three are reverted here
/// and in Info.plist, restoring the exact 2026110437 startup sequence
/// on iOS 27.3 and every other version.
///
/// Build 2026110452 crashed on launch on iOS 27.2.1 (fine on 27.3):
/// the retained item-10 idea had been isolated to 27.2.x by a runtime
/// version check -- mounting the window before running the engine --
/// but FlutterViewController(engine:) and plugin registration still
/// happened before run(), violating FlutterEngine's contract that
/// run() must precede setViewController: (which the VC initializer
/// calls). That deferred-run path is now removed for every version;
/// 27.2.x uses the same device-verified run-first sequence as 27.3.
/// The systemBackground window colour and the duplicate-connect guard
/// are inert on the normal single-scene path.
class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var engine: FlutterEngine?
    private var coreChannel: CoreChannel?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        guard engine == nil else { return }

        // Run-first on every iOS version (device-verified sequence
        // from build 2026110437): run() must precede plugin
        // registration and FlutterViewController creation.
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

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        for context in URLContexts {
            coreChannel?.handleLink(context.url)
        }
    }
}


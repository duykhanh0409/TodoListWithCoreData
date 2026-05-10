import UIKit

// MARK: - SceneDelegate
// 💡 Interview: SceneDelegate quản lý UIWindowScene lifecycle
//    Đây là nơi ta tạo UIWindow và set rootViewController

final class SceneDelegate: NSObject, UIWindowSceneDelegate {

    var window: UIWindow?
    var appCoordinator: AppCoordinator?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        self.window = window

        // Inject CoreDataStack vào Coordinator (testable)
        let coordinator = AppCoordinator(
            window: window,
            coreDataStack: CoreDataStack.shared
        )
        self.appCoordinator = coordinator
        coordinator.start()

        window.makeKeyAndVisible()
    }
}

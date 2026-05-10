import UIKit

// MARK: - AppDelegate
// Dùng @UIApplicationDelegateAdaptor để bridge từ SwiftUI sang UIKit
// configurationForConnecting trả về SceneDelegate để handle UIWindow

final class AppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // Pre-warm CoreData stack khi app launch
        _ = CoreDataStack.shared
        return true
    }

    // 💡 Interview: Hàm này chọn SceneDelegate nào handle UIWindowScene
    //    Cho phép ta override UIKit window thay vì để SwiftUI tự quản lý
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

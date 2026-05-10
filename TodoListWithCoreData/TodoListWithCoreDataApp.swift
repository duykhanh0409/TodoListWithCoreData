import SwiftUI

// MARK: - App Entry Point
// 💡 @UIApplicationDelegateAdaptor: Bridge từ SwiftUI @main sang UIKit AppDelegate
//    AppDelegate sẽ return SceneDelegate → SceneDelegate tạo UIWindow thật sự
//    SwiftUI WindowGroup bên dưới bị override hoàn toàn

@main
struct TodoListWithCoreDataApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // SwiftUI scene này bị override bởi SceneDelegate
        // Ta giữ lại để compiler không complain
        WindowGroup { Color.clear.ignoresSafeArea() }
    }
}

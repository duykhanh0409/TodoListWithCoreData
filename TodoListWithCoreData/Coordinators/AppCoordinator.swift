import UIKit

// MARK: - AppCoordinator
// 💡 Coordinator pattern: tách navigation logic ra khỏi ViewController

final class AppCoordinator {

    private let window: UIWindow
    private let coreDataStack: CoreDataStack
    private(set) var tabBarController: UITabBarController?

    init(window: UIWindow, coreDataStack: CoreDataStack) {
        self.window = window
        self.coreDataStack = coreDataStack
    }

    func start() {
        let tabBar = UITabBarController()
        tabBar.viewControllers = [
            makeAllTodosTab(),
            makeFilteredTodosTab(),
            makeSearchTab(),           // Phase 6: Search
            makeDevToolsTab()          // Phase 5: Dev Tools
        ]
        self.tabBarController = tabBar
        window.rootViewController = tabBar
    }

    // MARK: - Tab 1: Projects (ProjectListViewController)

    private func makeAllTodosTab() -> UINavigationController {
        let vm = ProjectListViewModel(context: coreDataStack.viewContext)
        vm.coordinator = self
        let vc = ProjectListViewController(viewModel: vm)
        vc.tabBarItem = UITabBarItem(
            title: "Projects",
            image: UIImage(systemName: "folder"),
            selectedImage: UIImage(systemName: "folder.fill")
        )
        let nav = UINavigationController(rootViewController: vc)
        nav.navigationBar.prefersLargeTitles = true
        return nav
    }

    // MARK: - Tab 2: Filtered Todo List (với filter segment All/Active/Completed)

    private func makeFilteredTodosTab() -> UINavigationController {
        let vm = TodoListViewModel(context: coreDataStack.viewContext)
        vm.coordinator = self
        let vc = TodoListViewController(viewModel: vm)
        vc.tabBarItem = UITabBarItem(
            title: "Filter View",
            image: UIImage(systemName: "line.3.horizontal.decrease.circle"),
            selectedImage: UIImage(systemName: "line.3.horizontal.decrease.circle.fill")
        )
        let nav = UINavigationController(rootViewController: vc)
        nav.navigationBar.prefersLargeTitles = true
        return nav
    }

    // MARK: - Tab 3: Search (Phase 6)

    private func makeSearchTab() -> UINavigationController {
        let vm = SearchViewModel(context: coreDataStack.viewContext)
        let vc = SearchViewController(viewModel: vm)
        vc.tabBarItem = UITabBarItem(
            title: "Search",
            image: UIImage(systemName: "magnifyingglass"),
            selectedImage: UIImage(systemName: "magnifyingglass")
        )
        let nav = UINavigationController(rootViewController: vc)
        nav.navigationBar.prefersLargeTitles = true
        return nav
    }

    // MARK: - Tab 4: Dev Tools (Phase 5)

    private func makeDevToolsTab() -> UINavigationController {
        let vm = TodoListViewModel(context: coreDataStack.viewContext)
        let vc = DevToolsViewController(viewModel: vm)
        vc.tabBarItem = UITabBarItem(
            title: "Dev Tools",
            image: UIImage(systemName: "wrench.and.screwdriver"),
            selectedImage: UIImage(systemName: "wrench.and.screwdriver.fill")
        )
        let nav = UINavigationController(rootViewController: vc)
        nav.navigationBar.prefersLargeTitles = true
        return nav
    }

    // MARK: - Navigation Actions

    func showAddTodo() {
        // Phase 3: Sử dụng Child Context edit screen
        let formVM = TodoFormViewModel(parentContext: coreDataStack.viewContext)
        let formVC = TodoFormViewController(viewModel: formVM)
        let nav = UINavigationController(rootViewController: formVC)
        tabBarController?.present(nav, animated: true)
    }
}


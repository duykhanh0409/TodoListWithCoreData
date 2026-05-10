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
            makeFilteredTodosTab()
        ]
        self.tabBarController = tabBar
        window.rootViewController = tabBar
    }

    // MARK: - Tab 1: All Todos (ProjectListViewController)
    // Phase 2+: Sẽ đổi thành danh sách Projects thật sự

    private func makeAllTodosTab() -> UINavigationController {
        let vm = ProjectListViewModel(context: coreDataStack.viewContext)
        vm.coordinator = self
        let vc = ProjectListViewController(viewModel: vm)
        vc.tabBarItem = UITabBarItem(
            title: "All Todos",
            image: UIImage(systemName: "list.bullet"),
            selectedImage: UIImage(systemName: "list.bullet.rectangle.fill")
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

    // MARK: - Navigation Actions

    func showAddTodo() {
        let alert = UIAlertController(title: "New Todo", message: nil, preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = "Enter task title..."
            field.autocapitalizationType = .sentences
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Add", style: .default) { [weak self] _ in
            guard let title = alert.textFields?.first?.text,
                  !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
            // Find active TodoListViewController to add
            let topNav = self?.tabBarController?.selectedViewController as? UINavigationController
            if let todoVC = topNav?.topViewController as? TodoListViewController {
                todoVC.viewModel.addTodo(title: title.trimmingCharacters(in: .whitespaces))
            }
        })
        tabBarController?.present(alert, animated: true)
    }
}

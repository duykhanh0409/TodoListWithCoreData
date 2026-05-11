import UIKit
import SnapKit
import CoreData

// MARK: - DevToolsViewController
// 💡 Phase 5: Dev Tools screen để demo Batch Operations
//    Đây là màn hình học tập — trong production thường ẩn sau feature flag

final class DevToolsViewController: UIViewController {

    // MARK: - Dependencies
    private let viewModel: TodoListViewModel

    // MARK: - UI

    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tv.dataSource = self
        tv.delegate = self
        return tv
    }()

    private lazy var statusLabel: UILabel = {
        let label = UILabel()
        label.text = "Ready"
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 14)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private lazy var activityIndicator = UIActivityIndicatorView(style: .medium)

    // MARK: - Data Source

    // Mỗi section là 1 nhóm batch operation
    private let sections: [(title: String, items: [(title: String, subtitle: String, action: String)])] = [
        (
            title: "📥 Batch Insert",
            items: [
                ("Import 100 Todos", "NSBatchInsertRequest — không tạo NSManagedObject", "import100"),
                ("Import 500 Todos", "NSBatchInsertRequest — benchmark performance", "import500"),
            ]
        ),
        (
            title: "✏️ Batch Update",
            items: [
                ("Mark All Done", "NSBatchUpdateRequest — 1 SQL UPDATE statement", "markAllDone"),
                ("Reset All To Active", "NSBatchUpdateRequest với predicate khác", "resetAll"),
            ]
        ),
        (
            title: "🗑️ Batch Delete",
            items: [
                ("Delete All Completed", "NSBatchDeleteRequest + mergeChanges", "deleteCompleted"),
                ("🔴 Nuke All Todos", "Xóa TOÀN BỘ todos — không rollback được", "nukeAll"),
            ]
        ),
        (
            title: "🔍 Debug",
            items: [
                ("Show DB Path", "In đường dẫn file SQLite ra console", "showPath"),
                ("Show Record Count", "Đếm tổng số todos trong DB", "showCount"),
            ]
        )
    ]

    // MARK: - Init

    init(viewModel: TodoListViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    // MARK: - Setup

    private func setupUI() {
        title = "Dev Tools"
        view.backgroundColor = .systemGroupedBackground

        view.addSubview(tableView)
        view.addSubview(statusLabel)
        view.addSubview(activityIndicator)

        tableView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalTo(statusLabel.snp.top).offset(-8)
        }

        statusLabel.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(16)
            make.bottom.equalTo(view.safeAreaLayoutGuide).inset(16)
        }

        activityIndicator.snp.makeConstraints { make in
            make.center.equalTo(statusLabel)
        }
    }

    // MARK: - Action Dispatch

    private func handleAction(_ actionID: String) {
        switch actionID {

        // MARK: Batch Insert
        case "import100":
            runImport(count: 100)

        case "import500":
            runImport(count: 500)

        // MARK: Batch Update
        case "markAllDone":
            setStatus("⏳ Marking all as done...")
            viewModel.markAllDone()
            setStatus("✅ All todos marked as done")

        case "resetAll":
            // 💡 Interview: NSBatchUpdateRequest có thể update bất kỳ field nào
            let request = NSBatchUpdateRequest(entityName: "TodoItem")
            request.propertiesToUpdate = ["isCompleted": false]
            request.resultType = .updatedObjectIDsResultType
            do {
                let result = try viewModel.context.execute(request) as? NSBatchUpdateResult
                let ids = result?.result as? [NSManagedObjectID] ?? []
                NSManagedObjectContext.mergeChanges(
                    fromRemoteContextSave: [NSUpdatedObjectsKey: ids],
                    into: [viewModel.context]
                )
                setStatus("✅ Reset \(ids.count) todos to active")
            } catch {
                setStatus("❌ Error: \(error.localizedDescription)")
            }

        // MARK: Batch Delete
        case "deleteCompleted":
            setStatus("⏳ Deleting completed...")
            viewModel.deleteAllCompleted()
            setStatus("✅ Deleted all completed todos")

        case "nukeAll":
            confirmNuke()

        // MARK: Debug
        case "showPath":
            // 💡 Interview: Lấy đường dẫn SQLite để mở bằng DB Browser
            let url = NSPersistentContainer.defaultDirectoryURL()
            print("📂 DB Path: \(url.path)")
            setStatus("📂 \(url.path)")

        case "showCount":
            countRecords()

        default:
            break
        }
    }

    // MARK: - Helpers

    private func runImport(count: Int) {
        setStatus("⏳ Importing \(count) todos...")
        activityIndicator.startAnimating()
        statusLabel.isHidden = true

        let start = Date()
        viewModel.importSampleTodos(count: count) { [weak self] imported in
            let elapsed = String(format: "%.2f", Date().timeIntervalSince(start))
            self?.activityIndicator.stopAnimating()
            self?.statusLabel.isHidden = false
            self?.setStatus("✅ Imported \(imported) todos in \(elapsed)s\n💡 NSBatchInsertRequest: ~1 SQL INSERT statement")
        }
    }

    private func countRecords() {
        let request: NSFetchRequest<TodoItem> = TodoItem.fetchRequest()
        do {
            let count = try viewModel.context.count(for: request)
            let completedReq: NSFetchRequest<TodoItem> = TodoItem.fetchRequest()
            completedReq.predicate = NSPredicate(format: "isCompleted == true")
            let completedCount = try viewModel.context.count(for: completedReq)
            setStatus("📊 Total: \(count) todos\n✅ Completed: \(completedCount)\n⏳ Active: \(count - completedCount)")
        } catch {
            setStatus("❌ Count error: \(error.localizedDescription)")
        }
    }

    private func confirmNuke() {
        let alert = UIAlertController(
            title: "🔴 Nuke All Todos",
            message: "Xóa TOÀN BỘ todos. Không thể undo. Tiếp tục?",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "DELETE ALL", style: .destructive) { [weak self] _ in
            guard let self else { return }
            let request: NSFetchRequest<NSFetchRequestResult> = TodoItem.fetchRequest()
            let batchDelete = NSBatchDeleteRequest(fetchRequest: request)
            batchDelete.resultType = .resultTypeObjectIDs
            do {
                let result = try self.viewModel.context.execute(batchDelete) as? NSBatchDeleteResult
                let ids = result?.result as? [NSManagedObjectID] ?? []
                NSManagedObjectContext.mergeChanges(
                    fromRemoteContextSave: [NSDeletedObjectsKey: ids],
                    into: [self.viewModel.context]
                )
                self.setStatus("💥 Nuked \(ids.count) todos")
            } catch {
                self.setStatus("❌ Nuke error: \(error.localizedDescription)")
            }
        })
        present(alert, animated: true)
    }

    private func setStatus(_ text: String) {
        statusLabel.text = text
    }
}

// MARK: - UITableViewDataSource

extension DevToolsViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].items.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].title
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let item = sections[indexPath.section].items[indexPath.row]

        var config = cell.defaultContentConfiguration()
        config.text = item.title
        config.secondaryText = item.subtitle
        config.secondaryTextProperties.color = .secondaryLabel
        config.secondaryTextProperties.font = .systemFont(ofSize: 12)

        // Highlight destructive actions
        if item.action == "nukeAll" {
            config.textProperties.color = .systemRed
        }

        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        return cell
    }
}

// MARK: - UITableViewDelegate

extension DevToolsViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = sections[indexPath.section].items[indexPath.row]
        handleAction(item.action)
    }
}

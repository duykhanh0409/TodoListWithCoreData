import UIKit
import SnapKit
import CoreData

// MARK: - ProjectListViewController
// Phase 1: Danh sách tất cả todos, group theo isCompleted
// Phase 2+: Sẽ update thành danh sách Projects sau khi có Relationship

final class ProjectListViewController: UIViewController {

    // MARK: - Properties
    private let viewModel: ProjectListViewModel
    private var frc: NSFetchedResultsController<TodoItem>!

    // MARK: - UI

    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.register(TodoSummaryCell.self, forCellReuseIdentifier: TodoSummaryCell.reuseID)
        tv.rowHeight = UITableView.automaticDimension
        tv.estimatedRowHeight = 64
        return tv
    }()

    private lazy var addButton = UIBarButtonItem(
        barButtonSystemItem: .add,
        target: self,
        action: #selector(didTapAdd)
    )

    private lazy var emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "No todos yet.\nTap + to get started!"
        label.textAlignment = .center
        label.numberOfLines = 2
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 16)
        return label
    }()

    // MARK: - Init

    init(viewModel: ProjectListViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupFRC()
    }

    // MARK: - Setup

    private func setupUI() {
        title = "All Todos"
        navigationItem.rightBarButtonItem = addButton
        view.backgroundColor = .systemGroupedBackground

        view.addSubview(tableView)
        view.addSubview(emptyStateLabel)

        tableView.snp.makeConstraints { $0.edges.equalToSuperview() }
        emptyStateLabel.snp.makeConstraints { $0.center.equalToSuperview() }
    }

    private func setupFRC() {
        frc = viewModel.makeFRC()
        frc.delegate = self
        tableView.delegate = self
        tableView.dataSource = self

        do {
            try frc.performFetch()
            updateEmptyState()
        } catch {
            print("❌ FRC error: \(error)")
        }
    }

    private func updateEmptyState() {
        let isEmpty = frc.fetchedObjects?.isEmpty ?? true
        emptyStateLabel.isHidden = !isEmpty
        tableView.isHidden = isEmpty
    }

    // MARK: - Actions

    @objc private func didTapAdd() {
        let alert = UIAlertController(title: "New Todo", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Task title..." }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Add", style: .default) { [weak self] _ in
            guard let title = alert.textFields?.first?.text,
                  !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
            self?.viewModel.addTodo(title: title.trimmingCharacters(in: .whitespaces))
        })
        present(alert, animated: true)
    }
}

// MARK: - UITableViewDataSource

extension ProjectListViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        frc.sections?.count ?? 0
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        frc.sections?[section].numberOfObjects ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: TodoSummaryCell.reuseID, for: indexPath
        ) as! TodoSummaryCell
        let item = frc.object(at: indexPath)
        cell.configure(with: item)

        let objectID = item.objectID
        cell.onToggle = { [weak self] in
            guard let self,
                  let obj = try? self.viewModel.context.existingObject(with: objectID) as? TodoItem
            else { return }
            self.viewModel.toggleCompletion(obj)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        let sectionName = frc.sections?[section].name
        return sectionName == "0" ? "Active" : "Completed"
    }
}

// MARK: - UITableViewDelegate

extension ProjectListViewController: UITableViewDelegate {

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let objectID = frc.object(at: indexPath).objectID
        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, done in
            guard let self,
                  let obj = try? self.viewModel.context.existingObject(with: objectID) as? TodoItem
            else { done(false); return }
            self.viewModel.delete(obj)
            done(true)
        }
        deleteAction.image = UIImage(systemName: "trash.fill")
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
}

// MARK: - NSFetchedResultsControllerDelegate

extension ProjectListViewController: NSFetchedResultsControllerDelegate {

    func controllerWillChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        tableView.beginUpdates()
    }

    // 💡 Handle SECTION changes (thêm/xóa section khi FRC group thay đổi)
    func controller(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>,
        didChange sectionInfo: NSFetchedResultsSectionInfo,
        atSectionIndex sectionIndex: Int,
        for type: NSFetchedResultsChangeType
    ) {
        switch type {
        case .insert: tableView.insertSections(IndexSet(integer: sectionIndex), with: .automatic)
        case .delete: tableView.deleteSections(IndexSet(integer: sectionIndex), with: .fade)
        default: break
        }
    }

    // Handle ROW changes
    func controller(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>,
        didChange anObject: Any,
        at indexPath: IndexPath?,
        for type: NSFetchedResultsChangeType,
        newIndexPath: IndexPath?
    ) {
        switch type {
        case .insert:  if let ip = newIndexPath { tableView.insertRows(at: [ip], with: .automatic) }
        case .delete:  if let ip = indexPath    { tableView.deleteRows(at: [ip], with: .fade) }
        case .update:  if let ip = indexPath    { tableView.reloadRows(at: [ip], with: .automatic) }
        case .move:
            if let from = indexPath, let to = newIndexPath { tableView.moveRow(at: from, to: to) }
        @unknown default: break
        }
    }

    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        tableView.endUpdates()
        updateEmptyState()
    }
}

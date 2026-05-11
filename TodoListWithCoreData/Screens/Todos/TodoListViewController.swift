import UIKit
import SnapKit
import CoreData

// MARK: - TodoListViewController
// 💡 NSFetchedResultsController là UIKit equivalent của SwiftUI's @FetchRequest
//    Nó observe context và tự gọi delegate methods khi data thay đổi

final class TodoListViewController: UIViewController {

    // MARK: - Properties

    let viewModel: TodoListViewModel
    private var frc: NSFetchedResultsController<TodoItem>!
    private var currentFilter: FilterOption = .all

    // MARK: - UI Components

    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.register(TodoCell.self, forCellReuseIdentifier: TodoCell.reuseID)
        tv.rowHeight = UITableView.automaticDimension
        tv.estimatedRowHeight = 60
        // 💡 delegate/dataSource KHÔNG set ở đây vì frc chưa được init
        //    UIKit có thể gọi numberOfSections ngay khi tableHeaderView được set
        //    → access frc! (nil) → crash
        return tv
    }()

    // Filter: All / Active / Completed
    private lazy var filterSegment: UISegmentedControl = {
        let items = FilterOption.allCases.map(\.title)
        let sc = UISegmentedControl(items: items)
        sc.selectedSegmentIndex = 0
        sc.addTarget(self, action: #selector(filterChanged), for: .valueChanged)
        return sc
    }()

    // Container để filterSegment luôn visible — độc lập với tableView
    private lazy var filterBar: UIView = {
        let v = UIView()
        v.backgroundColor = .systemGroupedBackground
        return v
    }()

    private lazy var addButton = UIBarButtonItem(
        barButtonSystemItem: .add,
        target: self,
        action: #selector(didTapAdd)
    )

    private lazy var moreButton: UIBarButtonItem = {
        let btn = UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle"),
                                  style: .plain,
                                  target: nil,
                                  action: nil)
        // 💡 .menu property works on iOS 14+ (safer than init(image:menu:) which is iOS 16+)
        btn.menu = makeBatchMenu()
        return btn
    }()

    private lazy var emptyStateView: UIView = {
        let container = UIView()

        let imageView = UIImageView(image: UIImage(systemName: "checkmark.circle"))
        imageView.tintColor = .systemGray3
        imageView.contentMode = .scaleAspectFit

        let label = UILabel()
        label.text = "No todos yet\nTap + to add one"
        label.textAlignment = .center
        label.numberOfLines = 2
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 15)

        let stack = UIStackView(arrangedSubviews: [imageView, label])
        stack.axis = .vertical
        stack.spacing = 12
        stack.alignment = .center

        container.addSubview(stack)
        stack.snp.makeConstraints { $0.center.equalToSuperview() }
        imageView.snp.makeConstraints { $0.size.equalTo(60) }
        return container
    }()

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
        setupFRC(filter: .all)
    }

    // MARK: - Setup

    private func setupUI() {
        title = "ProTodo ✅"
        view.backgroundColor = .systemGroupedBackground
        navigationItem.rightBarButtonItems = [addButton, moreButton]

        // filterBar luôn pinned phía trên — KHÔNG phụ thuộc vào tableView
        filterBar.addSubview(filterSegment)
        view.addSubview(filterBar)
        view.addSubview(tableView)
        view.addSubview(emptyStateView)

        filterBar.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(52)
        }

        filterSegment.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
            make.height.equalTo(36)
        }

        // tableView và emptyStateView bắt đầu từ dưới filterBar
        tableView.snp.makeConstraints { make in
            make.top.equalTo(filterBar.snp.bottom)
            make.leading.trailing.bottom.equalToSuperview()
        }
        emptyStateView.snp.makeConstraints { make in
            make.top.equalTo(filterBar.snp.bottom)
            make.leading.trailing.bottom.equalToSuperview()
        }
    }

    // MARK: - FRC Setup
    // 💡 Interview: Mỗi khi filter thay đổi, ta tạo FRC mới với predicate khác
    //    FRC cũ bị deallocate, delegate bị disconnect

    private func setupFRC(filter: FilterOption) {
        frc = viewModel.makeFRC(filter: filter)
        frc.delegate = self

        // ✅ Set delegate/dataSource SAU KHI frc đã sẵn sàng
        //    Đảm bảo numberOfSections/numberOfRows không bao giờ access frc == nil
        tableView.delegate = self
        tableView.dataSource = self

        do {
            try frc.performFetch()
            updateEmptyState()
            tableView.reloadData()
        } catch {
            print("❌ FRC performFetch error: \(error)")
        }
    }

    private func updateEmptyState() {
        let count = frc.fetchedObjects?.count ?? 0
        emptyStateView.isHidden = count > 0
        tableView.isHidden = count == 0
    }

    // MARK: - Batch Action Menu

    private func makeBatchMenu() -> UIMenu {
        let markAll = UIAction(
            title: "Mark All Done",
            image: UIImage(systemName: "checkmark.circle")
        ) { [weak self] _ in
            self?.confirmAction(title: "Mark All Done") {
                // Phase 4: NSBatchUpdateRequest — coming soon
                self?.viewModel.markAllDone()
            }
        }

        let deleteCompleted = UIAction(
            title: "Delete Completed",
            image: UIImage(systemName: "trash"),
            attributes: .destructive
        ) { [weak self] _ in
            self?.confirmAction(title: "Delete all completed todos?") {
                self?.viewModel.deleteAllCompleted()
            }
        }

        return UIMenu(children: [markAll, deleteCompleted])
    }

    private func confirmAction(title: String, action: @escaping () -> Void) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Confirm", style: .destructive) { _ in action() })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    // MARK: - Actions

    @objc private func didTapAdd() {
        viewModel.coordinator?.showAddTodo()
    }

    @objc private func filterChanged(_ sender: UISegmentedControl) {
        currentFilter = FilterOption(rawValue: sender.selectedSegmentIndex) ?? .all
        setupFRC(filter: currentFilter)
    }
}

// MARK: - UITableViewDataSource

extension TodoListViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        frc.sections?.count ?? 0
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        frc.sections?[section].numberOfObjects ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TodoCell.reuseID, for: indexPath) as! TodoCell
        let item = frc.object(at: indexPath)
        cell.configure(with: item)

        // Capture objectID (thread-safe) thay vì capture item trực tiếp
        let objectID = item.objectID
        cell.onToggle = { [weak self] in
            guard let self,
                  let obj = try? self.viewModel.context.existingObject(with: objectID) as? TodoItem
            else { return }
            self.viewModel.toggleCompletion(obj)
        }
        return cell
    }

    // 💡 Section header: "0" = Active, "1" = Completed (từ isCompleted Bool)
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard currentFilter == .all else { return nil }
        let sectionName = frc.sections?[section].name
        return sectionName == "0" ? "Active" : "Completed"
    }
}

// MARK: - UITableViewDelegate

extension TodoListViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = frc.object(at: indexPath)
        
        // Phase 3: Sử dụng Child Context edit screen
        let formVM = TodoFormViewModel(parentContext: viewModel.context, existingTodo: item)
        let formVC = TodoFormViewController(viewModel: formVM)
        let nav = UINavigationController(rootViewController: formVC)
        navigationController?.present(nav, animated: true)
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let item = frc.object(at: indexPath)
        let objectID = item.objectID

        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, done in
            guard let self,
                  let obj = try? self.viewModel.context.existingObject(with: objectID) as? TodoItem
            else { done(false); return }
            self.viewModel.delete(obj)
            done(true)
        }
        deleteAction.image = UIImage(systemName: "trash.fill")
        deleteAction.backgroundColor = .systemRed
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
}

// MARK: - NSFetchedResultsControllerDelegate
// 💡 Interview: FRC delegate methods = granular animated updates
//    beginUpdates/endUpdates batch các thay đổi lại → smooth animation

extension TodoListViewController: NSFetchedResultsControllerDelegate {

    func controllerWillChangeContent(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>
    ) {
        tableView.beginUpdates()
    }

    func controller(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>,
        didChange anObject: Any,
        at indexPath: IndexPath?,
        for type: NSFetchedResultsChangeType,
        newIndexPath: IndexPath?
    ) {
        switch type {
        case .insert:
            if let newIndexPath { tableView.insertRows(at: [newIndexPath], with: .automatic) }
        case .delete:
            if let indexPath { tableView.deleteRows(at: [indexPath], with: .fade) }
        case .update:
            if let indexPath { tableView.reloadRows(at: [indexPath], with: .automatic) }
        case .move:
            if let from = indexPath, let to = newIndexPath {
                tableView.moveRow(at: from, to: to)
            }
        @unknown default: break
        }
    }

    // 💡 Interview: ĐÂY LÀ METHOD HAY BỊ QUÊN NHẤT khi dùng sectionNameKeyPath!
    //    Khi add todo ĐẦU TIÊN → FRC tạo section "0" (Active) → PHẢI notify tableView
    //    Khi xóa todo CUỐI CÙNG trong section → FRC xóa section → PHẢI notify tableView
    //    Thiếu method này → crash: "invalid number of sections"
    func controller(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>,
        didChange sectionInfo: NSFetchedResultsSectionInfo,
        atSectionIndex sectionIndex: Int,
        for type: NSFetchedResultsChangeType
    ) {
        let indexSet = IndexSet(integer: sectionIndex)
        switch type {
        case .insert:
            tableView.insertSections(indexSet, with: .automatic)
        case .delete:
            tableView.deleteSections(indexSet, with: .fade)
        default:
            break
        }
    }

    func controllerDidChangeContent(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>
    ) {
        tableView.endUpdates()
        updateEmptyState()
    }
}

import UIKit
import SnapKit
import CoreData

// MARK: - SearchViewController
// 💡 Phase 6: UISearchController + NSFetchedResultsController + NSPredicate
//    Realtime search: mỗi khi text thay đổi → rebuild predicate → FRC performFetch

final class SearchViewController: UIViewController {

    // MARK: - Dependencies
    private let viewModel: SearchViewModel
    private var frc: NSFetchedResultsController<TodoItem>!

    // MARK: - UI: Search
    // 💡 UISearchController tự quản lý searchBar và hiển thị resultsController
    private lazy var searchController: UISearchController = {
        let sc = UISearchController(searchResultsController: nil)
        sc.searchResultsUpdater = self       // nhận callback khi text thay đổi
        sc.obscuresBackgroundDuringPresentation = false
        sc.searchBar.placeholder = "Search todos..."
        sc.searchBar.scopeButtonTitles = ["All", "Low", "Medium", "High"]
        sc.searchBar.delegate = self         // nhận scope bar changes
        return sc
    }()

    // MARK: - UI: Filter Chips (Tag + Overdue)
    private lazy var filterScrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.showsHorizontalScrollIndicator = false
        sv.contentInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        return sv
    }()

    private lazy var filterStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 8
        stack.alignment = .center
        return stack
    }()

    private lazy var overdueChip: UIButton = {
        makeChip(title: "🔴 Overdue", action: #selector(toggleOverdue))
    }()

    // MARK: - UI: TableView
    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.register(TodoCell.self, forCellReuseIdentifier: TodoCell.reuseID)
        tv.rowHeight = UITableView.automaticDimension
        tv.estimatedRowHeight = 60
        return tv
    }()

    private lazy var emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "No results found"
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 16)
        label.isHidden = true
        return label
    }()

    // MARK: - Init

    init(viewModel: SearchViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupFilterChips()
        setupFRC()
    }

    // MARK: - Setup

    private func setupUI() {
        title = "Search"
        view.backgroundColor = .systemGroupedBackground

        // 💡 navigationItem.searchController tích hợp search vào navigation bar
        //    Tự động hiển thị/ẩn khi scroll + animation chuẩn iOS
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false

        // Filter chips row
        filterScrollView.addSubview(filterStack)
        view.addSubview(filterScrollView)
        view.addSubview(tableView)
        view.addSubview(emptyLabel)

        filterScrollView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(48)
        }

        filterStack.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            make.height.equalTo(filterScrollView)
        }

        tableView.snp.makeConstraints { make in
            make.top.equalTo(filterScrollView.snp.bottom)
            make.leading.trailing.bottom.equalToSuperview()
        }

        emptyLabel.snp.makeConstraints { make in
            make.center.equalTo(tableView)
        }
    }

    private func setupFilterChips() {
        // Overdue chip — luôn có
        filterStack.addArrangedSubview(overdueChip)

        // Tag chips — dynamic từ CoreData
        let tags = viewModel.fetchAllTags()
        for tag in tags {
            let chip = makeChip(title: "🏷 \(tag.name)", action: #selector(tagChipTapped(_:)))
            chip.tag = tags.firstIndex(where: { $0.id == tag.id }) ?? 0
            // Lưu objectID vào accessibilityIdentifier để retrieve sau
            chip.accessibilityIdentifier = tag.objectID.uriRepresentation().absoluteString
            filterStack.addArrangedSubview(chip)
        }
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
            print("❌ Search FRC error: \(error)")
        }
    }

    // MARK: - Predicate Rebuild
    // 💡 Interview: Đây là hàm trung tâm — được gọi mỗi khi filter thay đổi
    //    Rebuild FRC với predicate mới thay vì reload thủ công

    private func applyFilters() {
        frc = viewModel.makeFRC()   // FRC mới với predicate mới
        frc.delegate = self
        tableView.delegate = self
        tableView.dataSource = self

        do {
            try frc.performFetch()
            tableView.reloadData()
            updateEmptyState()
        } catch {
            print("❌ FRC re-fetch error: \(error)")
        }
    }

    private func updateEmptyState() {
        let count = frc.fetchedObjects?.count ?? 0
        emptyLabel.isHidden = count > 0
        tableView.isHidden = count == 0
    }

    // MARK: - Chip Factory

    private func makeChip(title: String, action: Selector) -> UIButton {
        var config = UIButton.Configuration.tinted()
        config.title = title
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        config.baseForegroundColor = .systemBlue
        config.baseBackgroundColor = .systemBlue
        let btn = UIButton(configuration: config)
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    private func setChipSelected(_ button: UIButton, selected: Bool) {
        var config = button.configuration
        config?.baseBackgroundColor = selected ? .systemBlue : .systemGray5
        config?.baseForegroundColor = selected ? .white : .label
        button.configuration = config
    }

    // MARK: - Filter Actions

    @objc private func toggleOverdue() {
        viewModel.showOverdueOnly.toggle()
        setChipSelected(overdueChip, selected: viewModel.showOverdueOnly)
        applyFilters()
    }

    @objc private func tagChipTapped(_ sender: UIButton) {
        // Lấy tag từ objectID được lưu trong accessibilityIdentifier
        guard let uriString = sender.accessibilityIdentifier,
              let url = URL(string: uriString),
              let coordinator = viewModel.context.persistentStoreCoordinator,
              let objectID = coordinator.managedObjectID(forURIRepresentation: url),
              let tag = try? viewModel.context.existingObject(with: objectID) as? Tag
        else { return }

        // Toggle: nếu đang chọn tag này thì bỏ chọn
        if viewModel.selectedTag?.objectID == tag.objectID {
            viewModel.selectedTag = nil
            setChipSelected(sender, selected: false)
        } else {
            // Deselect tất cả tag chips trước
            filterStack.arrangedSubviews
                .compactMap { $0 as? UIButton }
                .filter { $0 != overdueChip }
                .forEach { setChipSelected($0, selected: false) }

            viewModel.selectedTag = tag
            setChipSelected(sender, selected: true)
        }
        applyFilters()
    }
}

// MARK: - UISearchResultsUpdating
// 💡 Được gọi REALTIME mỗi khi user gõ ký tự vào searchBar

extension SearchViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        viewModel.searchText = searchController.searchBar.text ?? ""
        applyFilters()
    }
}

// MARK: - UISearchBarDelegate (Scope Bar)
// 💡 scopeButtonTitles tạo ra bộ filter priority ngay dưới searchBar

extension SearchViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, selectedScopeButtonIndexDidChange selectedScope: Int) {
        switch selectedScope {
        case 0: viewModel.selectedPriority = nil     // All
        case 1: viewModel.selectedPriority = 1       // Low
        case 2: viewModel.selectedPriority = 2       // Medium
        case 3: viewModel.selectedPriority = 3       // High
        default: viewModel.selectedPriority = nil
        }
        applyFilters()
    }
}

// MARK: - UITableViewDataSource

extension SearchViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int {
        frc.sections?.count ?? 0
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        frc.sections?[section].numberOfObjects ?? 0
    }

    // 💡 sectionNameKeyPath = "project.name" → section name là tên Project
    //    Todos không có project → section name = "" → hiển thị "No Project"
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        let name = frc.sections?[section].name ?? ""
        return name.isEmpty ? "No Project" : name
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: TodoCell.reuseID, for: indexPath
        ) as! TodoCell

        let item = frc.object(at: indexPath)
        cell.configure(with: item)

        let objectID = item.objectID
        cell.onToggle = { [weak self] in
            guard let self,
                  let obj = try? self.viewModel.context.existingObject(with: objectID) as? TodoItem
            else { return }
            obj.isCompleted.toggle()
            try? self.viewModel.context.save()
        }
        return cell
    }
}

// MARK: - UITableViewDelegate

extension SearchViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

// MARK: - NSFetchedResultsControllerDelegate

extension SearchViewController: NSFetchedResultsControllerDelegate {

    func controllerWillChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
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
        case .insert:  if let ip = newIndexPath { tableView.insertRows(at: [ip], with: .automatic) }
        case .delete:  if let ip = indexPath    { tableView.deleteRows(at: [ip], with: .fade) }
        case .update:  if let ip = indexPath    { tableView.reloadRows(at: [ip], with: .automatic) }
        case .move:
            if let from = indexPath, let to = newIndexPath { tableView.moveRow(at: from, to: to) }
        @unknown default: break
        }
    }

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

    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        tableView.endUpdates()
        updateEmptyState()
    }
}

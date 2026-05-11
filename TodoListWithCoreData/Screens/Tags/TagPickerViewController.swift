import UIKit
import SnapKit
import CoreData

protocol TagPickerDelegate: AnyObject {
    func didSelectTags(_ tags: Set<Tag>)
}

final class TagPickerViewController: UIViewController {

    weak var delegate: TagPickerDelegate?
    private let context: NSManagedObjectContext
    private var frc: NSFetchedResultsController<Tag>!
    private var selectedTags: Set<Tag>

    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tv.allowsMultipleSelection = true
        return tv
    }()

    init(context: NSManagedObjectContext, selectedTags: Set<Tag>) {
        self.context = context
        self.selectedTags = selectedTags
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Select Tags"
        view.backgroundColor = .systemGroupedBackground

        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(didTapDone))

        view.addSubview(tableView)
        tableView.snp.makeConstraints { $0.edges.equalToSuperview() }

        setupFRC()
    }

    private func setupFRC() {
        let request = Tag.sortedFetchRequest()
        frc = NSFetchedResultsController(fetchRequest: request, managedObjectContext: context, sectionNameKeyPath: nil, cacheName: nil)
        frc.delegate = self
        tableView.delegate = self
        tableView.dataSource = self
        try? frc.performFetch()
        tableView.reloadData()
        
        // Select existing tags
        if let objects = frc.fetchedObjects {
            for (index, tag) in objects.enumerated() {
                if selectedTags.contains(tag) {
                    tableView.selectRow(at: IndexPath(row: index, section: 0), animated: false, scrollPosition: .none)
                }
            }
        }
    }

    @objc private func didTapDone() {
        delegate?.didSelectTags(selectedTags)
        navigationController?.popViewController(animated: true)
    }
}

extension TagPickerViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        frc.sections?[section].numberOfObjects ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let tag = frc.object(at: indexPath)
        cell.textLabel?.text = tag.name
        
        if selectedTags.contains(tag) {
            cell.accessoryType = .checkmark
        } else {
            cell.accessoryType = .none
        }
        
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let tag = frc.object(at: indexPath)
        selectedTags.insert(tag)
        tableView.reloadRows(at: [indexPath], with: .automatic)
    }
    
    func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
        let tag = frc.object(at: indexPath)
        selectedTags.remove(tag)
        tableView.reloadRows(at: [indexPath], with: .automatic)
    }
}

extension TagPickerViewController: NSFetchedResultsControllerDelegate {
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        tableView.reloadData()
    }
}

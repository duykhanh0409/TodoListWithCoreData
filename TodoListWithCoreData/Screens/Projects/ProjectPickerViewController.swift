import UIKit
import SnapKit
import CoreData

protocol ProjectPickerDelegate: AnyObject {
    func didSelectProject(_ project: Project?)
}

final class ProjectPickerViewController: UIViewController {

    weak var delegate: ProjectPickerDelegate?
    private let context: NSManagedObjectContext
    private var frc: NSFetchedResultsController<Project>!

    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        return tv
    }()

    init(context: NSManagedObjectContext) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Select Project"
        view.backgroundColor = .systemGroupedBackground

        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Clear", style: .plain, target: self, action: #selector(didTapClear))

        view.addSubview(tableView)
        tableView.snp.makeConstraints { $0.edges.equalToSuperview() }

        setupFRC()
    }

    private func setupFRC() {
        let request = Project.sortedFetchRequest()
        frc = NSFetchedResultsController(fetchRequest: request, managedObjectContext: context, sectionNameKeyPath: nil, cacheName: nil)
        frc.delegate = self
        tableView.delegate = self
        tableView.dataSource = self
        try? frc.performFetch()
        tableView.reloadData()
    }

    @objc private func didTapClear() {
        delegate?.didSelectProject(nil)
        navigationController?.popViewController(animated: true)
    }
}

extension ProjectPickerViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        frc.sections?[section].numberOfObjects ?? 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let project = frc.object(at: indexPath)
        cell.textLabel?.text = project.name
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let project = frc.object(at: indexPath)
        delegate?.didSelectProject(project)
        navigationController?.popViewController(animated: true)
    }
}

extension ProjectPickerViewController: NSFetchedResultsControllerDelegate {
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        tableView.reloadData()
    }
}

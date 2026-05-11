import UIKit
import SnapKit
import CoreData

protocol TodoFormViewControllerDelegate: AnyObject {
    func didPickProject() // Day 4
    func didPickTags() // Day 4
}

final class TodoFormViewController: UIViewController {

    private let viewModel: TodoFormViewModel

    // MARK: - UI Components

    private lazy var titleTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Enter task title"
        tf.borderStyle = .roundedRect
        tf.font = .systemFont(ofSize: 16)
        tf.addTarget(self, action: #selector(titleChanged), for: .editingChanged)
        return tf
    }()

    private lazy var prioritySegment: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["None", "Low", "Medium", "High"])
        sc.addTarget(self, action: #selector(priorityChanged), for: .valueChanged)
        return sc
    }()

    // Project Selection
    private lazy var projectButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.title = "Project"
        config.subtitle = "None"
        config.image = UIImage(systemName: "folder")
        config.imagePlacement = .leading
        config.imagePadding = 8
        let btn = UIButton(configuration: config)
        btn.contentHorizontalAlignment = .leading
        btn.addTarget(self, action: #selector(openProjectPicker), for: .touchUpInside)
        return btn
    }()

    // Tags Selection
    private lazy var tagsButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.title = "Tags"
        config.subtitle = "None"
        config.image = UIImage(systemName: "tag")
        config.imagePlacement = .leading
        config.imagePadding = 8
        let btn = UIButton(configuration: config)
        btn.contentHorizontalAlignment = .leading
        btn.addTarget(self, action: #selector(openTagPicker), for: .touchUpInside)
        return btn
    }()

    // MARK: - Init

    init(viewModel: TodoFormViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        bindData()
    }

    // MARK: - Setup

    private func setupUI() {
        title = "Edit Todo"
        view.backgroundColor = .systemBackground
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cancel", style: .plain, target: self, action: #selector(didTapCancel))
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .done, target: self, action: #selector(didTapSave))

        let stack = UIStackView(arrangedSubviews: [
            makeSectionLabel("Title"), titleTextField,
            makeSectionLabel("Priority"), prioritySegment,
            makeSectionLabel("Categorization"), projectButton, tagsButton,
            UIView() // spacer
        ])
        stack.axis = .vertical
        stack.spacing = 16
        stack.setCustomSpacing(24, after: titleTextField)
        stack.setCustomSpacing(24, after: prioritySegment)

        view.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(20)
            make.leading.trailing.equalToSuperview().inset(20)
            make.bottom.equalToSuperview()
        }
    }

    private func makeSectionLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = .secondaryLabel
        return label
    }

    private func bindData() {
        titleTextField.text = viewModel.draftTodo.title
        prioritySegment.selectedSegmentIndex = Int(viewModel.draftTodo.priority)
        
        projectButton.configuration?.subtitle = viewModel.projectName
        tagsButton.configuration?.subtitle = viewModel.tagCountText
    }

    // MARK: - Actions

    @objc private func titleChanged() {
        viewModel.updateTitle(titleTextField.text ?? "")
    }

    @objc private func priorityChanged() {
        viewModel.updatePriority(Int16(prioritySegment.selectedSegmentIndex))
    }

    @objc private func didTapCancel() {
        viewModel.cancel()
        dismiss(animated: true)
    }

    @objc private func didTapSave() {
        if viewModel.save() {
            dismiss(animated: true)
        } else {
            let alert = UIAlertController(title: "Error", message: "Title cannot be empty.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }
    
    @objc private func openProjectPicker() {
        // Mở màn hình chọn Project, pass parentContext để query
        let picker = ProjectPickerViewController(context: viewModel.parentContext)
        picker.delegate = self
        navigationController?.pushViewController(picker, animated: true)
    }
    
    @objc private func openTagPicker() {
        let picker = TagPickerViewController(context: viewModel.parentContext, selectedTags: viewModel.draftTodo.tags ?? [])
        picker.delegate = self
        navigationController?.pushViewController(picker, animated: true)
    }
}

// MARK: - Delegates

extension TodoFormViewController: ProjectPickerDelegate {
    func didSelectProject(_ project: Project?) {
        viewModel.updateProject(project)
        bindData()
    }
}

extension TodoFormViewController: TagPickerDelegate {
    func didSelectTags(_ tags: Set<Tag>) {
        // Phải cập nhật qua child context
        let tagsInChild = tags.compactMap { viewModel.childContext.object(with: $0.objectID) as? Tag }
        viewModel.draftTodo.tags = Set(tagsInChild)
        bindData()
    }
}

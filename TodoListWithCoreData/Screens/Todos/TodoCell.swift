import UIKit
import SnapKit

// MARK: - TodoCell

final class TodoCell: UITableViewCell {

    static let reuseID = "TodoCell"

    // Callback khi user tap checkbox
    var onToggle: (() -> Void)?

    // MARK: - UI

    private lazy var checkButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 22)
        let btn = UIButton(configuration: config)
        btn.addTarget(self, action: #selector(didTapCheck), for: .touchUpInside)
        return btn
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.numberOfLines = 2
        return label
    }()

    private lazy var timestampLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .tertiaryLabel
        return label
    }()

    private lazy var stackView: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [titleLabel, timestampLabel])
        stack.axis = .vertical
        stack.spacing = 2
        return stack
    }()

    // MARK: - Init

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Layout with SnapKit

    private func setupUI() {
        selectionStyle = .none
        contentView.addSubview(checkButton)
        contentView.addSubview(stackView)

        checkButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
            make.size.equalTo(32)
        }

        stackView.snp.makeConstraints { make in
            make.leading.equalTo(checkButton.snp.trailing).offset(12)
            make.trailing.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
        }
    }

    // MARK: - Configure

    func configure(with item: TodoItem) {
        // Format timestamp
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        timestampLabel.text = formatter
            .localizedString(for: item.createdAt, relativeTo: Date())

        // ✅ Pass item.title trực tiếp vào applyCompletedStyle
        //    KHÔNG đọC lại từ titleLabel.text vì sau khi set attributedText,
        //    titleLabel.text sẽ bị clear về nil bởi UIKit
        applyCompletedStyle(isCompleted: item.isCompleted, title: item.title)
    }

    private func applyCompletedStyle(isCompleted: Bool, title: String) {
        let iconName = isCompleted ? "checkmark.circle.fill" : "circle"
        let tint: UIColor = isCompleted ? .systemGreen : .systemGray3
        checkButton.setImage(UIImage(systemName: iconName), for: .normal)
        checkButton.tintColor = tint

        // Strikethrough effect
        let attrs: [NSAttributedString.Key: Any] = isCompleted
            ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue,
               .foregroundColor: UIColor.tertiaryLabel]
            : [.foregroundColor: UIColor.label]

        // ✅ Dùng title từ parameter — KHÔNG đọc titleLabel.text
        titleLabel.attributedText = NSAttributedString(string: title, attributes: attrs)
    }

    // ✅ Reset cell về trạng thái sạch khi được reuse
    //    Nếu không có hàm này, cell cũ có thể hiển thị strikethrough sai cho item mới
    override func prepareForReuse() {
        super.prepareForReuse()
        titleLabel.attributedText = nil
        titleLabel.text = nil
        timestampLabel.text = nil
        checkButton.setImage(UIImage(systemName: "circle"), for: .normal)
        checkButton.tintColor = .systemGray3
        onToggle = nil
    }

    // MARK: - Action

    @objc private func didTapCheck() {
        onToggle?()
    }
}

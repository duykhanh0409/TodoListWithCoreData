import UIKit
import SnapKit

// MARK: - TodoSummaryCell
// Dùng ở ProjectListViewController — hiển thị summary của từng todo

final class TodoSummaryCell: UITableViewCell {

    static let reuseID = "TodoSummaryCell"

    var onToggle: (() -> Void)?

    // MARK: - UI

    private lazy var checkButton: UIButton = {
        var config = UIButton.Configuration.plain()
        let btn = UIButton(configuration: config)
        btn.addTarget(self, action: #selector(didTapCheck), for: .touchUpInside)
        return btn
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.numberOfLines = 1
        return label
    }()

    private lazy var dateLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 12)
        label.textColor = .tertiaryLabel
        return label
    }()

    private lazy var textStack: UIStackView = {
        let sv = UIStackView(arrangedSubviews: [titleLabel, dateLabel])
        sv.axis = .vertical
        sv.spacing = 2
        return sv
    }()

    // MARK: - Init

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Layout

    private func setupUI() {
        selectionStyle = .none
        contentView.addSubview(checkButton)
        contentView.addSubview(textStack)

        checkButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
            make.size.equalTo(32)
        }

        textStack.snp.makeConstraints { make in
            make.leading.equalTo(checkButton.snp.trailing).offset(10)
            make.trailing.equalToSuperview().inset(16)
            make.top.bottom.equalToSuperview().inset(10)
        }
    }

    // MARK: - Configure

    func configure(with item: TodoItem) {
        let iconName = item.isCompleted ? "checkmark.circle.fill" : "circle"
        let tint: UIColor = item.isCompleted ? .systemGreen : .systemGray3
        checkButton.setImage(UIImage(systemName: iconName), for: .normal)
        checkButton.tintColor = tint

        let attrs: [NSAttributedString.Key: Any] = item.isCompleted
            ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue,
               .foregroundColor: UIColor.tertiaryLabel]
            : [.foregroundColor: UIColor.label]

        titleLabel.attributedText = NSAttributedString(string: item.title, attributes: attrs)

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        dateLabel.text = formatter
            .localizedString(for: item.createdAt, relativeTo: Date())
    }

    @objc private func didTapCheck() { onToggle?() }
}

import UIKit
import SnapKit

// MARK: - ProjectCell
// Cell to display a Project and its progress

final class ProjectCell: UITableViewCell {

    static let reuseID = "ProjectCell"

    // MARK: - UI

    private lazy var colorIndicator: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 6
        return view
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        return label
    }()

    private lazy var countLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14)
        label.textColor = .secondaryLabel
        return label
    }()

    private lazy var textStack: UIStackView = {
        let sv = UIStackView(arrangedSubviews: [titleLabel, countLabel])
        sv.axis = .vertical
        sv.spacing = 4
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
        accessoryType = .disclosureIndicator
        
        contentView.addSubview(colorIndicator)
        contentView.addSubview(textStack)

        colorIndicator.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
            make.size.equalTo(12)
        }

        textStack.snp.makeConstraints { make in
            make.leading.equalTo(colorIndicator.snp.trailing).offset(12)
            make.trailing.equalToSuperview().inset(16)
            make.top.bottom.equalToSuperview().inset(12)
        }
    }

    // MARK: - Configure

    func configure(with project: Project) {
        titleLabel.text = project.name
        
        let total = project.items?.count ?? 0
        let completed = project.items?.filter { $0.isCompleted }.count ?? 0
        countLabel.text = "\(completed)/\(total) completed"
        
        // Convert hex to UIColor
        if let color = UIColor(hexString: project.colorHex) {
            colorIndicator.backgroundColor = color
        } else {
            colorIndicator.backgroundColor = .systemBlue
        }
    }
}

// Simple Hex Color extension for convenience
extension UIColor {
    convenience init?(hexString: String) {
        var cString: String = hexString.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cString.hasPrefix("#") { cString.remove(at: cString.startIndex) }
        if cString.count != 6 { return nil }
        var rgbValue: UInt64 = 0
        Scanner(string: cString).scanHexInt64(&rgbValue)
        self.init(
            red: CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0,
            green: CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0,
            blue: CGFloat(rgbValue & 0x0000FF) / 255.0,
            alpha: 1.0
        )
    }
}

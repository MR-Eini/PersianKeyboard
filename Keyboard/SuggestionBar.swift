import UIKit

final class SuggestionBar: UIView {
    var onPick: ((String) -> Void)?
    var onEmoji: (() -> Void)?
    var onSettings: (() -> Void)?
    private let words = (0..<3).map { _ in UIButton(type: .system) }
    private let lines = (0..<2).map { _ in UIView() }
    private let emoji = UIButton(type: .system), gear = UIButton(type: .system)
    private var items = [String]()

    override init(frame: CGRect) {
        super.init(frame: frame)
        semanticContentAttribute = .forceLeftToRight
        for (i, b) in words.enumerated() {
            b.titleLabel?.adjustsFontSizeToFitWidth = true
            b.titleLabel?.minimumScaleFactor = 0.6
            b.addAction(UIAction { [weak self] _ in
                guard let self = self, i < self.items.count else { return }
                self.onPick?(self.items[i])
            }, for: .touchUpInside)
            addSubview(b)
        }
        lines.forEach(addSubview)
        emoji.setImage(UIImage(systemName: "face.smiling"), for: .normal)
        emoji.accessibilityLabel = "ایموجی"
        emoji.addAction(UIAction { [weak self] _ in self?.onEmoji?() }, for: .touchUpInside)
        gear.setImage(UIImage(systemName: "gearshape"), for: .normal)
        gear.accessibilityLabel = "تنظیمات"
        gear.addAction(UIAction { [weak self] _ in self?.onSettings?() }, for: .touchUpInside)
        addSubview(emoji); addSubview(gear)
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    /// The best suggestion sits in the middle, as in Gboard; the bold one is applied by space.
    func show(_ s: Suggestions, theme: Theme) {
        items = s.items
        emoji.tintColor = theme.faint; gear.tintColor = theme.faint
        for l in lines { l.backgroundColor = theme.faint.withAlphaComponent(0.3) }
        for (i, b) in words.enumerated() {
            let w = i < items.count ? items[i] : ""
            UIView.performWithoutAnimation { b.setTitle(w, for: .normal); b.layoutIfNeeded() }
            b.setTitleColor(w == s.autocorrection ? theme.accent : theme.text, for: .normal)
            b.titleLabel?.font = Theme.font(18, medium: w == s.autocorrection)
            b.isEnabled = !w.isEmpty
        }
    }

    func setPrivate(_ active: Bool, theme: Theme) {
        gear.setImage(UIImage(systemName: active ? "lock.fill" : "gearshape"), for: .normal)
        gear.tintColor = active ? theme.accent : theme.faint
        gear.accessibilityLabel = active ? "حالت خصوصی فعال است، تنظیمات" : "تنظیمات"
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let h = bounds.height, side: CGFloat = 46
        emoji.frame = CGRect(x: 0, y: 0, width: side, height: h)
        gear.frame = CGRect(x: bounds.width - side, y: 0, width: side, height: h)
        let w = (bounds.width - 2 * side) / 3
        for (i, slot) in [1, 2, 0].enumerated() {         // first item in the middle, second on the right
            words[i].frame = CGRect(x: side + w * CGFloat(slot), y: 0, width: w, height: h)
        }
        for (i, l) in lines.enumerated() { l.frame = CGRect(x: side + w * CGFloat(i + 1), y: h * 0.28, width: 1, height: h * 0.44) }
    }
}

import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func keyboard(_ action: KeyAction)
    func keyboardMoveCursor(_ steps: Int)
    func keyboardDeleteWord()
    func keyboardClick()
}

/// Draws the keys and turns touches into actions. Each finger is tracked separately, and a new
/// touch commits the previous one, so fast two-thumb typing keeps its order.
final class KeyboardView: UIView {
    weak var delegate: KeyboardViewDelegate?
    var theme = Theme.light
    var showsPreview = true
    private(set) var keys = [Key]()
    private var caps = [KeyCap]()
    private let bubble = Bubble()

    private final class Press {
        var index: Int
        var start: CGPoint
        var timer: Timer?
        var options: [String] = []
        var chosen = 0
        var cursorX: CGFloat?
        var repeats = 0
        init(index: Int, start: CGPoint) { self.index = index; self.start = start }
    }
    private var presses = [(touch: UITouch, press: Press)]()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        semanticContentAttribute = .forceLeftToRight
        bubble.isHidden = true
        addSubview(bubble)
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ newKeys: [Key], theme: Theme) {
        cancelAll()
        keys = newKeys; self.theme = theme
        backgroundColor = .clear
        while caps.count < keys.count { let c = KeyCap(); insertSubview(c, belowSubview: bubble); caps.append(c) }
        for (i, c) in caps.enumerated() {
            c.isHidden = i >= keys.count
            if i < keys.count { c.configure(keys[i], theme: theme) }
        }
        bubble.theme = theme
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            for p in presses { finish(p.press) }
            presses.removeAll()
            let at = t.location(in: self)
            guard let i = KeyLayout.hit(at, in: keys) else { continue }
            let p = Press(index: i, start: at)
            presses.append((t, p))
            caps[i].pressed = true
            delegate?.keyboardClick()
            begin(p)
        }
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            guard let p = presses.first(where: { $0.touch === t })?.press else { continue }
            moved(p, to: t.location(in: self))
        }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            guard let n = presses.firstIndex(where: { $0.touch === t }) else { continue }
            finish(presses.remove(at: n).press)
        }
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { cancelAll() }

    func cancelAll() {
        for p in presses { p.press.timer?.invalidate(); if p.press.index < caps.count { caps[p.press.index].pressed = false } }
        presses.removeAll(); bubble.isHidden = true
    }

    private func begin(_ p: Press) {
        let key = keys[p.index]
        switch key.action {
        case .backspace:
            delegate?.keyboard(.backspace)
            p.timer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self, weak p] _ in
                guard let p = p else { return }
                self?.repeatDelete(p)
            }
        case .space:
            p.timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self, weak p] _ in
                guard let self = self, let p = p else { return }
                p.cursorX = p.start.x
                self.caps[p.index].pressed = true
            }
        case .text(let s):
            if showsPreview && !key.special { bubble.show([s], chosen: nil, over: key.frame, in: bounds) }
            guard !key.alternates.isEmpty else { return }
            p.timer = Timer.scheduledTimer(withTimeInterval: 0.33, repeats: false) { [weak self, weak p] _ in
                guard let self = self, let p = p else { return }
                p.options = key.alternates; p.chosen = 0
                self.bubble.show(p.options, chosen: 0, over: key.frame, in: self.bounds)
            }
        default: break
        }
    }

    private func repeatDelete(_ p: Press) {
        p.repeats += 1
        // Letters first, then whole words.
        if p.repeats > 22 { delegate?.keyboardDeleteWord() } else { delegate?.keyboard(.backspace) }
        p.timer = Timer.scheduledTimer(withTimeInterval: p.repeats > 22 ? 0.18 : 0.075, repeats: false) { [weak self, weak p] _ in
            guard let p = p else { return }
            self?.repeatDelete(p)
        }
    }

    private func moved(_ p: Press, to at: CGPoint) {
        let key = keys[p.index]
        if !p.options.isEmpty {
            p.chosen = bubble.option(at: at.x)
            bubble.choose(p.chosen)
            return
        }
        if key.action == .space {
            if p.cursorX == nil, abs(at.x - p.start.x) > 14 { p.timer?.invalidate(); p.cursorX = at.x }
            if let x = p.cursorX {
                let steps = Int((at.x - x) / 9)
                if steps != 0 { delegate?.keyboardMoveCursor(steps); p.cursorX = x + CGFloat(steps) * 9 }
            }
            return
        }
        if key.action == .backspace { return }
        // Allow a small roll of the finger; beyond it, move to the key underneath.
        guard !key.frame.insetBy(dx: -8, dy: -8).contains(at), let i = KeyLayout.hit(at, in: keys), i != p.index,
              keys[i].action != .backspace, keys[i].action != .space else { return }
        p.timer?.invalidate()
        caps[p.index].pressed = false; bubble.isHidden = true
        p.index = i; p.start = at
        caps[i].pressed = true
        begin(p)
    }

    private func finish(_ p: Press) {
        p.timer?.invalidate()
        bubble.isHidden = true
        guard p.index < keys.count else { return }
        caps[p.index].pressed = false
        let key = keys[p.index]
        if !p.options.isEmpty { delegate?.keyboard(.text(p.options[min(p.chosen, p.options.count - 1)])); return }
        switch key.action {
        case .backspace: break                                   // acted on touch down
        case .space: if p.cursorX == nil { delegate?.keyboard(.space) }
        default: delegate?.keyboard(key.action)
        }
    }
}

private final class KeyCap: UIView {
    private let label = UILabel(), icon = UIImageView()
    private var normal = UIColor.clear, down = UIColor.clear
    var pressed = false { didSet { backgroundColor = pressed ? down : normal } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        icon.contentMode = .center
        addSubview(label); addSubview(icon)
        layer.cornerCurve = .continuous
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    func configure(_ k: Key, theme: Theme) {
        frame = k.frame.insetBy(dx: 2.6, dy: 4)
        let enter = k.action == .enter
        layer.cornerRadius = enter ? bounds.height / 2 : 8
        normal = enter ? theme.accent : k.special ? theme.special : theme.key
        down = theme.pressed
        pressed = false
        let color = enter ? theme.onAccent : k.action == .space ? theme.faint : theme.text
        label.text = k.label; label.textColor = color
        let letter: Bool
        if case .text = k.action { letter = true } else { letter = false }
        label.font = Theme.font(letter ? (k.frame.width < 38 ? 20 : 23) : k.action == .halfSpace ? 11.5 : 15, medium: !letter)
        label.frame = bounds.insetBy(dx: 1, dy: 0)
        icon.frame = bounds
        icon.tintColor = color
        icon.image = k.symbol.flatMap { UIImage(systemName: $0, withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)) }
        isAccessibilityElement = true
        accessibilityLabel = k.label.isEmpty ? k.symbol : k.label
    }
}

/// Key preview and long-press choices.
private final class Bubble: UIView {
    var theme = Theme.light
    private var labels = [UILabel]()
    private var count = 0
    private var cell: CGFloat = 44

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        layer.cornerRadius = 12
        layer.shadowOpacity = 0.25; layer.shadowRadius = 6; layer.shadowOffset = CGSize(width: 0, height: 2)
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ options: [String], chosen: Int?, over key: CGRect, in bounds: CGRect) {
        count = options.count
        cell = max(key.width + 6, 44)
        let width = cell * CGFloat(count), height: CGFloat = 52
        let x = min(max(key.midX - cell / 2, 2), max(bounds.width - width - 2, 2))
        frame = CGRect(x: x, y: key.minY - height + 2, width: width, height: height)
        backgroundColor = theme.key
        while labels.count < count {
            let l = UILabel(); l.textAlignment = .center; l.layer.cornerRadius = 10; l.clipsToBounds = true
            l.adjustsFontSizeToFitWidth = true
            addSubview(l); labels.append(l)
        }
        for (i, l) in labels.enumerated() {
            l.isHidden = i >= count
            guard i < count else { continue }
            let mark = options[i].unicodeScalars.first.map { (0x064B...0x0655).contains($0.value) } ?? false
            l.text = mark ? "◌" + options[i] : options[i]
            l.font = Theme.font(27)
            l.frame = CGRect(x: cell * CGFloat(i), y: 0, width: cell, height: height).insetBy(dx: 3, dy: 3)
        }
        choose(chosen)
        isHidden = false
    }
    func choose(_ n: Int?) {
        for (i, l) in labels.enumerated() {
            l.backgroundColor = i == n ? theme.accent : UIColor.clear
            l.textColor = i == n ? theme.onAccent : theme.text
        }
    }
    func option(at x: CGFloat) -> Int { min(max(Int((x - frame.minX) / cell), 0), max(count - 1, 0)) }
}

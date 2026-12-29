import UIKit

final class ClickingInputView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

private final class ProxyTarget: TextTarget {
    weak var controller: UIInputViewController?
    var contextBefore: String { controller?.textDocumentProxy.documentContextBeforeInput ?? "" }
    func insert(_ text: String) { controller?.textDocumentProxy.insertText(text) }
    func deleteBackward() { controller?.textDocumentProxy.deleteBackward() }
}

final class KeyboardViewController: UIInputViewController, KeyboardViewDelegate {
    private let settings = Settings()
    private let target = ProxyTarget()
    private var typist: Typist!
    private var user: UserModel!
    private let keysView = KeyboardView()
    private let bar = SuggestionBar()
    private var panel: UIView?
    private var heightConstraint: NSLayoutConstraint?
    private let checker = UITextChecker()

    private var page = KeyLayout.Page.letters
    private var shifted = false
    private var theme = Theme.light
    private var isDark = false
    private var laidOutWidth: CGFloat = 0
    private let barHeight: CGFloat = 46
    private var english: Bool { settings.english }

    override func loadView() {
        let v = ClickingInputView(frame: .zero, inputViewStyle: .keyboard)
        v.allowsSelfSizing = true
        view = v
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        guard let url = Bundle.main.url(forResource: "lexicon", withExtension: "bin"),
              let data = try? Data(contentsOf: url, options: .alwaysMapped), let lexicon = Lexicon(data: data) else {
            fatalError("lexicon.bin is missing from the keyboard target")
        }
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        user = UserModel(url: folder?.appendingPathComponent("learned.json"))
        target.controller = self
        typist = Typist(target: target, suggester: Suggester(lexicon: lexicon, user: user))
        keysView.delegate = self
        view.addSubview(bar)
        view.addSubview(keysView)
        bar.onPick = { [weak self] in self?.pick($0) }
        bar.onEmoji = { [weak self] in self?.toggleEmoji() }
        bar.onSettings = { [weak self] in self?.toggleSettings() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        page = opensOnNumbers ? .symbols : .letters
        closePanel()
        autoShift()
        reload()
    }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        keysView.cancelAll()
        user.save()
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if view.bounds.width != laidOutWidth { reload() } else { place() }
    }
    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        if isViewLoaded, typist != nil { reload() }
    }
    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        guard typist != nil else { return }
        if autoShift() { reload() } else { refresh() }
    }

    // MARK: Layout

    private var opensOnNumbers: Bool {
        switch textDocumentProxy.keyboardType ?? .default {
        case .numberPad, .decimalPad, .phonePad, .numbersAndPunctuation, .asciiCapableNumberPad: return true
        default: return false
        }
    }
    private var plainField: Bool {
        switch textDocumentProxy.keyboardType ?? .default {
        case .URL, .emailAddress, .numberPad, .decimalPad, .phonePad, .asciiCapableNumberPad: return true
        default: return false
        }
    }
    private var rowHeight: Double {
        let landscape = view.bounds.width > 600
        return (landscape ? 38 : KeyLayout.rowHeight) * [0.88, 1, 1.12][min(max(settings.size, 0), 2)]
    }

    /// Pages without the number row use taller keys, so the keyboard never changes height.
    private var pageRowHeight: Double {
        if page == .letters { return rowHeight }
        return (KeyLayout.height(numberRow: settings.numberRow, page: .letters, rowHeight: rowHeight) - KeyLayout.bottomMargin) / 4
    }

    private func reload() {
        let width = view.bounds.width
        guard width > 0 else { return }
        laidOutWidth = width
        let dark: Bool
        switch settings.appearance {
        case 1: dark = false
        case 2: dark = true
        default: dark = textDocumentProxy.keyboardAppearance == .dark || traitCollection.userInterfaceStyle == .dark
        }
        let recolored = dark != isDark
        isDark = dark
        theme = dark ? .dark : .light
        view.backgroundColor = theme.background
        typist.persianRules = !english && !plainField
        typist.autocorrect = settings.autocorrect && textDocumentProxy.autocorrectionType != .no
        typist.learning = settings.learning
        keysView.showsPreview = settings.preview
        let keys = KeyLayout.make(language: english ? .english : .persian, page: page, shifted: shifted, numberRow: settings.numberRow,
                                  globe: needsInputModeSwitchKey, enter: enterFace, width: Double(width), rowHeight: pageRowHeight)
        keysView.show(keys, theme: theme)
        let h = barHeight + CGFloat(KeyLayout.height(numberRow: settings.numberRow, page: .letters, rowHeight: rowHeight))
        if let c = heightConstraint { c.constant = h } else {
            let c = view.heightAnchor.constraint(equalToConstant: h)
            c.priority = UILayoutPriority(999); c.isActive = true
            heightConstraint = c
        }
        place()
        refresh()
        if recolored, panel is SettingsPanel { closePanel(); toggleSettings() }
        if recolored, panel is EmojiPanel { closePanel(); toggleEmoji() }
    }
    private func place() {
        let b = view.bounds
        bar.frame = CGRect(x: 0, y: 0, width: b.width, height: barHeight)
        let h = CGFloat(KeyLayout.height(numberRow: settings.numberRow, page: page, rowHeight: pageRowHeight))
        keysView.frame = CGRect(x: 0, y: max(b.height - h, barHeight), width: b.width, height: h)
        panel?.frame = CGRect(x: 0, y: barHeight, width: b.width, height: max(b.height - barHeight, 0))
    }
    private var enterFace: (label: String, symbol: String?) {
        switch textDocumentProxy.returnKeyType ?? .default {
        case .search, .google, .yahoo: return ("", "magnifyingglass")
        case .send: return ("", "paperplane.fill")
        case .go, .next, .continue, .join, .route: return ("", "arrow.right")
        case .done: return ("", "checkmark")
        default: return ("", "return")
        }
    }

    // MARK: Suggestions

    private func refresh() {
        bar.show(english ? englishSuggestions() : typist.persianRules ? typist.suggestions() : Suggestions(), theme: theme)
    }
    private var latinWord: String {
        String(target.contextBefore.reversed().prefix { $0.isLetter || $0 == "'" }.reversed())
    }
    private func englishSuggestions() -> Suggestions {
        let w = latinWord
        guard !w.isEmpty, !plainField else { return Suggestions() }
        let range = NSRange(location: 0, length: w.utf16.count)
        var out = [w]
        let bad = checker.rangeOfMisspelledWord(in: w, range: range, startingAt: 0, wrap: false, language: "en_US").location != NSNotFound
        if bad { out += checker.guesses(forWordRange: range, in: w, language: "en_US") ?? [] }
        out += checker.completions(forPartialWordRange: range, in: w, language: "en_US") ?? []
        var seen = Set<String>()
        return Suggestions(items: Array(out.filter { seen.insert($0).inserted }.prefix(3)))
    }
    private func pick(_ word: String) {
        keyboardClick()
        if english { typist.replaceLatinWord(latinWord, with: word) } else { typist.pick(word) }
        refresh()
    }

    // MARK: Keys

    func keyboard(_ action: KeyAction) {
        switch action {
        case .text(let s):
            typist.type(s)
            if shifted { shifted = false; reload(); return }
        case .space:
            typist.space()
            if page != .letters && !opensOnNumbers { page = .letters; reload(); return }
        case .halfSpace: typist.halfSpace()
        case .enter: typist.newline(); user.save()
        case .backspace: typist.backspace()
        case .shift: shifted.toggle(); reload(); return
        case .page(let p): page = p; reload(); return
        case .language: settings.english.toggle(); page = .letters; shifted = false; autoShift(); reload(); return
        case .nextKeyboard: advanceToNextInputMode(); return
        }
        if autoShift() { reload() } else { refresh() }
    }
    func keyboardMoveCursor(_ steps: Int) {
        // Offsets count characters in reading order; Persian reads right to left.
        textDocumentProxy.adjustTextPosition(byCharacterOffset: english ? steps : -steps)
        typist.cursorMoved()
    }
    func keyboardDeleteWord() { typist.deleteWord(); refresh() }
    func keyboardClick() { if settings.sound { UIDevice.current.playInputClick() } }

    /// Capital letter at the start of an English sentence. Returns true when the state changed.
    @discardableResult private func autoShift() -> Bool {
        guard english, page == .letters, !plainField, textDocumentProxy.autocapitalizationType != UITextAutocapitalizationType.none else { return false }
        let t = target.contextBefore
        let want = t.isEmpty || t.hasSuffix("\n") || t.hasSuffix(". ") || t.hasSuffix("? ") || t.hasSuffix("! ")
        guard want, !shifted else { return false }
        shifted = true
        return true
    }

    // MARK: Panels

    private func closePanel() { panel?.removeFromSuperview(); panel = nil; keysView.isHidden = false }
    private func open(_ p: UIView) {
        closePanel(); keysView.cancelAll()
        panel = p; keysView.isHidden = true
        view.addSubview(p); place()
    }
    private func toggleEmoji() {
        if panel is EmojiPanel { closePanel(); return }
        let p = EmojiPanel(recent: settings.recentEmoji, theme: theme)
        p.onClose = { [weak self] in self?.closePanel() }
        p.onDelete = { [weak self] in self?.typist.backspace(); self?.refresh() }
        p.onPick = { [weak self] e in
            guard let self = self else { return }
            self.typist.type(e)
            self.settings.recentEmoji = Array(([e] + self.settings.recentEmoji.filter { $0 != e }).prefix(24))
        }
        open(p)
    }
    private func toggleSettings() {
        if panel is SettingsPanel { closePanel(); return }
        let p = SettingsPanel(settings: settings, theme: theme)
        p.onClose = { [weak self] in self?.closePanel() }
        p.onChange = { [weak self] in self?.reload() }
        p.onForget = { [weak self] in self?.user.reset() }
        open(p)
    }
}

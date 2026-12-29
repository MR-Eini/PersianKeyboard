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
    private let feedback = UIImpactFeedbackGenerator(style: .light)
    private let expand = UIButton(type: .system)
    private var capsLocked = false
    private var lastShift = Date.distantPast
    private var layoutRect: CGRect {
        KeyLayout.keyboardRect(width: view.bounds.width, height: view.bounds.height, hand: settings.hand)
    }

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
        let lexicon = Lexicon.load(from: Bundle.main.url(forResource: "lexicon", withExtension: "bin"))
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        user = UserModel(url: folder?.appendingPathComponent("learned.json"))
        target.controller = self
        typist = Typist(target: target, suggester: Suggester(lexicon: lexicon, user: user))
        keysView.delegate = self
        view.addSubview(bar)
        view.addSubview(keysView)
        expand.accessibilityLabel = "بازگشت به عرض کامل"
        expand.addAction(UIAction { [weak self] _ in
            self?.settings.hand = 0
            self?.reload()
        }, for: .touchUpInside)
        view.addSubview(expand)
        bar.onPick = { [weak self] in self?.pick($0) }
        bar.onEmoji = { [weak self] in self?.toggleEmoji() }
        bar.onSettings = { [weak self] in self?.toggleSettings() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        typist.cursorMoved()
        page = opensOnNumbers ? .symbols : .letters
        closePanel()
        autoShift()
        reload()
    }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        keysView.cancelAll()
        typist.cursorMoved()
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

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        if typist != nil { refresh() }
    }

    private func syncSelection() {
        typist.hasSelection = !(textDocumentProxy.selectedText ?? "").isEmpty
        let next = textDocumentProxy.documentContextAfterInput?.unicodeScalars.first
        typist.insideWord = next.map { Lexicon.isWordScalar($0) || Character(String($0)).isLetter } ?? false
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
        typist.learning = settings.learning && !settings.privateMode && !plainField
        expand.tintColor = theme.faint
        expand.setImage(UIImage(systemName: settings.hand < 0 ? "chevron.right" : "chevron.left"), for: .normal)
        keysView.showsPreview = settings.preview
        let keys = KeyLayout.make(language: english ? .english : .persian, page: page, shifted: shifted, numberRow: settings.numberRow,
                                  globe: needsInputModeSwitchKey, enter: enterFace, width: Double(layoutRect.width), rowHeight: pageRowHeight, capsLocked: capsLocked)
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
        let rect = layoutRect
        keysView.frame = CGRect(x: rect.minX, y: max(b.height - h, barHeight), width: rect.width, height: h)
        expand.isHidden = panel != nil || rect.width == b.width
        expand.frame = CGRect(x: rect.minX > 0 ? 0 : rect.maxX, y: barHeight,
                              width: b.width - rect.width, height: max(b.height - barHeight, 0))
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
        syncSelection()
        let show = typist.canComplete && panel == nil
        let items = english ? (show ? englishSuggestions() : Suggestions()) :
            (show && typist.persianRules ? typist.suggestions() : Suggestions())
        bar.show(items, theme: theme)
        bar.setPrivate(settings.privateMode, theme: theme)
    }
    private var latinWord: String {
        String(target.contextBefore.reversed().prefix {
            $0 == "'" || ($0.isLetter && $0.unicodeScalars.allSatisfy { $0.value < 0x0250 })
        }.reversed())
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
        syncSelection()
        guard typist.canComplete, panel == nil else { return }
        if english { typist.replaceLatinWord(latinWord, with: word) } else { typist.pick(word) }
        refresh()
    }

    // MARK: Keys

    func keyboard(_ action: KeyAction) {
        syncSelection()
        if action != .shift { lastShift = .distantPast }
        switch action {
        case .text(let s):
            typist.type(s)
            if shifted && !capsLocked { shifted = false; reload(); return }
        case .space:
            typist.space()
            if page != .letters && !opensOnNumbers { page = .letters; reload(); return }
        case .halfSpace: typist.halfSpace()
        case .enter: typist.newline(); user.save()
        case .backspace: typist.backspace()
        case .shift:
            let now = Date()
            if capsLocked {
                shifted = false; capsLocked = false; lastShift = .distantPast
            } else if now.timeIntervalSince(lastShift) < 0.35 {
                shifted = true; capsLocked = true; lastShift = .distantPast
            } else {
                shifted.toggle(); lastShift = now
            }
            reload(); return
        case .page(let p): page = p; reload(); return
        case .language: typist.cursorMoved(); capsLocked = false; settings.english.toggle(); page = .letters; shifted = false; autoShift(); reload(); return
        case .nextKeyboard: advanceToNextInputMode(); return
        }
        if autoShift() { reload() } else { refresh() }
    }
    func keyboardMoveCursor(_ steps: Int) {
        // Offsets count characters in reading order; Persian reads right to left.
        textDocumentProxy.adjustTextPosition(byCharacterOffset: english ? steps : -steps)
        typist.cursorMoved()
        refresh()
    }
    func keyboardDeleteWord() { syncSelection(); typist.deleteWord(); refresh() }
    func keyboardClick() {
        if settings.sound { UIDevice.current.playInputClick() }
        if settings.haptics { feedback.impactOccurred(intensity: 0.55) }
    }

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

    private func closePanel() { panel?.removeFromSuperview(); panel = nil; keysView.isHidden = false; place(); refresh() }
    private func open(_ p: UIView) {
        closePanel(); keysView.cancelAll()
        panel = p; keysView.isHidden = true
        view.addSubview(p); place(); refresh()
    }
    private func toggleEmoji() {
        if panel is EmojiPanel { closePanel(); return }
        let p = EmojiPanel(recent: settings.privateMode ? [] : settings.recentEmoji, theme: theme)
        p.onClose = { [weak self] in self?.closePanel() }
        p.onDelete = { [weak self] in self?.typist.backspace(); self?.refresh() }
        p.onPick = { [weak self] e in
            guard let self = self else { return }
            self.syncSelection()
            self.typist.type(e)
            guard !self.settings.privateMode else { return }
            self.settings.recentEmoji = Array(([e] + self.settings.recentEmoji.filter { $0 != e }).prefix(24))
        }
        open(p)
    }
    private func toggleSettings() {
        if panel is SettingsPanel { closePanel(); return }
        let p = SettingsPanel(settings: settings, theme: theme)
        p.onClose = { [weak self] in self?.closePanel() }
        p.onChange = { [weak self] in
            self?.typist.cursorMoved()
            self?.reload()
        }
        p.onForget = { [weak self] in
            self?.user.reset()
            self?.settings.recentEmoji = []
            self?.typist.cursorMoved()
            self?.refresh()
        }
        open(p)
    }
}

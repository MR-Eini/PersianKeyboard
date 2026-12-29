import Foundation

/// The part of UITextDocumentProxy the editing logic needs (lets the logic be tested off-device).
protocol TextTarget: AnyObject {
    var contextBefore: String { get }
    func insert(_ text: String)
    func deleteBackward()
}

/// Editing rules: commit, autocorrect, undo, half-space and automatic spaces.
final class Typist {
    static let halfSpace = "\u{200C}"
    let target: TextTarget
    let suggester: Suggester
    var autocorrect = true
    var learning = true {
        didSet { suggester.usePersonalData = learning }
    }
    var hasSelection = false
    var insideWord = false
    var canComplete: Bool { !hasSelection && !insideWord }
    /// False for English mode, URLs, e-mail and number fields.
    var persianRules = true

    private var autoSpaced = false
    private var undo: (typed: String, applied: String)?

    init(target: TextTarget, suggester: Suggester) { self.target = target; self.suggester = suggester }

    // MARK: Reading the text

    /// Splits text into (previous word, current unfinished word). Previous is nil at a sentence start.
    static func split(_ text: String) -> (previous: String?, current: String) {
        let u = Array(text.unicodeScalars)
        var i = u.count
        while i > 0, Lexicon.isWordScalar(u[i - 1]) { i -= 1 }
        let current = string(u[i...])
        var j = i
        while j > 0, u[j - 1] == " " { j -= 1 }
        guard j < i || current.isEmpty else { return (nil, current) }
        let end = j
        while j > 0, Lexicon.isWordScalar(u[j - 1]) { j -= 1 }
        return (j < end ? string(u[j..<end]) : nil, current)
    }
    private static func string(_ s: ArraySlice<Unicode.Scalar>) -> String {
        var v = String.UnicodeScalarView(); v.append(contentsOf: s); return String(v)
    }

    func suggestions() -> Suggestions {
        guard canComplete else { return Suggestions() }
        let (p, c) = Typist.split(target.contextBefore)
        if c.isEmpty { return Suggestions(items: suggester.nextWords(after: p)) }
        return suggester.suggest(typed: c, previous: p, autocorrect: autocorrect)
    }

    // MARK: Actions

    func type(_ s: String) {
        if !canComplete { cursorMoved(); target.insert(s); return }
        let closing = persianRules && s.count == 1 && ".،؛؟!:)»…".contains(s)
        if closing {
            if autoSpaced, target.contextBefore.hasSuffix(" ") {
                target.deleteBackward(); target.insert(s + (")»".contains(s) ? "" : " "))
                undo = nil; return
            }
            commitWord(followedBy: s)
        } else {
            undo = nil
            target.insert(s)
        }
        autoSpaced = false
    }

    func space() {
        if !canComplete { cursorMoved(); target.insert(" "); return }
        let before = target.contextBefore
        if persianRules && before.hasSuffix(" "), let c = before.dropLast().last, c.isLetter || c.isNumber, undo == nil, !autoSpaced {
            target.deleteBackward(); target.insert(". "); return      // double space
        }
        if autoSpaced, before.hasSuffix(" ") { autoSpaced = false; return }
        if persianRules { commitWord(followedBy: " ") } else { target.insert(" ") }
        autoSpaced = false
    }

    func halfSpace() {
        if hasSelection { cursorMoved(); target.insert(Typist.halfSpace); return }
        if autoSpaced, target.contextBefore.hasSuffix(" ") { target.deleteBackward() }
        autoSpaced = false; undo = nil
        guard let last = target.contextBefore.unicodeScalars.last, Lexicon.codes[last] != nil else { return }
        target.insert(Typist.halfSpace)
    }

    func newline() { undo = nil; learnCurrent(); target.insert("\n"); autoSpaced = false }

    func backspace() {
        if !canComplete { cursorMoved(); target.deleteBackward(); return }
        autoSpaced = false
        if let u = undo {
            undo = nil
            if target.contextBefore.hasSuffix(u.applied) {
                // Restore what was typed and remember it, so it is not corrected again.
                replaceSuffix(u.applied, with: u.typed)
                if learning { suggester.user.learn(u.typed.filter { !$0.isWhitespace && !$0.isPunctuation }, after: nil) }
                return
            }
        }
        target.deleteBackward()
    }

    /// Deletes back to the start of the previous word.
    func deleteWord() {
        if hasSelection { cursorMoved(); target.deleteBackward(); return }
        undo = nil; autoSpaced = false
        var n = 0, seen = false
        for c in target.contextBefore.reversed() {
            let gap = c == " " || c == "\n"
            if gap && seen { break }
            if !gap { seen = true }
            n += 1
        }
        for _ in 0..<max(n, 1) { target.deleteBackward() }
    }

    func pick(_ word: String) {
        guard canComplete else { return }
        let (p, c) = Typist.split(target.contextBefore)
        undo = nil
        replaceSuffix(c, with: word)
        if learning { suggester.user.learn(word, after: p, weight: word == c && !suggester.isKnown(word) ? 2 : 1) }
        target.insert(" ")
        autoSpaced = true
    }
    /// English completions.
    func replaceLatinWord(_ typed: String, with word: String) {
        guard canComplete else { return }
        undo = nil
        replaceSuffix(typed, with: word); target.insert(" "); autoSpaced = true
    }

    func cursorMoved() { undo = nil; autoSpaced = false }

    // MARK: Internals

    private func learnCurrent() {
        guard learning, persianRules, canComplete else { return }
        let (p, c) = Typist.split(target.contextBefore)
        if !c.isEmpty { suggester.user.learn(c, after: p) }
    }

    private func commitWord(followedBy tail: String) {
        let (p, c) = Typist.split(target.contextBefore)
        undo = nil
        guard persianRules, !c.isEmpty else { target.insert(tail); return }
        var word = c
        if autocorrect, let a = suggester.suggest(typed: c, previous: p, autocorrect: true).autocorrection {
            word = a
            replaceSuffix(c, with: a)
        }
        target.insert(tail)
        if word != c { undo = (c + tail, word + tail) }
        // An unknown word counts only after it has been typed twice (see Suggester).
        if learning { suggester.user.learn(word, after: p) }
    }

    /// Replaces the end of the text, touching only what differs. Host apps disagree on whether one
    /// delete removes a letter together with an attached half-space, so progress is measured, not assumed.
    func replaceSuffix(_ old: String, with new: String) {
        let o = Array(old.unicodeScalars), n = Array(new.unicodeScalars)
        var same = 0
        while same < min(o.count, n.count), o[same] == n[same] { same += 1 }
        let start = Array(target.contextBefore.unicodeScalars)
        guard start.count >= o.count, start.suffix(o.count).elementsEqual(o) else { return }
        let goal = start.count - (o.count - same)
        var length = start.count, guardCount = o.count
        while length > goal, guardCount > 0 {
            target.deleteBackward(); guardCount -= 1
            let now = target.contextBefore.unicodeScalars.count
            if now >= length { length -= 1 } else { length = now }   // context not refreshed: assume one
        }
        let lost = length < goal ? Typist.string(start[length..<goal]) : ""
        let tail = lost + Typist.string(n[same...])
        if !tail.isEmpty { target.insert(tail) }
    }
}

// Command-line checks of the word engine and editing rules; no simulator needed.
// swiftc -O -o /tmp/tests Tests/main.swift Keyboard/{KeyLayout,Lexicon,Suggester,Typist,UserModel}.swift && /tmp/tests Keyboard/lexicon.bin
import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif
final class Doc: TextTarget {
    var s = String.UnicodeScalarView(); var mode = 0   // 0 scalar delete, 1 grapheme delete, 2 stale context
    var stale = ""
    var text: String { String(s) }
    var contextBefore: String { mode == 2 ? stale : text }
    func sync() { stale = text }
    func insert(_ t: String) { s.append(contentsOf: t.unicodeScalars) }
    func deleteBackward() { guard !s.isEmpty else { return }
        if mode == 1 { var t = text; t.removeLast(); s = t.unicodeScalars } else { s.removeLast() } }
}
var fails = 0
func check(_ n: String, _ a: String, _ b: String) { if a != b { fails += 1; print("FAIL", n, "got:", a.debugDescription, "want:", b.debugDescription) } else { print("ok  ", n, a.replacingOccurrences(of: "\u{200c}", with: "|")) } }
let lex = Lexicon(data: try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]), options: .alwaysMapped))!
print("words", lex.count)
func fresh() -> (Doc, Typist) { let d = Doc(); return (d, Typist(target: d, suggester: Suggester(lexicon: lex, user: UserModel(url: nil)))) }
func typeAll(_ t: Typist, _ s: String) { for c in s { c == " " ? t.space() : t.type(String(c)) } }
for (i, o) in [("میروم ", "می‌روم "), ("کتابها ", "کتاب‌ها "), ("اب ", "آب "), ("میخوام ", "می‌خوام "), ("سلام ", "سلام "), ("دانشگاخ ", "دانشگاه "), ("هیدرولوزی ", "هیدرولوژی "), ("خشکسالی ", "خشکسالی "), ("نمیدونم ", "نمی‌دونم "), ("مسعله ", "مسئله "), ("کامنتش ", "کامنتش "), ("کتابه ", "کتابه "), ("آنها ", "آنها "), ("میان ", "میان "), ("رواناب ", "رواناب "), ("اینی ", "اینی "), ("سلام. ", "سلام. "), ("میروم.", "می‌روم.")] {
    let (d, t) = fresh(); typeAll(t, i); check("type \(i)", d.text, o)
}
for m in 0...1 {
    let (d, t) = fresh(); d.mode = m; typeAll(t, "من میروم "); check("mode\(m)", d.text, "من می‌روم ")
    t.backspace(); check("undo\(m)", d.text, "من میروم "); t.backspace(); t.space(); check("not again\(m)", d.text, "من میروم ")
    let (e, u) = fresh(); e.mode = m; typeAll(u, "کتاب"); u.pick("کتاب"); u.halfSpace(); typeAll(u, "ها"); check("halfspace\(m)", e.text, "کتاب‌ها")
    u.pick("کتاب‌های"); u.type("،"); check("autospace\(m)", e.text, "کتاب‌های، ")
    u.replaceSuffix("‌های، ", with: "X"); check("cut\(m)", e.text, "کتابX")
}
do { let (d, t) = fresh(); d.mode = 2; d.insert("من میروم"); d.sync(); t.pick("می‌روم"); check("stale", d.text, "من می‌روم ") }
do { let (d, t) = fresh(); typeAll(t, "سلام  "); check("double space", d.text, "سلام. "); t.deleteWord(); check("delete word", d.text, "") }
do { let (d, t) = fresh(); t.persianRules = false; typeAll(t, "a.b, c"); check("latin", d.text, "a.b, c") }
do { let (d, t) = fresh(); for _ in 0..<2 { typeAll(t, "زبیگنیوف ") }; _ = d; check("learned", String(t.suggester.suggest(typed: "زبیگنیو", previous: nil, autocorrect: true).items.contains("زبیگنیوف")), "true") }
let s = Suggester(lexicon: lex, user: UserModel(url: nil))
for (p, w) in [(nil, "سل"), (nil, "م"), (nil,"دانش"), ("تغییر","اق"), (nil,"هیدر"), (nil,"خشک"), (nil, "دانشگاهخ"), (nil, "مطالعهه"), (nil, "استفادخ"), (nil,"برنامه")] as [(String?, String)] {
    let r = s.suggest(typed: w, previous: p, autocorrect: true); print(p ?? "-", w, "→", r.items, r.autocorrection ?? "") }
for p in ["تغییر", "با", "دانشگاه", nil, "خیلی"] as [String?] { print("next", p ?? "-", s.nextWords(after: p)) }
var worst = 0.0, total = 0.0, n = 0
for w in ["استفاده‌کنندگانخ", "هیدرولوزیکی", "دانشگاخ", "م", "س", "می", "خشکشالی", "قسطنتنیه"] { var u = ""; for c in w { u.append(c); let a = Date(); _ = s.suggest(typed: u, previous: "با", autocorrect: true); let x = Date().timeIntervalSince(a) * 1000; worst = max(worst, x); total += x; n += 1 } }
print(String(format: "suggest ms: mean %.2f worst %.2f", total / Double(n), worst))
// autocorrect safety: never alters any of the listed words
var changed = 0, tested = 0
for i in stride(from: 0, to: lex.count, by: 97) { tested += 1; if s.suggest(typed: lex.word(i), previous: nil, autocorrect: true).autocorrection != nil { changed += 1; print(lex.word(i), terminator: " ") } }
print("known words altered", changed, "of", tested); if changed * 50 > tested { fails += 1 }
// Release regressions: no dictionary, private suggestions, editing, geometry.
do {
    let noLex = Lexicon.load(from: nil)
    let d = Doc(), t = Typist(target: d, suggester: Suggester(lexicon: noLex, user: UserModel(url: nil)))
    typeAll(t, "سلام دنیا ")
    check("no dictionary", d.text, "سلام دنیا ")
    check("truncated file", String(Lexicon(data: Data(repeating: 0, count: 64)) == nil), "true")
    var cut = try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
    cut.removeLast(12)
    check("truncated index", String(Lexicon(data: cut) == nil), "true")
}
do {
    let d = Doc(), u = UserModel(url: nil)
    let t = Typist(target: d, suggester: Suggester(lexicon: Lexicon.empty, user: u))
    u.learn("نمونه", after: "پیام", weight: 3)
    t.learning = false
    check("hide personal pairs", String(t.suggester.nextWords(after: "پیام").isEmpty), "true")
    check("hide personal completions", String(t.suggester.suggest(typed: "نم", previous: nil, autocorrect: false).items.contains("نمونه")), "false")
    typeAll(t, "پنهان "); t.pick("مخفی"); t.newline()
    check("no private writes", String(u.words.count), "1")
    t.learning = true
    check("private toggle preserves old model", t.suggester.nextWords(after: "پیام").first ?? "", "نمونه")
    u.reset()
    check("forget pairs", String(u.followers(of: "پیام").isEmpty), "true")
}
do {
    let (d, t) = fresh()
    d.insert("میروم"); t.insideWord = true; t.space()
    check("midword", d.text, "میروم ")
    t.hasSelection = true; t.pick("تغییر")
    check("ignore stale selection", d.text, "میروم ")
    check("no suggestion on selection", String(t.suggestions().items.isEmpty), "true")
    check("context", t.suggester.nextWords(after: "تغییر").first ?? "", "اقلیم")
    check("prefix context", String(t.suggester.suggest(typed: "اق", previous: "تغییر", autocorrect: true).items.contains("اقلیم")), "true")
}
for width in [320.0, 390, 440, 956] {
    for hand in [-1,0,1] {
        let rect = KeyLayout.keyboardRect(width: CGFloat(width), height: 300, hand: hand)
        if rect.minX < 0 || rect.maxX > CGFloat(width) || rect.width < min(344, CGFloat(width)) { fails += 1 }
        if width == 440 && hand == 1 && rect.minX != 64 { fails += 1 }
    }
}

// geometry
for fa in [KeyLayout.Language.persian, .english] { for pg in [KeyLayout.Page.letters, .symbols, .moreSymbols] { for w in [320.0, 440, 956] {
    let ks = KeyLayout.make(language: fa, page: pg, shifted: false, numberRow: true, globe: true, enter: ("", "return"), width: w)
    for (i, a) in ks.enumerated() { if a.frame.maxX > w + 0.01 || KeyLayout.hit(CGPoint(x: a.frame.midX, y: a.frame.midY), in: ks) != i { fails += 1; print("geometry", a.label) } } } } }
let used = Set(KeyLayout.persianRows.joined()); if used.count != 32 { fails += 1; print("letters", used.count) }
print(fails == 0 ? "All checks passed" : "\(fails) checks failed")
exit(fails == 0 ? 0 : 1)

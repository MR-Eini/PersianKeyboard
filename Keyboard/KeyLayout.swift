import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

enum KeyAction: Equatable {
    case text(String), shift, backspace, enter, space, halfSpace
    case page(KeyLayout.Page), language, nextKeyboard
}

struct Key: Equatable {
    var action: KeyAction
    var label: String
    var symbol: String? = nil         // SF Symbol name
    var alternates: [String] = []
    var weight: Double = 1
    var special = false
    var frame = CGRect.zero           // touch area; the drawn key is inset from it
}

/// Pure geometry and content of the keyboard, independent of UIKit.
struct KeyLayout {
    enum Page: Equatable { case letters, symbols, moreSymbols }
    enum Language: String { case persian, english }

    static let persianRows: [[String]] = [
        ["ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه", "خ", "ح", "ج", "چ"],
        ["ش", "س", "ی", "ب", "ل", "ا", "ت", "ن", "م", "ک", "گ"],
        ["ظ", "ط", "ژ", "ز", "ر", "ذ", "د", "پ", "و"],
    ]
    static let englishRows: [[String]] = ["qwertyuiop", "asdfghjkl", "zxcvbnm"].map { $0.map { String($0) } }
    static let alternates: [String: [String]] = [
        "ا": ["آ", "أ", "إ", "ء", "ٱ"], "ی": ["ئ", "ي", "ى"], "و": ["ؤ"], "ه": ["هٔ", "ة"], "ک": ["ك"],
        "ت": ["ة"], "ر": ["ریال", "﷼"], "ل": ["لا"],
        "ع": ["ء"], "ن": ["ً"], "ب": ["ِ"], "س": ["ّ"], "ش": ["َ"], "م": ["ُ"], "ط": ["ْ"],
        "e": ["é", "è", "ê", "ë", "ę"], "a": ["á", "à", "â", "ä", "ą"], "o": ["ó", "ò", "ô", "ö"], "u": ["ú", "ù", "û", "ü"],
        "i": ["í", "ì", "î", "ï"], "c": ["ç", "ć"], "n": ["ñ", "ń"], "s": ["ß", "ś"], "z": ["ż", "ź"], "l": ["ł"],
    ]
    static let persianDigits = ["۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹", "۰"]
    static let latinDigits = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]

    static func keyboardRect(width: CGFloat, height: CGFloat, hand: Int) -> CGRect {
        let inset = width >= 390 && width <= 600 && hand != 0 ? min(64, width - 344) : 0
        return CGRect(x: hand > 0 ? inset : 0, y: 0, width: width - inset, height: height)
    }

    static let rowHeight = 54.0, numberRowHeight = 46.0, sideMargin = 3.0, bottomMargin = 4.0

    static func height(numberRow: Bool, page: Page, rowHeight: Double) -> Double {
        rowHeight * 4 + (numberRow && page == .letters ? rowHeight * numberRowHeight / KeyLayout.rowHeight : 0) + bottomMargin
    }

    /// Rows are always laid out left to right, whatever the interface direction.
    static func make(language: Language, page: Page, shifted: Bool, numberRow: Bool, globe: Bool,
                     enter: (label: String, symbol: String?), width: Double, rowHeight: Double = KeyLayout.rowHeight, capsLocked: Bool = false) -> [Key] {
        let fa = language == .persian
        func t(_ s: String) -> Key {
            let up = shifted && !fa
            return Key(action: .text(up ? s.uppercased() : s), label: up ? s.uppercased() : s,
                       alternates: (alternates[s] ?? []).map { up ? $0.uppercased() : $0 })
        }
        func digit(_ i: Int) -> Key {
            let a = fa ? persianDigits[i] : latinDigits[i], b = fa ? latinDigits[i] : persianDigits[i]
            return Key(action: .text(a), label: a, alternates: [b])
        }
        func spacer(_ w: Double) -> Key { Key(action: .text(""), label: "", weight: w) }
        var rows = [(keys: [Key], height: Double)]()
        let back = Key(action: .backspace, label: "", symbol: "delete.left", weight: 1.5, special: true)

        switch page {
        case .letters:
            if numberRow { rows.append(((0..<10).map(digit), rowHeight * numberRowHeight / KeyLayout.rowHeight)) }
            let r = fa ? persianRows : englishRows
            rows.append((r[0].map(t), rowHeight))
            rows.append((fa ? r[1].map(t) : [spacer(0.5)] + r[1].map(t) + [spacer(0.5)], rowHeight))
            var third = r[2].map(t)
            if !fa { third.insert(Key(action: .shift, label: "", symbol: capsLocked ? "capslock.fill" : shifted ? "shift.fill" : "shift", weight: 1.5, special: true), at: 0) }
            rows.append((third + [back], rowHeight))
        case .symbols, .moreSymbols:
            let more = page == .moreSymbols
            rows.append((more ? ["~", "`", "|", "•", "√", "π", "÷", "×", "¶", "∆"].map(t) : (0..<10).map(digit), rowHeight))
            let second = more ? ["£", "€", "$", "¢", "^", "°", "=", "{", "}", "\\"]
                              : ["@", "#", fa ? "﷼" : "$", "_", "&", "-", "+", "(", ")", "/"]
            rows.append((second.map(t), rowHeight))
            // Brackets and quotes read naturally for the language in use.
            let third = more ? ["%", "©", "®", "™", "✓", "[", "]"]
                             : fa ? ["*", "«", "»", ":", "؛", "!", "؟"] : ["*", "\"", "'", ":", ";", "!", "?"]
            let flip = Key(action: .page(more ? .symbols : .moreSymbols), label: more ? (fa ? "؟۱۲۳" : "?123") : "\u{200E}=\\<", weight: 1.5, special: true)
            rows.append(([flip] + third.map(t) + [back], rowHeight))
        }

        var bottom = [Key]()
        let letters = page == .letters
        bottom.append(Key(action: .page(letters ? .symbols : .letters),
                          label: letters ? (fa ? "؟۱۲۳" : "?123") : (fa ? "ابپ" : "ABC"), weight: 1.5, special: true))
        if globe { bottom.append(Key(action: .nextKeyboard, label: "", symbol: "globe", special: true)) }
        bottom.append(Key(action: .language, label: fa ? "EN" : "فا", weight: 1.1, special: true))
        bottom.append(Key(action: .text(fa ? "،" : ","), label: fa ? "،" : ",", alternates: fa ? ["؛", ":", "؟", "!"] : [";", ":", "?", "!"], special: true))
        bottom.append(Key(action: .space, label: fa ? "فارسی" : "English", weight: fa ? 3.5 : 4.7))
        if fa { bottom.append(Key(action: .halfSpace, label: "نیم‌فاصله", weight: 1.4, special: true)) }
        bottom.append(Key(action: .text("."), label: ".", alternates: fa ? ["؟", "!", "…", ":"] : ["?", "!", "…", ":"], special: true))
        bottom.append(Key(action: .enter, label: enter.label, symbol: enter.symbol, weight: 1.5, special: true))
        rows.append((bottom, rowHeight))

        var out = [Key](), y = 0.0
        for row in rows {
            let unit = (width - 2 * sideMargin) / row.keys.reduce(0) { $0 + $1.weight }
            var x = sideMargin
            for var k in row.keys {
                k.frame = CGRect(x: x, y: y, width: unit * k.weight, height: row.height)
                x += unit * k.weight
                if k.label.isEmpty && k.symbol == nil { continue }
                out.append(k)
            }
            y += row.height
        }
        return out
    }

    /// Nearest key, so touches between keys or at the edges are never lost.
    static func hit(_ p: CGPoint, in keys: [Key]) -> Int? {
        var best: (Int, Double)?
        for (i, k) in keys.enumerated() {
            let f = k.frame
            let dx = max(f.minX - p.x, 0, p.x - f.maxX), dy = max(f.minY - p.y, 0, p.y - f.maxY)
            let d = Double(dx * dx + dy * dy * 4)
            if d == 0 { return i }
            if d < best?.1 ?? 3600 { best = (i, d) }
        }
        return best?.0
    }
}

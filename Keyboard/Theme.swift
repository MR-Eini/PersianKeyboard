import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

struct Theme {
    let background, key, special, pressed, text, faint, accent, onAccent: UIColor
    static let light = Theme(background: UIColor(hex: 0xECEFF6), key: UIColor(hex: 0xFFFFFF), special: UIColor(hex: 0xD5DDEC),
                             pressed: UIColor(hex: 0xBFCBE0), text: UIColor(hex: 0x1B1D21), faint: UIColor(hex: 0x646A75),
                             accent: UIColor(hex: 0x2559B8), onAccent: UIColor(hex: 0xFFFFFF))
    static let dark = Theme(background: UIColor(hex: 0x1A1C20), key: UIColor(hex: 0x383B42), special: UIColor(hex: 0x282B31),
                            pressed: UIColor(hex: 0x555A65), text: UIColor(hex: 0xECEEF2), faint: UIColor(hex: 0xA3A9B5),
                            accent: UIColor(hex: 0xA9C5FA), onAccent: UIColor(hex: 0x10294F))

    static func font(_ size: CGFloat, medium: Bool = false) -> UIFont {
        UIFont(name: medium ? "Vazirmatn-Medium" : "Vazirmatn-Regular", size: size)
            ?? UIFont.systemFont(ofSize: size, weight: medium ? .medium : .regular)
    }
}

/// Saved in the extension's own container, so Full Access is not needed.
final class Settings {
    private let d = UserDefaults.standard
    init() {
        d.register(defaults: ["numberRow": true, "autocorrect": true, "learning": true, "sound": false, "preview": true, "appearance": 0, "size": 1])
    }
    var privateMode: Bool { get { d.bool(forKey: "privateMode") } set { d.set(newValue, forKey: "privateMode") } }
    var haptics: Bool { get { d.bool(forKey: "haptics") } set { d.set(newValue, forKey: "haptics") } }
    var hand: Int { get { d.integer(forKey: "hand") } set { d.set(newValue, forKey: "hand") } }
    var numberRow: Bool { get { d.bool(forKey: "numberRow") } set { d.set(newValue, forKey: "numberRow") } }
    var autocorrect: Bool { get { d.bool(forKey: "autocorrect") } set { d.set(newValue, forKey: "autocorrect") } }
    var learning: Bool { get { d.bool(forKey: "learning") } set { d.set(newValue, forKey: "learning") } }
    var sound: Bool { get { d.bool(forKey: "sound") } set { d.set(newValue, forKey: "sound") } }
    var preview: Bool { get { d.bool(forKey: "preview") } set { d.set(newValue, forKey: "preview") } }
    /// 0 follows the system, 1 light, 2 dark.
    var appearance: Int { get { d.integer(forKey: "appearance") } set { d.set(newValue, forKey: "appearance") } }
    /// 0 short, 1 normal, 2 tall.
    var size: Int { get { d.integer(forKey: "size") } set { d.set(newValue, forKey: "size") } }
    var english: Bool { get { d.bool(forKey: "english") } set { d.set(newValue, forKey: "english") } }
    var recentEmoji: [String] { get { d.stringArray(forKey: "recentEmoji") ?? [] } set { d.set(newValue, forKey: "recentEmoji") } }
}

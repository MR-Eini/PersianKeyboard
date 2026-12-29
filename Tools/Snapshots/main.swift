// Renders the real keyboard views in the iOS simulator and saves PNG files (used by CI).
import UIKit

final class Snapshots: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    private let width: CGFloat = 440

    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = UIViewController()
        w.makeKeyAndVisible()
        window = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.run(); print("done"); exit(0) }
        return true
    }

    private func run() {
        let url = Bundle.main.url(forResource: "lexicon", withExtension: "bin")!
        let lexicon = Lexicon(data: try! Data(contentsOf: url, options: .alwaysMapped))!
        let engine = Suggester(lexicon: lexicon, user: UserModel(url: nil))
        precondition(UIFont(name: "Vazirmatn-Regular", size: 12) != nil, "font not loaded")
        func words(_ typed: String) -> Suggestions { engine.suggest(typed: typed, previous: nil, autocorrect: true) }
        save("persian-light", keyboard(.persian, .letters, words("میروم"), .light))
        save("persian-dark", keyboard(.persian, .letters, words("هیدرولوزی"), .dark))
        save("symbols", keyboard(.persian, .symbols, Suggestions(items: engine.nextWords(after: "خیلی")), .light))
        save("english", keyboard(.english, .letters, Suggestions(items: ["hydro", "hydrology", "hydrogen"]), .light))
        save("emoji", panel(EmojiPanel(recent: [], theme: .light), .light))
        save("settings", panel(SettingsPanel(settings: Settings(), theme: .dark), .dark))
    }
    private var keysHeight: CGFloat { CGFloat(KeyLayout.height(numberRow: true, page: .letters, rowHeight: KeyLayout.rowHeight)) }

    private func frameView(_ s: Suggestions, _ theme: Theme) -> UIView {
        let v = UIView(frame: CGRect(x: 0, y: 0, width: width, height: 46 + keysHeight))
        v.backgroundColor = theme.background
        let bar = SuggestionBar(frame: CGRect(x: 0, y: 0, width: width, height: 46))
        bar.show(s, theme: theme)
        v.addSubview(bar)
        return v
    }
    private func keyboard(_ l: KeyLayout.Language, _ p: KeyLayout.Page, _ s: Suggestions, _ theme: Theme) -> UIView {
        let v = frameView(s, theme), k = KeyboardView(frame: CGRect(x: 0, y: 46, width: width, height: keysHeight))
        let row = p == .letters ? KeyLayout.rowHeight : (Double(keysHeight) - KeyLayout.bottomMargin) / 4
        k.show(KeyLayout.make(language: l, page: p, shifted: false, numberRow: true, globe: false, enter: ("", "return"),
                              width: Double(width), rowHeight: row), theme: theme)
        v.addSubview(k)
        return v
    }
    private func panel(_ p: UIView, _ theme: Theme) -> UIView {
        let v = frameView(Suggestions(), theme)
        p.frame = CGRect(x: 0, y: 46, width: width, height: keysHeight)
        v.addSubview(p)
        return v
    }
    private func save(_ name: String, _ v: UIView) {
        window!.rootViewController!.view.addSubview(v)
        v.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        let format = UIGraphicsImageRendererFormat(); format.scale = 3
        let image = UIGraphicsImageRenderer(bounds: v.bounds, format: format).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try! image.pngData()!.write(to: folder.appendingPathComponent(name + ".png"))
        v.removeFromSuperview()
    }
}
UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Snapshots.self))

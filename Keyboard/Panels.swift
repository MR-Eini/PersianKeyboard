import UIKit

final class EmojiPanel: UIView, UICollectionViewDataSource, UICollectionViewDelegate {
    var onPick: ((String) -> Void)?
    var onClose: (() -> Void)?
    var onDelete: (() -> Void)?
    private let grid: UICollectionView
    private let close = UIButton(type: .system), delete = UIButton(type: .system)
    private var tabs = [UIButton]()
    private var sections: [[String]]

    static let groups: [(icon: String, text: String)] = [
        ("😀", "😀😃😄😁😆😅😂🤣🥲☺️😊😇🙂🙃😉😌😍🥰😘😗😙😚😋😛😝😜🤪🤨🧐🤓😎🥸🤩🥳😏😒😞😔😟😕🙁☹️😣😖😫😩🥺😢😭😤😠😡🤬🤯😳🥵🥶😱😨😰😥😓🤗🤔🫣🤭🤫🤥😶😐😑😬🙄😯😦😧😮😲🥱😴🤤😪😵🤐🥴🤢🤮🤧😷🤒🤕🤑🤠😈👿👻💀👽🤖💩🎃😺😸😹😻😼😽🙀😿😾"),
        ("👍", "👋🤚🖐️✋🖖👌🤌🤏✌️🤞🫰🤟🤘🤙👈👉👆👇☝️👍👎✊👊🤛🤜👏🙌🫶👐🤲🤝🙏✍️💅🤳💪👂👃🧠👀👁️👄👶👧🧒👦👩🧑👨👵🧓👴🙍🙎🙅🙆💁🙋🙇🤦🤷👮👷💂👩‍⚕️👨‍⚕️👩‍🏫👨‍🏫👩‍🎓👨‍🎓👩‍💻👨‍💻👩‍🔬👨‍🔬👰🤵🤱🎅💃🕺🚶🏃👫👪"),
        ("❤️", "❤️🧡💛💚💙💜🖤🤍🤎💔❣️💕💞💓💗💖💘💝💯💢💥💫💦💨💬💭💤✅❌❓❗️⚠️🚫♻️🔴🟠🟡🟢🔵🟣⚫️⚪️✔️➕➖➗✖️♾️🔔🎵🎶"),
        ("🌹", "🐶🐱🐭🐹🐰🦊🐻🐼🐨🐯🦁🐮🐷🐸🐵🐔🐧🐦🐤🦆🦅🦉🐺🐴🦄🐝🦋🐌🐞🐢🐍🐙🐟🐬🐳🦈🐘🦒🐪🐑🐐🐈🐕🌵🎄🌲🌳🌴🌱🌿☘️🍀🍁🍂🍃🌾💐🌷🌹🥀🌺🌸🌼🌻🌞🌝🌚🌍🌎🌏🪐⭐️🌟✨⚡️🔥🌪️🌈☀️🌤️⛅️☁️🌧️⛈️❄️☃️💧🌊"),
        ("🍎", "🍏🍎🍐🍊🍋🍌🍉🍇🍓🍈🍒🍑🥭🍍🥥🥝🍅🍆🥑🥦🥒🌶️🌽🥕🧄🧅🥔🍞🥐🥖🧀🥚🍳🥓🥩🍗🍖🌭🍔🍟🍕🥪🌮🌯🥗🍝🍜🍲🍛🍣🍱🍚🍦🍰🎂🧁🍫🍬🍭🍩🍪🌰🥜🍯🥛☕️🫖🍵🥤🧃🍽️"),
        ("⚽️", "⚽️🏀🏈⚾️🎾🏐🏓🏸🥊🎿⛷️🏊🚴🏋️🧘🏆🥇🥈🥉🎫🎭🎨🎬🎤🎧🎹🥁🎸🎻🎲🎯🎮🧩🚗🚕🚌🚓🚑🚒🚚🚲🛵🚂🚆🚇🚊✈️🛫🛬🚀🚁⛵️🚢⚓️⛽️🚦🗺️🗽🏰🏟️🏖️🏝️🏔️⛰️🏕️🏠🏡🏢🏥🏦🏨🏫🕌🌃🌉"),
        ("💡", "⌚️📱💻⌨️🖥️🖨️📷📹🎥☎️📺⏰⌛️🔋🔌💡🔦💸💵💶💰💳💎🔧🔨⚙️🔬🔭📡💉💊🌡️🧪🧹🛒🎁🎈🎉🎊✉️📩📧📦📄📊📈📉📅📋📁📚📖🔖📎📐📏📌📍✂️🖊️✏️📝🔍🔒🔓🔑🕯️🇮🇷🇵🇱🇪🇺🇩🇪🇫🇷🇬🇧🇺🇸🇨🇦🇦🇺🇮🇹🇪🇸🇨🇭🇸🇪🇳🇱🇹🇷🏁🏳️🏴"),
    ]

    init(recent: [String], theme: Theme) {
        sections = [recent] + EmojiPanel.groups.map { $0.text.map { String($0) } }
        let flow = UICollectionViewFlowLayout()
        flow.itemSize = CGSize(width: 44, height: 44)
        flow.minimumInteritemSpacing = 2; flow.minimumLineSpacing = 2
        flow.sectionInset = UIEdgeInsets(top: 4, left: 8, bottom: 8, right: 8)
        grid = UICollectionView(frame: .zero, collectionViewLayout: flow)
        super.init(frame: .zero)
        semanticContentAttribute = .forceLeftToRight
        grid.backgroundColor = .clear
        grid.contentInsetAdjustmentBehavior = .never
        grid.dataSource = self; grid.delegate = self
        grid.register(EmojiCell.self, forCellWithReuseIdentifier: "e")
        addSubview(grid)
        close.setTitle("ابپ", for: .normal); close.titleLabel?.font = Theme.font(17, medium: true); close.tintColor = theme.text
        close.addAction(UIAction { [weak self] _ in self?.onClose?() }, for: .touchUpInside)
        delete.setImage(UIImage(systemName: "delete.left"), for: .normal); delete.tintColor = theme.text
        delete.accessibilityLabel = "حذف"
        delete.addAction(UIAction { [weak self] _ in self?.onDelete?() }, for: .touchUpInside)
        addSubview(close); addSubview(delete)
        for (i, g) in EmojiPanel.groups.enumerated() {
            let b = UIButton(type: .system)
            b.setTitle(g.icon, for: .normal); b.titleLabel?.font = UIFont.systemFont(ofSize: 20)
            b.addAction(UIAction { [weak self] _ in
                self?.grid.scrollToItem(at: IndexPath(item: 0, section: i + 1), at: .top, animated: false)
            }, for: .touchUpInside)
            addSubview(b); tabs.append(b)
        }
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let bar: CGFloat = 46, side: CGFloat = 58
        grid.frame = CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height - bar)
        let y = bounds.height - bar
        close.frame = CGRect(x: 0, y: y, width: side, height: bar)
        delete.frame = CGRect(x: bounds.width - side, y: y, width: side, height: bar)
        let w = (bounds.width - 2 * side) / CGFloat(tabs.count)
        for (i, b) in tabs.enumerated() { b.frame = CGRect(x: side + w * CGFloat(i), y: y, width: w, height: bar) }
    }
    func numberOfSections(in collectionView: UICollectionView) -> Int { sections.count }
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { sections[section].count }
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let c = collectionView.dequeueReusableCell(withReuseIdentifier: "e", for: indexPath)
        (c as? EmojiCell)?.label.text = sections[indexPath.section][indexPath.item]
        return c
    }
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        onPick?(sections[indexPath.section][indexPath.item])
    }
}

private final class EmojiCell: UICollectionViewCell {
    let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        label.font = UIFont.systemFont(ofSize: 31); label.textAlignment = .center
        contentView.addSubview(label)
    }
    required init?(coder: NSCoder) { fatalError("not used") }
    override func layoutSubviews() { super.layoutSubviews(); label.frame = contentView.bounds }
}

final class SettingsPanel: UIView {
    var onChange: (() -> Void)?
    var onClose: (() -> Void)?
    var onForget: (() -> Void)?
    private let scroll = UIScrollView()
    private var rows = [(title: UILabel, control: UIView)]()

    init(settings s: Settings, theme: Theme) {
        super.init(frame: .zero)
        addSubview(scroll)
        scroll.contentInsetAdjustmentBehavior = .never
        func row(_ title: String, _ control: UIView) {
            let l = UILabel(); l.text = title; l.font = Theme.font(16); l.textColor = theme.text; l.textAlignment = .right
            l.adjustsFontSizeToFitWidth = true
            scroll.addSubview(l); scroll.addSubview(control); rows.append((l, control))
        }
        func toggle(_ title: String, _ on: Bool, _ set: @escaping (Bool) -> Void) {
            let c = UISwitch(); c.isOn = on; c.onTintColor = theme.accent
            c.addAction(UIAction { [weak self, weak c] _ in set(c?.isOn ?? on); self?.onChange?() }, for: .valueChanged)
            c.accessibilityLabel = title
            row(title, c)
        }
        func choice(_ title: String, _ names: [String], _ now: Int, _ set: @escaping (Int) -> Void) {
            let c = UISegmentedControl(items: names); c.selectedSegmentIndex = now
            c.semanticContentAttribute = .forceLeftToRight
            c.accessibilityLabel = title
            c.addAction(UIAction { [weak self, weak c] _ in set(c?.selectedSegmentIndex ?? now); self?.onChange?() }, for: .valueChanged)
            row(title, c)
        }
        func button(_ title: String, _ name: String, _ run: @escaping () -> Void) {
            let b = UIButton(type: .system); b.setTitle(name, for: .normal); b.titleLabel?.font = Theme.font(16, medium: true)
            b.tintColor = theme.accent
            b.addAction(UIAction { [weak b] _ in run(); b?.setTitle("انجام شد", for: .normal) }, for: .touchUpInside)
            row(title, b)
        }
        button("تنظیمات کیبورد", "بازگشت") { [weak self] in self?.onClose?() }
        toggle("حالت خصوصی", s.privateMode) { s.privateMode = $0 }
        choice("تایپ یک‌دستی", ["چپ", "کامل", "راست"], s.hand + 1) { s.hand = $0 - 1 }
        toggle("لرزش کلید", s.haptics) { s.haptics = $0 }
        toggle("ردیف اعداد", s.numberRow) { s.numberRow = $0 }
        toggle("تصحیح خودکار", s.autocorrect) { s.autocorrect = $0 }
        toggle("یادگیری کلمات من", s.learning) { s.learning = $0 }
        toggle("نمایش بزرگ حرف", s.preview) { s.preview = $0 }
        toggle("صدای کلید", s.sound) { s.sound = $0 }
        choice("رنگ", ["خودکار", "روشن", "تیره"], s.appearance) { s.appearance = $0 }
        choice("ارتفاع", ["کوتاه", "معمولی", "بلند"], s.size) { s.size = $0 }
        button("واژه‌ها و ایموجی‌های اخیر", "پاک کردن") { [weak self] in self?.onForget?() }
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        scroll.frame = bounds
        let h: CGFloat = 48, m: CGFloat = 18
        for (i, r) in rows.enumerated() {
            let y = h * CGFloat(i), size = r.control.sizeThatFits(CGSize(width: bounds.width * 0.55, height: h))
            let w = r.control is UISegmentedControl ? bounds.width * 0.55 : max(size.width, 51)
            r.control.frame = CGRect(x: m, y: y + (h - size.height) / 2, width: w, height: size.height)
            r.title.frame = CGRect(x: m + w + 10, y: y, width: max(bounds.width - w - 2 * m - 10, 0), height: h)
        }
        scroll.contentSize = CGSize(width: bounds.width, height: h * CGFloat(rows.count) + 8)
    }
}

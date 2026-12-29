import SwiftUI

@main
struct PersianKeyboardApp: App {
    var body: some Scene {
        WindowGroup {
            SetupView()
                .environment(\.layoutDirection, .rightToLeft)
        }
    }
}

struct SetupView: View {
    @State private var text = ""
    @Environment(\.openURL) private var openURL

    private let steps = [
        "تنظیمات آیفون را باز کنید و به General و سپس Keyboard بروید.",
        "وارد Keyboards شوید و Add New Keyboard را بزنید.",
        "در فهرست، «کیبورد فارسی» را انتخاب کنید.",
        "هنگام تایپ، دکمهٔ کرهٔ زمین پایین صفحه را نگه دارید و همین کیبورد را برگزینید.",
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("کیبورد فارسی")
                    .font(.custom("Vazirmatn-Bold", size: 32))
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(steps, id: \.self) { step in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(Color.accentColor).frame(width: 7, height: 7)
                            Text(step).font(.custom("Vazirmatn-Regular", size: 17))
                        }
                    }
                }
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    Text("باز کردن تنظیمات")
                        .font(.custom("Vazirmatn-Medium", size: 17))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                Text("اینجا امتحان کنید")
                    .font(.custom("Vazirmatn-Medium", size: 17))
                TextEditor(text: $text)
                    .font(.custom("Vazirmatn-Regular", size: 19))
                    .frame(height: 150)
                    .padding(8)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.4)))
                Text("برای تایپ یک‌دستی، لرزش یا حالت خصوصی، روی چرخ‌دندهٔ کیبورد بزنید. علامت قفل یعنی یادگیری و نمایش واژه‌ها و ایموجی‌های شخصی متوقف است. برای قفل حروف بزرگ انگلیسی دو بار Shift را بزنید.")
                    .font(.custom("Vazirmatn-Regular", size: 15))
                Text("این کیبورد به اینترنت وصل نمی‌شود و به Full Access نیاز ندارد. کلماتی که یاد می‌گیرد فقط روی همین گوشی می‌ماند.")
                    .font(.custom("Vazirmatn-Regular", size: 14))
                    .foregroundColor(.secondary)
            }
            .padding(24)
        }
    }
}

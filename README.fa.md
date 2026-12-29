# کیبورد فارسی برای آیفون

[English](README.md)

## نصب بدون Xcode

در صفحهٔ [Actions](https://github.com/MR-Eini/PersianKeyboard/actions/workflows/build.yml) آخرین اجرای موفق را باز کنید و `PersianKeyboard-ipa` را دانلود کنید (باید وارد گیت‌هاب شده باشید).

فایل زیپ را باز کنید و `PersianKeyboard.ipa` را با برنامه‌ای مثل [Sideloadly](https://sideloadly.io/) روی ویندوز یا مک نصب کنید. افزونهٔ داخل برنامه (PlugIns) را حذف نکنید؛ خودِ کیبورد همان است.

با حساب رایگان اپل، امضای برنامه هر ۷ روز باید تازه شود.

## نصب با Xcode

پیش‌نیاز: مک با تراشهٔ Apple و macOS 26.6 یا جدیدتر برای Xcode 27 (رایگان، از App Store).

- فایل `PersianKeyboard.xcodeproj` را باز کنید.
- در Xcode به Settings و سپس Accounts بروید و با Apple Account خود وارد شوید.
- روی نام پروژه بزنید، بخش Signing & Capabilities. برای هر دو تارگت `PersianKeyboard` و `FarsiKeys`، گزینهٔ Team را روی حساب خودتان بگذارید.
- آیفون را با کابل وصل کنید، بالای پنجره آن را انتخاب کنید و دکمهٔ Run را بزنید.
- اگر آیفون Developer Mode خواست: Settings، سپس Privacy & Security، سپس Developer Mode.
- اگر پیام Untrusted Developer آمد: Settings، سپس General، سپس VPN & Device Management.
- فعال‌سازی: Settings، سپس General، سپس Keyboard، سپس Keyboards، سپس Add New Keyboard، و انتخاب «کیبورد فارسی».

اگر Xcode گفت شناسهٔ برنامه تکراری است، مقدار `BUNDLE` را در `Tools/make_project.py` عوض و اسکریپت را اجرا کنید.
با حساب رایگان، برنامه پس از ۷ روز باید دوباره با دکمهٔ Run نصب شود. با عضویت سالانهٔ Apple Developer این مدت حدود یک سال است.

## افزودن کلمه

کلمات را در `Tools/extra_words.txt` بنویسید و واژگان را دوباره بسازید:

    python3 Tools/build_dictionary.py SOURCES Keyboard/lexicon.bin

پوشهٔ `SOURCES` باید این فایل‌ها را داشته باشد:

| نام فایل | منبع |
|---|---|
| hazm_words.dat, verbs.dat, iverbs.dat | github.com/roshan-research/hazm (hazm/data/words.dat, verbs.dat, iverbs.dat) |
| fa_full.txt | github.com/hermitdave/FrequencyWords (content/2018/fa) |
| perdt_train, perdt_dev, perdt_test | github.com/UniversalDependencies/UD_Persian-PerDT |
| seraji_train, seraji_dev, seraji_test | github.com/UniversalDependencies/UD_Persian-Seraji |

## مجوز داده‌ها

hazm: MIT. FrequencyWords (محتوا)، UD_Persian-PerDT و UD_Persian-Seraji: CC BY-SA 4.0. فونت Vazirmatn: SIL OFL 1.1.
فایل `lexicon.bin` از این منابع مشتق شده است؛ در صورت انتشار عمومی، ذکر منبع و همان مجوز CC BY-SA 4.0 برای آن لازم است.

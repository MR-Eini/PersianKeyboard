# کیبورد فارسی آیفون، نسخهٔ ۱٫۱

[English](README.md) · [گزارش ساخت](https://github.com/MR-Eini/PersianKeyboard/actions/workflows/build.yml?query=branch%3Arelease%2Fios-1.1)

## نصب شخصی از مک

۱. از [دانلودهای رسمی اپل](https://developer.apple.com/download/all/) نسخهٔ سازگار Xcode را بگیرید. روی مک Intel با macOS Tahoe 26.2 یا بالاتر از سری 26، برای این پروژه Xcode 26.6 نسخهٔ Universal را انتخاب کنید. Xcode 27 فقط روی مک‌های Apple silicon اجرا می‌شود. در اولین اجرا مؤلفه‌های لازم برای iOS را نصب کنید.

۲. [سورس همین شاخه](https://github.com/MR-Eini/PersianKeyboard/archive/refs/heads/release/ios-1.1.zip) را روی مک بگیرید و از حالت فشرده خارج کنید. فایل `PersianKeyboard.xcodeproj` را باز کنید. در Xcode وارد Settings → Apple Accounts شوید و حساب اپل خودتان را اضافه کنید. حساب رایگان برای آزمایش شخصی کافی است.

۳. در نوار سمت چپ روی پروژهٔ آبی کلیک کنید. از قسمت TARGETS ابتدا `PersianKeyboard` و سپس `FarsiKeys` را انتخاب کنید. در هر دو، در بخش Signing & Capabilities گزینهٔ Automatically manage signing را فعال و همان Team را انتخاب کنید. اگر حساب رایگان دارید، نام آن با Personal Team مشخص می‌شود.

۴. اگر ثبت شناسه ممکن نشد، در همان صفحه برای برنامه یک Bundle Identifier یکتا و برای افزونه همان شناسه با پسوند `.keys` بگذارید. برای نمونه اگر شناسهٔ اصلی `com.myname.persiankeyboard7` است، شناسهٔ افزونه باید `com.myname.persiankeyboard7.keys` باشد. به جای myname مقدار یکتای خود را وارد کنید. برای نصب‌های بعدی شناسه‌ها را نگه دارید.

۵. آیفون را با کابل دیتا وصل کنید، قفل آن را باز و اتصال به مک خودتان را با Trust تأیید کنید. بالای Xcode طرح `PersianKeyboard` و آیفون واقعی را به عنوان مقصد انتخاب کنید. با ⌘R برنامه را اجرا کنید. در صورت درخواست، در Settings → Privacy & Security → Developer Mode حالت توسعه‌دهنده را روشن کنید، گوشی را دوباره راه‌اندازی و تأیید کنید. پس از آن دوباره ⌘R را بزنید. اگر گزینه پیدا نیست، اول اتصال و Pair شدن دستگاه را در Xcode بررسی کنید.

۶. در آیفون به Settings → General → Keyboard → Keyboards → Add New Keyboard بروید و «کیبورد فارسی» را انتخاب کنید. دسترسی کامل لازم نیست. در Notes با نگه داشتن دکمهٔ 🌐 به این کیبورد بروید. iOS در کادر رمز و برخی ورودی‌های تلفن کیبورد سیستم را نشان می‌دهد.

۷. مجوز نصب حساب رایگان بعد از هفت روز منقضی می‌شود. همان پروژه و همان Team و شناسه‌ها را نگه دارید و دوباره روی همان آیفون Run کنید. نیازی به حذف عادی برنامه پیش از تمدید ندارید.

[راهنمای اجرای برنامه](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) · [حساب رایگان](https://developer.apple.com/help/account/basics/about-your-developer-account/) · [حالت توسعه‌دهنده](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)

## استفاده و آزمون روی آیفون

- «میروم» را بنویسید و فاصله بزنید. با روشن بودن تصحیح خودکار باید «می‌روم» ببینید. با اولین حذف، املای اصلی برمی‌گردد.
- بعد از «تغییر » پیشنهاد «اقلیم» را بررسی کنید. پیشنهادهای جدید از چند ترکیب منتخب روزمره و علمی استفاده می‌کنند.
- برای تایپ یک‌دستی از چرخ‌دنده گزینهٔ چپ یا راست را بزنید. دکمهٔ کنار کلیدها کیبورد را به عرض کامل برمی‌گرداند. این حالت برای عرض ۳۹۰ تا ۶۰۰ پوینت فعال است.
- برای قفل حروف بزرگ در حالت انگلیسی دو بار سریع Shift و برای آزاد کردن آن یک بار Shift را بزنید. برای جابه‌جایی مکان‌نما انگشت را روی کلید فاصله بکشید.
- لرزش کلیدها اختیاری و پیش‌فرض خاموش است. عملکرد آن به دستگاه و تنظیمات سیستم بستگی دارد.
- یادگیری واژه‌ها در حالت عادی روشن است. با روشن کردن «حالت خصوصی» نماد قفل دیده می‌شود. در این حالت کیبورد از سابقهٔ شخصی واژه‌ها و ایموجی‌های اخیر استفاده نمی‌کند و موارد جدید را به آن‌ها اضافه نمی‌کند. داده‌های قبلی حذف نمی‌شوند. برای حذف آن‌ها در تنظیمات کیبورد «واژه‌ها و ایموجی‌های اخیر» را پاک کنید. این گزینه رفتار برنامهٔ مقصد یا سرویس‌های خود iOS را تغییر نمی‌دهد.

## خروجی ساخت خودکار

فایل `PersianKeyboard-ipa` در بخش Artifacts اجرای موفق GitHub Actions شامل برنامه و افزونهٔ بدون امضاست. برای نصب با Xcode از سورس بالا استفاده کنید. باز کردن IPA در Files باعث نصب نمی‌شود.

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

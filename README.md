# Persian Keyboard for iPhone

[راهنمای فارسی](README.fa.md) · [![Build](https://github.com/MR-Eini/PersianKeyboard/actions/workflows/build.yml/badge.svg)](https://github.com/MR-Eini/PersianKeyboard/actions/workflows/build.yml)

An offline Persian (Farsi) keyboard extension for iOS, written in Swift, with word suggestions, spelling correction and automatic half-spaces (ZWNJ). It makes no network connections and does not ask for Full Access.

| Persian, light | Persian, dark |
|---|---|
| ![Persian layout, light](docs/images/persian-light.png) | ![Persian layout, dark](docs/images/persian-dark.png) |

| Symbols | English |
|---|---|
| ![Symbols page](docs/images/symbols.png) | ![English layout](docs/images/english.png) |

| Emoji | Settings |
|---|---|
| ![Emoji panel](docs/images/emoji.png) | ![Settings panel](docs/images/settings.png) |

<img src="docs/images/setup.png" alt="Setup app" width="280">

The images are rendered from the app's own views in the iPhone 17 Pro Max simulator.

## Features

- About 311,000 Persian word forms: formal, colloquial, conjugated verbs, plurals, and some hydrology and academic terms
- Half-space correction: `میروم` becomes `می‌روم`, `کتابها` becomes `کتاب‌ها`
- Correction of single slips and sound-alike letters: `هیدرولوزی` becomes `هیدرولوژی`. One backspace restores what you typed
- Next-word suggestions, plus learning from your own typing, stored only on the device
- Dedicated half-space key, optional number row, long-press alternates, and cursor movement by sliding on the space bar
- English layout with suggestions from the iOS spell checker
- Emoji panel, light and dark themes, three heights

Swipe typing and voice typing are not included.

## Version 1.1

- Private mode pauses use and storage of personal word history and recent emoji. The lock replaces the settings icon while active. Existing history is retained until explicitly cleared. Normal learning is enabled by default.
- In portrait on wide phones (390–600 pt), use the keyboard settings to dock the keys to either side. Tap the side chevron to expand. Double-tap Shift for English Caps Lock. Optional key haptics are off by default and depend on device support.
- Added a small set of everyday and scientific phrase hints, guarded selection and mid-word edits, and a fallback for a missing or malformed dictionary. The extension includes a privacy manifest for local settings.
- Download [the 1.1 sources](https://github.com/MR-Eini/PersianKeyboard/archive/refs/heads/release/ios-1.1.zip) for Xcode. The GitHub Actions IPA is unsigned and needs signing before installation. It includes the FarsiKeys extension, which must be preserved.

## Install with Xcode

Use a Mac with Xcode and an Apple Account. For Intel Macs running macOS Tahoe 26.2–26.x, choose Xcode 26.6 Universal from [Apple Developer Downloads](https://developer.apple.com/download/all/). The project targets iOS 16 or later.

1. Clone this repository and open `PersianKeyboard.xcodeproj`.
2. Under **Signing & Capabilities**, choose your Team for both targets, `PersianKeyboard` and `FarsiKeys`.
3. Connect your iPhone, select it, and press **Run**. If asked, turn on Developer Mode on the iPhone.
4. On the iPhone, open **Settings > General > Keyboard > Keyboards > Add New Keyboard** and choose «کیبورد فارسی».

If the bundle identifier is taken, choose a unique app identifier in Signing & Capabilities and use the same value plus `.keys` for FarsiKeys. With a free Apple Account the app must be reinstalled every 7 days; paid membership extends this to about a year.

## How it works

| Path | Contents |
|---|---|
| `App/` | Setup app (SwiftUI) |
| `Keyboard/` | Keyboard extension (UIKit) and `lexicon.bin` |
| `Keyboard/Lexicon.swift`, `Suggester.swift` | Memory-mapped word list, fuzzy search, ranking |
| `Keyboard/Typist.swift` | Editing rules: commit, correct, undo, half-space |
| `Tests/` | Command-line tests of the engine and editing rules |
| `Tools/` | Dictionary builder, project generator, screenshot renderer |

The Build workflow runs engine tests, compiles for iPhone without signing, and renders simulator screenshots on tracked code changes. The example screenshots above show the original design. A physical-device check is still needed.

### Rebuilding the dictionary

Add words to `Tools/extra_words.txt`, then run:

    python3 Tools/build_dictionary.py SOURCES Keyboard/lexicon.bin

`SOURCES` is a folder holding the files listed in [README.fa.md](README.fa.md#افزودن-کلمه).

## Limitations

- No word list covers all of Persian. Part of the vocabulary comes from film subtitles, so some misspellings and names are included.
- Next-word data comes from about 35,000 mostly formal sentences, so predictions are basic until the keyboard has learned from you.
- The code has been built and rendered in the simulator, but typing across apps on a physical iPhone has not yet been tested systematically.

## Data and licences

`Keyboard/lexicon.bin` is adapted from the sources below (normalised, merged, filtered and re-scored) and is distributed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

| Source | Licence |
|---|---|
| [hazm](https://github.com/roshan-research/hazm), word and verb lists, © 2013 Alireza Nourian | MIT ([text](docs/hazm-LICENSE.txt)) |
| [FrequencyWords](https://github.com/hermitdave/FrequencyWords), Persian 2018 list by Hermit Dave | CC BY-SA 4.0 |
| [UD_Persian-PerDT](https://github.com/UniversalDependencies/UD_Persian-PerDT) | CC BY-SA 4.0 |
| [UD_Persian-Seraji](https://github.com/UniversalDependencies/UD_Persian-Seraji) | CC BY-SA 4.0 |

The [Vazirmatn](https://github.com/rastikerdar/vazirmatn) font is under the [SIL Open Font License 1.1](Fonts/OFL.txt). No licence has been chosen yet for the source code.

This project is not affiliated with Google or Apple.

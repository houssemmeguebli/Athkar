<div align="center">

<img src="assets/icons/Icon — Classic Crescent@1x.png" width="100" alt="أذكاري logo" />

# أذكاري · Athkar

**An Arabic-first Islamic companion app: adhkar, Quran, Hadith, prayer times, Qibla and tasbih in one place.**

*Built with Flutter, Riverpod, Hive and go_router, with a full RTL interface and a light (Classic) and dark (Modern) theme.*

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.7+-0175C2?logo=dart)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)](#)
[![License](https://img.shields.io/badge/License-MIT-green)](#-license)

</div>

---

## 📑 Contents

- [Screenshots](#-screenshots)
- [Features](#-features)
- [Tech stack](#-tech-stack)
- [Project structure](#-project-structure)
- [Getting started](#-getting-started)
- [Building for release](#-building-for-release)
- [Permissions](#-permissions)
- [Data sources and credits](#-data-sources-and-credits)
- [Contributing](#-contributing)
- [License](#-license)

---

## 📸 Screenshots

| Home | Quran memorization | Hadith | Tasbih |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/home.png" width="180" /> | <img src="docs/screenshots/hifz.png" width="180" /> | <img src="docs/screenshots/hadith.png" width="180" /> | <img src="docs/screenshots/tasbih.png" width="180" /> |

| Forty Nawawi journey | Qibla compass | Native splash |
|:---:|:---:|:---:|
| <img src="docs/screenshots/hadith-forty.png" width="180" /> | <img src="docs/screenshots/qibla.png" width="320" /> | <img src="docs/screenshots/splash.png" width="280" /> |

> Screenshots are rendered previews of the real Flutter widgets and may differ slightly from a device.

---

## ✨ Features

### 🏠 Home (adhkar library)

The home page is a redesigned dashboard built around the adhkar library.

- **Greeting header** that changes between morning and evening, with today's **Hijri date** (tabular Kuwaiti algorithm, may differ by ±1 day from moon sighting).
- **Next prayer card** with a live countdown, based on the saved location and calculation method.
- **Quick access row** to Quran, Hadith, Tasbih, personal adhkar and the Qibla compass.
- **Dhikr of the day** card with a one-tap start.
- **حلقة التسبيح** widget: a tap-to-count tasbih ring right on the home page. Every tap also counts toward the Tasbih page's daily total and stats.
- **Morning and evening featured cards** that highlight the adhkar for the current time of day.
- **Adhkar library** organized into 10+ sections: morning, evening, sleep and waking, prayer and wudu, istighfar and tasbih, protection and relief, home, food and clothing, travel and nature, Hajj and Umrah, general du'as and occasions.
- **Search** across all adhkar and du'as.
- Each dhikr shows its text, repeat count, source, and where available transliteration, meaning and **audio playback**.

### 📖 Quran

- **Mushaf reader for two riwayat: Hafs and Qalun.**
  - Hafs is powered by `quran_library` (real mushaf pages, index by surah, juz and hizb, search, tafsir sheet and selectable Quran fonts).
  - Qalun text is loaded from the KFGQPC Qalun data (fawazahmed0/quran-api, with fallbacks).
- **Full-screen reading**: readers open above the bottom bar for a distraction-free mushaf.
- **Zoom** with pinch gestures or the on-screen zoom buttons.
- **Bookmarks** with a jump straight to the bookmarked page, plus "continue reading".
- **Audio recitation**
  - Surah-by-surah listening with many reciters, background playback, a global mini player, and per-surah downloads for offline listening.
  - Ayah-by-ayah playback for Qalun with correct timing. MP3Quran's Qalun timings use Madani numbering (6214 ayahs) while the text uses Hafs numbering (6236), so the app converts between them (`qaloon_ayah_numbering.dart`, data from quran-meta).
- **Release-build audio fix**: R8/ProGuard keep rules for `audio_service`, Media3/ExoPlayer and `connectivity_plus` so streaming works in release builds, not only in debug.

### 🧠 Hifz (memorization and review)

Opened from the **الحفظ** button in the Quran hub. Works with Hafs and Qalun.

- Pick a surah and an ayah range to memorize (short daily portions of 3 to 10 ayahs are suggested), with repeat-listening options.
- Practice on the **real mushaf page**: Hafs pages are drawn line by line from the mushaf layout with the bundled Hafs font, and ayahs can be hidden to test recall. Qalun pages flow per page like the Qalun reader.
- Listen to each ayah, reveal it, then grade your recall. Difficult ayahs can be repeated before finishing.
- **Spaced repetition** (SM-2 style scheduler) decides what is due for review each day.
- Progress is stored locally in Hive.

### 📜 Hadith

A redesigned Hadith section with three tabs: **تعلّم** (learn), **الكتب** (books) and **محفوظاتي** (saved).

- **Hadith of the day** with grade, source, explanation (شرح), lessons (فوائد) and word meanings, from HadeethEnc.com.
- **Learn by topic**: browse explained hadiths by category.
- **Forty Nawawi journey**: a guided path through an-Nawawi's 40 hadiths, with memorization mode and progress tracking.
- **Books**: read the major hadith collections (the nine books and more) with search.
- **Saved**: favorites and study status (understood / memorized).
- Only sourced text and grades are shown; nothing is generated.

### 📿 Tasbih

A redesigned electronic tasbih.

- Large **counter** with a progress ring and target counts.
- **Daily goal** and **streaks** (consecutive days meeting the goal).
- **Stats**: today's total, lifetime total and a 7-day chart.
- **Guided sets** (sequences of adhkar to complete in order) with saved progress.
- **أذكاري**: your own tasbih phrases with custom targets.
- **Suggested adhkar** with their virtues, sourced from Sahih al-Bukhari and Sahih Muslim.

### 🕌 Prayer times

- Prayer times calculated on-device with the `adhan` package.
- Location by **GPS** or by **picking a city** from a bundled list.
- 10 calculation methods (Muslim World League, Umm al-Qura, Egyptian, Dubai, Qatar, Kuwait, Turkey, Karachi, ISNA, Singapore) and Asr madhab (Shafi'i/majority or Hanafi).
- Optional **prayer time notifications**.

### 🧭 Qibla compass

- Qibla bearing and distance to Makkah from your location (GPS or chosen city).
- Live compass with "turn left / turn right" guidance and an aligned state.
- **Magnetic declination correction** using the World Magnetic Model (WMM2025, valid to 2030) so Android's magnetic heading is turned into true north.
- Low-accuracy warning with a **calibration guide** (figure-8 motion), and clear messages when a device has no compass or location is off.

### ✏️ Personal adhkar

- Add, edit and delete your own adhkar with Arabic text, translation, transliteration, repeat count and category.

### 🔔 Reminders and full-screen dhikr

- Scheduled dhikr **reminders** at a chosen interval, with **quiet hours** and a choice of categories.
- On Android, a dhikr can appear as a **full-screen overlay above other apps**.
- Full-screen dhikr display with a repeat counter, in Classic (light) or Modern (dark) style.

### 🎨 Design

- **Animated native splash**: crescent inside a gold eight-point star (Rub el Hizb). Android 12+ uses an animated vector icon; older Android and iOS use a static image of the same design.
- **Two themes**: Classic (light, teal `#1A5C57` with gold `#D4A853`, Tajawal) and Modern (dark, gold `#C9A227`, Inter). Amiri is used for Arabic religious text.
- **Arabic-first, full RTL** layout with Western digits (1, 2, 3) throughout.

---

## 🛠 Tech stack

| Area | Package |
|---|---|
| UI | Flutter, Material 3 |
| State management | [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) |
| Routing | [go_router](https://pub.dev/packages/go_router) |
| Local storage | [hive](https://pub.dev/packages/hive), [shared_preferences](https://pub.dev/packages/shared_preferences) |
| Quran | [quran_library](https://pub.dev/packages/quran_library) |
| Prayer times | [adhan](https://pub.dev/packages/adhan), [geolocator](https://pub.dev/packages/geolocator), [timezone](https://pub.dev/packages/timezone) |
| Compass | [flutter_compass](https://pub.dev/packages/flutter_compass) |
| Notifications | [awesome_notifications](https://pub.dev/packages/awesome_notifications) |
| Splash and icons | [flutter_native_splash](https://pub.dev/packages/flutter_native_splash), [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons) |
| Code generation | hive_generator, riverpod_generator, build_runner |

---

## 🗂 Project structure

```
lib/
├── main.dart                 # init Hive, seed adhkar, Quran, notifications, splash
├── app.dart                  # MaterialApp + theme
├── core/
│   ├── audio/                # dhikr audio playback
│   ├── database/             # Hive setup and adhkar seeding
│   ├── localization/         # Arabic UI strings (AppStrings)
│   ├── notifications/        # scheduled reminders
│   ├── overlay/              # Android overlay, exact alarms, battery settings
│   ├── router/               # go_router routes
│   ├── theme/                # colors, typography, theme extension
│   ├── utils/                # Hijri date
│   └── widgets/              # shared UI (cards, layout, bottom navigation)
└── features/
    ├── dhikr_library/        # home page and adhkar library
    ├── custom_dhikr/         # personal adhkar
    ├── fullscreen_display/   # full-screen dhikr (classic / modern)
    ├── quran/                # hub, Hafs and Qalun readers, audio, tafsir, fonts
    ├── hifz/                 # memorization and spaced-repetition review
    ├── hadith/               # learn / books / saved, Forty Nawawi, HadeethEnc
    ├── tasbih/               # counter, goals, streaks, stats, sets
    ├── salat/                # prayer times and notifications
    ├── qibla/                # Qibla compass and WMM declination
    ├── scheduler/            # reminder scheduling logic
    └── settings/             # app settings

assets/
├── data/                     # azkar.json, cities.json
├── fonts/                    # Amiri, Tajawal, Inter
├── icons/                    # app icon
└── splash/                   # splash logo and branding
```

Hive boxes include the adhkar library, `hifz` (memorization progress) and `hadith_learn` (favorites, study status and API cache). Tasbih and prayer settings use SharedPreferences.

---

## 🚀 Getting started

### Prerequisites

- Flutter SDK with Dart `^3.7`
- Android SDK (minSdk 24) and/or Xcode for iOS
- An internet connection on first use for Quran audio, Qalun text and Hadith content

### Run

```bash
git clone https://github.com/houssemmeguebli/Athkar.git
cd Athkar
flutter pub get
flutter run
```

### Code generation

If you change Hive models or Riverpod generators:

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Splash and icons

```bash
dart run flutter_native_splash:create
dart run flutter_launcher_icons
```

> Re-running `flutter_native_splash:create` rewrites the Android 12 styles in `values-v31` / `values-night-v31`. Afterwards, set `windowSplashScreenAnimatedIcon` back to `@drawable/splash_animated` to keep the animated splash.

---

## 📦 Building for release

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

Android release builds use R8 with `android/app/proguard-rules.pro`. Keep those rules when changing audio or network plugins, otherwise Quran audio can fail in release while working in debug. Audio errors are logged under the `[QuranAudio]` tag in logcat.

---

## 🔐 Permissions

| Permission | Purpose |
|---|---|
| `INTERNET`, `ACCESS_NETWORK_STATE` | Quran audio, Qalun text, Hadith content |
| Location (when in use) | Prayer times and Qibla direction |
| Notifications | Dhikr reminders and prayer alerts |
| `SYSTEM_ALERT_WINDOW` (Android) | Show a dhikr above other apps |
| `SCHEDULE_EXACT_ALARM` (Android) | Deliver reminders on time when the app is closed |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (Android) | Keep reminders working in the background |

On iOS, `NSLocationWhenInUseUsageDescription` is set in `Info.plist` for prayer times and the Qibla.

---

## 🙏 Data sources and credits

| Source | Used for |
|---|---|
| [HadeethEnc.com](https://hadeethenc.com) | Explained hadiths: hadith of the day, topics, شرح, فوائد, word meanings and grades. Credit to HadeethEnc.com is shown in the app as its terms require. |
| [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api) | Forty Nawawi text with an-Nawawi's own takhrij |
| [AhmedBaset/hadith-json](https://github.com/AhmedBaset/hadith-json) | Hadith books (the nine books and more) |
| [quran_library](https://pub.dev/packages/quran_library) | Hafs mushaf pages, fonts, tafsir, search and surah audio |
| [fawazahmed0/quran-api](https://github.com/fawazahmed0/quran-api) / KFGQPC | Qalun Quran text |
| [MP3Quran](https://mp3quran.net) | Qalun reciters, surah audio and ayah timings |
| [quran-meta](https://www.npmjs.com/package/quran-meta) | Ayah numbering data to map Hafs and Qalun ayahs |
| [adhan](https://pub.dev/packages/adhan) | Prayer time calculation |
| [World Magnetic Model (NOAA/NCEI)](https://www.ncei.noaa.gov/products/world-magnetic-model) | Magnetic declination for the Qibla compass |
| [Amiri](https://www.amirifont.org), [Tajawal](https://fonts.google.com/specimen/Tajawal), [Inter](https://rsms.me/inter/) | Fonts |

May Allah reward everyone who made these resources freely available.

---

## 🤝 Contributing

Issues and pull requests are welcome. Please open an issue first to discuss larger changes. Religious content must come from a cited source; please do not add hadith text, gradings or virtues without one.

---

## 📄 License

This project is licensed under the MIT License. Third-party data and fonts keep their own licenses and terms.

---

<div align="center">
  <sub>Built with ❤️ for the Muslim community</sub>
</div>

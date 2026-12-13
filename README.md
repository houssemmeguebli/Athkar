<div align="center">

<img src="assets/icons/Icon — Classic Crescent@1x.png" width="100" alt="أذكاري logo" />

# أذكاري

**Your daily Islamic dhikr & du'a companion**

*A beautifully crafted Flutter app for morning & evening adhkar, Quran reading, tasbih, and scheduled reminders — built with a clean architecture and a polished dual-theme UI.*

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart)](https://dart.dev)
[![License](https://img.shields.io/badge/License-MIT-green)](#license)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)](#)

</div>

---

## ✨ Features

- **📚 Dhikr Library** — Curated collection of authentic adhkar and du'as organized into 10+ categories (morning, evening, prayer, sleep, travel, hajj, and more)
- **🌙 Fullscreen Dhikr Display** — Immersive fullscreen view with repeat counter, available in Classic (light) and Modern (dark) themes
- **📖 Quran** — Full Mushaf reader with bookmarks, surah/juz/hizb index, search, and audio playback for all surahs
- **📿 Digital Tasbih** — Tap-to-count tasbih with custom phrases, target counts, and daily totals
- **✏️ Custom Dhikr** — Add, edit, and organize your own personal adhkar
- **🔔 Smart Reminders** — Scheduled notifications at a configurable interval with quiet hours support; shows dhikr as a fullscreen overlay above all apps (Android)
- **🎨 Dual Theme** — Classic warm teal theme (light) and Modern dark gold theme, switchable from settings
- **🌐 Arabic-first UI** — Full RTL layout, Arabic typography with Amiri, Tajawal, and Inter fonts

---

## 📱 Screens

| Library | Quran | Tasbih | Settings |
|---------|-------|--------|----------|
| Categorized adhkar with morning & evening hero cards | Full Mushaf with bookmarks & audio | Digital counter with custom phrases | Theme, reminders, quiet hours & permissions |

---

## 🏗️ Architecture

```
lib/
├── core/
│   ├── database/        # Hive local storage & seeding
│   ├── notifications/   # Awesome Notifications scheduling
│   ├── overlay/         # Fullscreen overlay service (Android)
│   ├── router/          # GoRouter navigation
│   ├── theme/           # AppColors, AppTheme, AppThemeExtension
│   └── widgets/         # Shared UI components
└── features/
    ├── dhikr_library/   # Adhkar categories & search
    ├── custom_dhikr/    # User-created adhkar
    ├── quran/           # Quran reader, audio & search
    ├── tasbih/          # Digital tasbih counter
    ├── scheduler/       # Reminder scheduling logic
    ├── fullscreen_display/ # Immersive dhikr screen
    └── settings/        # App preferences
```

**Key packages:**
- [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) — state management
- [go_router](https://pub.dev/packages/go_router) — declarative routing
- [hive](https://pub.dev/packages/hive) — fast local storage
- [awesome_notifications](https://pub.dev/packages/awesome_notifications) — fullscreen intent notifications
- [quran_library](https://pub.dev/packages/quran_library) — Quran data, reader & audio

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK `^3.7`
- Android SDK (API 21+) or Xcode for iOS

### Run

```bash
git clone https://github.com/<your-username>/athkar.git
cd athkar
flutter pub get
flutter run
```

### Android permissions

The app requests the following permissions at runtime:

| Permission | Purpose |
|-----------|---------|
| `SYSTEM_ALERT_WINDOW` | Show dhikr overlay above other apps |
| `SCHEDULE_EXACT_ALARM` | Deliver reminders at precise times |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | Keep reminders active in background |

---

## 🎨 Themes

| Classic | Modern |
|---------|--------|
| Warm teal `#0F3D3A` background | Near-black `#0A0B0D` background |
| Gold accent `#D4A853` | Gold accent `#C9A227` |
| Light & readable | Dark & immersive |

Switch between themes from **Settings → مظهر الشاشة الكاملة**.

---

## 📦 Build

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome. Please open an issue first to discuss what you'd like to change.

---

## 📄 License

This project is licensed under the MIT License.

---

<div align="center">
  <sub>Built with ❤️ for the Muslim community</sub>
</div>

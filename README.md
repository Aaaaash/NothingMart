# Nothing Mart · 无事便利店

**Log what you skipped today. Print a useless thermal receipt.**

An offline-first, completely free iOS anti-todo app built with SwiftUI, WidgetKit, and CoreHaptics. No accounts, no subscriptions, no in-app purchases, no backend.

![Nothing Mart — English Screens](docs/en-overview.png)

![无事便利店 — Simplified Chinese Screens](docs/zh-overview.png)

## What It Does
- **Today's Don't-Do Shelf**: Pick from 180 deadpan items (English & Simplified Chinese), log custom ones, shuffle unselected cards, or comp the whole shelf.
- **Thermal Receipt Printout**: Recessed printer slot with incremental paper-feed animation, CoreHaptics ratchet feedback, serrated tear edge, deterministic barcode, and tag/time-aware verdicts.
- **Friend Mode**: Stamp a receipt for a friend with a custom guest name and note.
- **Receipt Wall (Pinboard Archive)**: Staggered 2-column thermal receipt pinboard with translucent washi tape & pinhole accents, anti-hustle ledger totals (zero streaks/calendar gaps), single-receipt tear-off, and 1-tap `SHARE WALL` poster export.
- **All Skins & Features Free**: Four receipt skins (`Daylight Mart`, `3AM Mart`, `Cyber Mart`, `Corner Store`), custom clerk & store names, 100-receipt wall archive, and Home Screen widgets—all free.

## Project Layout
```text
NothingMart/
├── Shared/                   # AppLanguage (L10n) & WidgetSnapshot shared across targets
├── NothingMart/
│   ├── Models/               # Codable copy bank, DayState, ReceiptPresentation
│   ├── Theme/                # Paper/ink tokens & 4 receipt skins
│   ├── Services/             # RegisterStore, CopyBankLoader, HapticsEngine, ReceiptExporter
│   ├── Views/                # HomeShelfView, ReceiptSheetView, AddOwnSheetView, SettingsView, ReceiptDrawerView
│   └── Resources/            # EN/ZH copy banks (180 items + 70 verdicts each), Light/Dark 1024px App Icons
├── NothingMartWidget/        # WidgetKit extension (Small + Medium)
└── NothingMartTests/         # XCTest suite for RegisterStore & bilingual switching
```

## Quick Start
1. Open `NothingMart.xcodeproj` in Xcode 16+ (Swift 6, iOS 17.0+ deployment target).
2. Run unit tests (`Cmd + U`) or launch the `NothingMart` scheme on an iPhone Simulator.
3. Before device/TestFlight builds, configure your Apple Developer Team in **Signing & Capabilities** for both `NothingMart` (`com.baoxubing.nothingmart`) and `NothingMartWidget` (`com.baoxubing.nothingmart.widget`) with App Group `group.com.baoxubing.nothingmart.shared`.

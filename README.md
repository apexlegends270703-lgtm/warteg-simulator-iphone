# Warteg Mod Lab (iOS)

Native iOS research and economy value analysis toolkit built with **Swift 5**, **SwiftUI**, **SwiftData**, **CryptoKit**, **UniformTypeIdentifiers**, and read-only **SQLite3** — designed for **non-jailbroken iPhones**.

> **Sandbox Compliance Notice:** Target game (**Original Warteg Simulator** on the App Store) is a third-party sandboxed app. Warteg Mod Lab never accesses private app containers, memory, or injects code. Whenever no official export/API is available, it explicitly displays:
>
> `"Direct game integration unavailable on this device."`

## Modules

- **AppCore** — Dark navy/charcoal theme, SwiftData models (`EconomyDataset`, `ModificationRecord`, `BackupRecord`), `NumericValidator`, `CurrencyFormatter`, `CryptoIntegrityService`, 6-tab navigation.
- **IntegrationLayer** — Abstraction protocol for official game exports/APIs, user-authorized imports, and manual observations.
- **Dashboard** — Total Assets, Cash/Bank overview, Economy Statistics, Last Modification, Data Source & Health status (`TEST DATA` badge).
- **ValueEditor** — Independent editing for `cash`, `bank`, `income`, `expenses`, computed `total_assets`, search, preview, validation, and undo.
- **GameInspector** — Read-only parser for **JSON**, **CSV** (RFC-4180), and **SQLite** (`SQLITE_OPEN_READONLY`), recursive tree viewer, numeric search, and before/after diffing.
- **DataAnalyzer** — Asset allocation ratios and pure SwiftUI 7/30/90-day net flow projections.
- **HistoryManager** — Full modification audit trail with filter, search, and per-entry revert.
- **BackupManager** — SHA-256 verified local backups, tamper detection, restore, delete, JSON import/export.
- **Settings** — Integration channel status, backup manager navigation, dataset reset, and sandbox transparency.

## Automated CI (GitHub Actions — macOS Xcode)

Workflow [`.github/workflows/ios-ci.yml`](.github/workflows/ios-ci.yml) runs on `macos-15`:
1. Compiles and runs all **`XCTest`** suites (`WartegModLabTests`) on the latest available iPhone Simulator.
2. Builds the Release `iphoneos` (ARM64) app bundle without signing.
3. Packages and uploads **`WartegModLab-unsigned.ipa`** and **`WartegModLab-TestResults`** as downloadable artifacts.

## Documentation

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — MVVM & persistence technical architecture
- [docs/IPHONE_BUILD_VALIDATION.md](docs/IPHONE_BUILD_VALIDATION.md) — macOS Xcode build & physical iPhone checklist
- [docs/WINDOWS_IPHONE13_GUIDE.md](docs/WINDOWS_IPHONE13_GUIDE.md) — Step-by-step guide for Windows (ASUS) + GitHub Actions + iPhone 13
- [docs/MILESTONES.md](docs/MILESTONES.md) — Milestones 1–7 summary (Milestone 8 Android is held until iPhone passes)

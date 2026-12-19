# Warteg Mod Lab — iOS Technical Architecture

## Overview

**Warteg Mod Lab** is a native iOS (Swift 5, SwiftUI, SwiftData) game economy research toolkit targeting authorized local datasets and user-selected files on **non-jailbroken iPhones**.

It uses **MVVM** with `@Observable` view models, strict iOS sandbox compliance, and zero third-party package dependencies.

## Sandbox & Integration Honesty

The target game (**Original Warteg Simulator** on the Apple App Store) is a third-party sandboxed application. Warteg Mod Lab:

- Does **not** access another app's private container, files, databases, or memory.
- Does **not** inject code or attempt to bypass iOS security boundaries.
- Explicitly displays **`"Direct game integration unavailable on this device."`** whenever direct live integration is absent.
- Clearly labels seeded and bundled sample datasets as **`TEST DATA`**.

## Module Breakdown

```text
WartegModLab/
├── App/
│   └── WartegModLabApp.swift            # @main entry point, SwiftData container, dark nav appearance
├── Assets.xcassets/                     # AppIcon (1024x1024 slot) & AccentColor (#3B82F6)
├── Info.plist                           # Dark UI default, file sharing, orientation config
├── SampleData/
│   ├── sample_warteg_economy.json       # Bundled test JSON dataset (labeled TEST DATA)
│   └── sample_warteg_ledger.csv         # Bundled test CSV ledger (labeled TEST DATA)
└── Modules/
    ├── AppCore/                         # Theme, SwiftData models, validation, formatting, CryptoKit, navigation
    ├── IntegrationLayer/                # Provider protocol, honest availability reporting, banner view
    ├── Dashboard/                       # Home overview, assets bar, stats, health & source status
    ├── ValueEditor/                     # Search, independent field editing, preview, validation, undo
    ├── GameInspector/                   # JSON, CSV (RFC-4180), SQLite (read-only) parser & diff engine
    ├── DataAnalyzer/                    # Asset allocation, expense ratio, pure SwiftUI projection chart
    ├── HistoryManager/                  # Audit log viewer, search, action filters, field revert
    ├── BackupManager/                   # SHA-256 verified local backups, JSON import/export, restore
    └── Settings/                        # Backup nav, integration channels, reset controls, transparency
```

## Persistence Schema (SwiftData)

| Model | Purpose | Key Fields |
|---|---|---|
| `EconomyDataset` | Active local economy dataset | `id`, `name`, `cash`, `bank`, `income`, `expenses`, `isTestData`, `sourceLabel`, `createdAt`, `updatedAt` |
| `ModificationRecord` | Immutable-style audit trail for every mutation | `id`, `timestamp`, `fieldName`, `fieldKey`, `previousValue`, `newValue`, `datasetName`, `note`, `actionType` |
| `BackupRecord` | Local JSON snapshot with cryptographic digest | `id`, `label`, `createdAt`, `payloadJSON`, `sha256Digest`, `datasetName`, `cashSnapshot`, `bankSnapshot`, `isTestData` |

`total_assets` is always computed deterministically as `cash + bank` to prevent drift.

## Cryptographic Integrity (CryptoKit)

`CryptoIntegrityService` computes lowercase hexadecimal **SHA-256** digests over every backup payload (`payloadJSON`) and every inspected file. Before any restore executes in `BackupService.restoreBackup(...)`, the digest is recomputed and compared:

- **Match**: Restore proceeds, dataset updates, and `"restore"` records are appended to `ModificationRecord`.
- **Mismatch**: Restore aborts immediately with `BackupError.integrityCheckFailed`.

## Data Inspector Pipeline

1. **Authorization**: Files are selected via SwiftUI `.fileImporter` using security-scoped resource access (`startAccessingSecurityScopedResource` / `stopAccessingSecurityScopedResource`).
2. **Parsing**:
   - **JSON**: `JSONInspectorParser` builds a recursive `InspectorNode` tree and flattened dot-path `KeyValueEntry` list, distinguishing booleans from numeric values via `CFBooleanGetTypeID()`.
   - **CSV**: `CSVInspectorParser` implements an RFC-4180 aware state machine supporting quoted commas, escaped quotes (`""`), and CRLF/LF newlines.
   - **SQLite**: `SQLiteInspectorParser` links `libsqlite3.tbd` and opens databases strictly with `SQLITE_OPEN_READONLY`, enumerating `sqlite_master` tables, `PRAGMA table_info`, row counts, and up to 100 sample rows per table.
3. **Comparison**: `GameInspectorViewModel.compare(before:after:)` computes `ADDED`, `REMOVED`, `MODIFIED`, and `SAME` diffs across flattened paths.

## Navigation Architecture

iPhone-first 6-tab custom dark bottom bar (`RootTabView`) keeping every required destination directly reachable in one tap without falling into UIKit's 5-tab "More" overflow:

1. **Home** (`DashboardView`)
2. **Inspector** (`GameInspectorView`)
3. **Editor** (`ValueEditorView`)
4. **Explorer** (`ExplorerView`)
5. **History** (`HistoryView`)
6. **Settings** (`SettingsView` → `BackupManagerView`)

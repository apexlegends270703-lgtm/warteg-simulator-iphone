# Warteg Mod Lab — Milestone Tracker

| Milestone | Scope | Status |
|---|---|---|
| **Milestone 1** | Project structure, `AppCore` theme/models/utilities, SwiftData persistence, `IntegrationLayer` | Code complete (static verified) |
| **Milestone 2** | Dashboard (`Home`), app entry point, 6-tab iPhone-first navigation | Code complete (static verified) |
| **Milestone 3** | Value Editor (independent `cash`/`bank`/`income`/`expenses`, computed `total_assets`, search, preview, validation, undo) | Code complete (static verified) |
| **Milestone 4** | Data Inspector (JSON, RFC-4180 CSV, read-only SQLite via `libsqlite3`, numeric search, tree viewer, before/after comparison) | Code complete (static verified) |
| **Milestone 5** | Backup Manager (CryptoKit SHA-256 backups, integrity check, restore, delete, JSON import/export) & Settings | Code complete (static verified) |
| **Milestone 6** | Automated `XCTest` suite (`EconomyEditingTests`, `NumericValidationTests`, `PersistenceAndHistoryTests`, `BackupAndJSONTests`, `InspectorParserTests`) | Code complete (awaiting Xcode `Cmd+U`) |
| **Milestone 7** | Xcode project (`.xcodeproj` + shared scheme + `project.yml`), docs, build & real non-jailbroken iPhone validation | **Pending macOS/Xcode & physical iPhone run** |
| **Milestone 8** | Android architecture documentation | **ON HOLD — gated on Milestone 7 passing on real iPhone** |

## Hard Gate Policy

Per project specification and user instruction (**"iPhone harus berhasil dulu !!"**):

- **Do not start Android architecture documentation or implementation** until `WartegModLab` compiles in Xcode, passes `WartegModLabTests`, and runs cleanly on a physical non-jailbroken iPhone.
- See [IPHONE_BUILD_VALIDATION.md](IPHONE_BUILD_VALIDATION.md) for the exact step-by-step verification checklist.

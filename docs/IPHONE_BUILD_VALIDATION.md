# iPhone Build & Validation Guide (Milestone 7)

> **Catatan Host Environment**: Workspace ini dibuat di **Windows** (tidak ada `Xcode` atau `swift` compiler lokal). Seluruh source code, `.xcodeproj`, shared scheme, sample data, dan `XCTest` suite sudah disiapkan lengkap untuk langsung dibuka dan diverifikasi di **macOS + Xcode 15+**.
>
> **Milestone 8 (Android)** **belum dimulai** sesuai syarat wajib: *build, test, dan validasi di iPhone fisik non-jailbreak harus berhasil terlebih dahulu.*

## Prerequisites

- macOS with **Xcode 15.0 or newer** (iOS 17.0+ SDK)
- An Apple ID (free Personal Team or paid Apple Developer Account) for device signing
- A real **non-jailbroken iPhone** running **iOS 17.0+** connected via USB/Wi-Fi
- Developer Mode enabled on the iPhone (`Settings → Privacy & Security → Developer Mode`)

## Step 1: Open Project in Xcode

Open the generated project directly:

```bash
open WartegModLab.xcodeproj
```

*(Optional alternative if you use XcodeGen)*:

```bash
xcodegen generate
```

## Step 2: Configure Code Signing

1. Select the `WartegModLab` project in the Xcode Project Navigator.
2. Select target **WartegModLab** → **Signing & Capabilities**.
3. Enable **Automatically manage signing**.
4. Choose your **Team** (Personal Team or Organization).
5. Change **Bundle Identifier** to a unique reverse-DNS value (e.g., `com.<yourname>.wartegmodlab.app`).
6. Repeat for target **WartegModLabTests** if Xcode requests a team assignment.

## Step 3: Build & Run Automated Tests (`Cmd + U`)

1. Choose an iOS Simulator (e.g., **iPhone 15**) or your connected iPhone.
2. Press **`Cmd + U`** (Product → Test) or run via CLI:

```bash
xcodebuild test \
  -project WartegModLab.xcodeproj \
  -scheme WartegModLab \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

Verify all test classes pass:
- `EconomyEditingTests` (independent cash/bank edits, multi-field preview, search)
- `NumericValidationTests` (valid/invalid numeric formats, range limits, non-mutation on error)
- `PersistenceAndHistoryTests` (SwiftData persistence, audit records, undo, analyzer)
- `BackupAndJSONTests` (JSON export/import, minimal spec JSON, SHA-256 verify/tamper/restore/delete)
- `InspectorParserTests` (JSON, RFC-4180 CSV, read-only SQLite, diff comparison, integration honesty)

## Step 4: Deploy & Validate on Physical Non-Jailbroken iPhone

1. Select your connected iPhone as the run destination and press **`Cmd + R`**.
2. If using a free Personal Team, trust your developer certificate on iPhone:
   `Settings → General → VPN & Device Management → Developer App → Trust`.
3. Run through the manual acceptance checklist below:

### Physical iPhone Acceptance Checklist

- [ ] App launches directly into dark navy/charcoal UI with zero crashes.
- [ ] All 6 bottom tabs work smoothly in 1 tap: **Home**, **Inspector**, **Editor**, **Explorer**, **History**, **Settings**.
- [ ] **Home** displays `TEST DATA` badge, Cash `5,000`, Bank `25,000`, Total Assets `30,000`, Income `1,000`, Expenses `500`, and **`Direct game integration unavailable on this device.`**
- [ ] **Value Editor**:
  - [ ] Edit Cash independently without changing Bank; verify preview and `total_assets`.
  - [ ] Enter invalid text (e.g., `abc`) and verify inline error blocks Apply.
  - [ ] Apply valid edit, force-quit app, relaunch, and confirm value persisted via SwiftData.
  - [ ] Tap **Undo** and verify prior value returns and an `UNDO` record appears in History.
- [ ] **Data Inspector**:
  - [ ] Load **Sample JSON** and **Sample CSV**; verify Key-Value, Structure tree, and Numbers search.
  - [ ] Tap **Pick Authorized File** and inspect a user-owned `.json`, `.csv`, or `.sqlite` file from Files app.
  - [ ] Capture Baseline and verify **Compare** shows Added/Removed/Modified diffs.
- [ ] **Backup & Restore** (`Settings → Backup & Restore Manager` or `Explorer → Backups`):
  - [ ] Create a backup and confirm `VERIFIED` SHA-256 badge and timestamp.
  - [ ] Export JSON to Files app, modify dataset, then re-import JSON and verify values update.
  - [ ] Restore the saved backup and verify dataset reverts cleanly.
  - [ ] Delete a test backup and confirm removal.
- [ ] **Settings** displays all 4 integration channels honestly and confirms sandbox compliance.

## Gate Before Milestone 8 (Android)

Only after **every item above passes on a real non-jailbroken iPhone** should Milestone 8 (Android architecture documentation & future implementation) begin.

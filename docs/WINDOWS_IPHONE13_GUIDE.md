# Panduan Uji iPhone 13 dari Laptop ASUS (Windows) + GitHub Actions

Panduan ini menjelaskan cara mengunduh hasil build Xcode asli dari GitHub Actions lalu memasangnya ke **iPhone 13 non-jailbreak** Anda menggunakan laptop ASUS Windows (tanpa Mac).

## 1. Unduh Artifact `WartegModLab-unsigned.ipa`

1. Buka repository GitHub Anda → tab **Actions**.
2. Pilih workflow **iOS Build & XCTest CI** yang sudah berstatus **hijau (Success)**.
   - Status hijau memastikan seluruh kode Swift/SwiftUI/SwiftData **compile sukses di Xcode macOS asli** dan seluruh **`XCTest`** (`WartegModLabTests`) **lulus di iOS Simulator**.
3. Scroll ke bagian **Artifacts** di bawah halaman run tersebut.
4. Klik **`WartegModLab-unsigned-ipa`** untuk mengunduh file ZIP ke laptop ASUS Anda, lalu ekstrak untuk mendapatkan file **`WartegModLab-unsigned.ipa`**.

## 2. Pasang ke iPhone 13 Non-Jailbreak (Gratis via Apple ID)

1. Unduh dan pasang di Windows:
   - **iTunes** dan **iCloud** versi non-Microsoft Store (agar driver USB iPhone terbaca stabil).
   - **Sideloadly** *(atau AltServer / AltStore)* dari situs resminya.
2. Sambungkan **iPhone 13** ke laptop ASUS memakai kabel USB dan ketuk **Trust This Computer** di layar iPhone.
3. Buka **Sideloadly**:
   - Drag & drop file **`WartegModLab-unsigned.ipa`**.
   - Masukkan **Apple ID** Anda (menggunakan *Apple Personal Team* gratis 7 hari — tanpa jailbreak, bisa diperpanjang kapan saja).
   - Klik **Start** untuk melakukan signing dan instalasi otomatis ke iPhone 13.
4. Di **iPhone 13**:
   - Aktifkan Developer Mode: **`Settings → Privacy & Security → Developer Mode`** (nyalakan & restart jika diminta).
   - Percayai sertifikat pengembang: **`Settings → General → VPN & Device Management`** → pilih email Apple ID Anda → ketuk **Trust**.

## 3. Jalankan Checklist Uji Fisik Valid

Buka aplikasi **Warteg Mod Lab** di iPhone 13 Anda dan verifikasi checklist di [IPHONE_BUILD_VALIDATION.md](IPHONE_BUILD_VALIDATION.md), termasuk:
- Navigasi 6 tab (`Home`, `Inspector`, `Editor`, `Explorer`, `History`, `Settings`).
- Status integrasi jujur: **`Direct game integration unavailable on this device.`**
- Edit independen `Cash`/`Bank`, validasi error input, persistensi setelah force-close, dan **Undo**.
- Inspeksi file Sample JSON/CSV & file pilihan dari app Files.
- Backup SHA-256, ekspor/impor JSON, dan Restore.

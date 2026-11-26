# CLAUDE.md — Catatan Pengeluaran

Aplikasi Flutter (Android) untuk mencatat pengeluaran harian. Bahasa UI, kode domain, dan dokumentasi: **Indonesia**.

## Aturan wajib
1. Baca `spec.md` sebelum mengubah fitur, aturan bisnis, API, atau database.
2. Jika kode bertentangan dengan spec, tanyakan pengguna sebelum mengubah salah satunya.
3. Perbarui `spec.md` (termasuk Riwayat Perubahan) sebelum menyatakan tugas selesai.

Tambahan dari standar proyek:
- Setiap layar wajib punya walkthrough `showcaseview` yang dibuka lewat tombol `?` (`widgets/panduan.dart`). Perbarui langkahnya setiap kali layar berubah.
- Jaga semua `.md` (`spec.md`, `docs/*.md`) sinkron dengan implementasi.

## Struktur folder
```
lib/
  main.dart               buka SQLite, ProviderScope
  app.dart                MaterialApp, tema, navigasi 3 tab (Kerangka)
  state.dart              provider Riverpod: repo, hariIni, revisi, kategori, pengeluaran, pengaturan, API key
  core/                   logika murni tanpa Flutter UI (mudah dites)
    rupiah.dart           format Rp, konstanta batas & pecahan
    nominal_parser.dart   "88rb" → 88000 (aturan 5)
    input_cepat_parser.dart  teks multi-baris → BarisCepat (aturan 8)
    pecahan.dart          PecahanState: tambah/urungkan/hapus (aturan 11)
    pembagian.dart        bagiProporsional (aturan 7)
    tanggal.dart          nama hari/bulan Indonesia, ISO
    kategori_bawaan.dart  10 kategori awal + alias label lama
    tema.dart             token warna (Warna), ThemeData terang/gelap
  data/
    models.dart           Kategori, Pengeluaran, validasiPengeluaran (aturan 1–3)
    repository.dart       skema SQLite + CRUD (sqflite)
    csv_excel.dart        baca/tulis CSV, Excel bulanan
    impor.dart            impor CSV dengan deteksi duplikat (aturan 9)
  services/struk_ai.dart  klien DeepSeek (OpenRouter ZDR / langsung), validasi JSON
  features/
    catatan/  form/  struk/ (scan, tinjau)  laporan/  lainnya/
  widgets/
    uang.dart             TombolUang + InputNominalPecahan
    kategori.dart         KategoriIkon, KategoriGrid, pilihKategori
    panduan.dart          Panduan (showcaseview) + TombolBantuan '?'
test/                     core_test, data_test (sqflite FFI), widget_test, helper (RepoPalsu)
tool/uji_struk.dart       uji nyata baca struk ke API
tool/emu.sh               utilitas adb: screenshot, tap, cari elemen
design/                   prototipe HTML (v1, v2) + ikon
docs/                     erd.md, user-guide.md, dokumen-teknis.md, diagrams/, screenshots/
pengeluaran.csv           ledger lama pengguna (format impor)
```

## Perintah
```bash
flutter pub get
flutter analyze                       # harus "No issues found!"
flutter test                          # 59 test
flutter run                           # emulator/HP terhubung
flutter build apk --release           # build/app/outputs/flutter-apk/app-release.apk
flutter emulators --launch Medium_Phone_API_36.0

# Uji nyata baca struk (butuh key di environment; jangan commit key)
OPENROUTER_API_KEY=... dart run tool/uji_struk.dart openrouter
DEEPSEEK_API_KEY=...   dart run tool/uji_struk.dart deepseek test/fixtures/struk_contoh.jpg

bash tool/emu.sh shot 01-catatan      # → docs/screenshots/01-catatan.png
bash tool/emu.sh find "Impor CSV"     # koordinat elemen untuk tap
```
Render diagram: sumber ada di `docs/diagrams/*.mmd`. PNG dirender dengan Mermaid 11 (tema `neutral`) di browser, karena `mmdc` tidak terpasang. Setelah mengubah `.mmd`, render ulang dan periksa PNG-nya.

## Konvensi kode
- Uang selalu `int` rupiah. Tampilkan dengan `rupiah()`/`ribuan()`, jangan `double`.
- Tanggal disimpan sebagai `YYYY-MM-DD` (`keIso`/`dariIso`). "Hari ini" selalu dari `hariIniProvider` (di-override di test), bukan `DateTime.now()` langsung di UI.
- Setelah mutasi data, panggil `ref.read(revisiProvider.notifier).naik()` agar provider data dibaca ulang.
- Logika baru yang bisa dites tanpa UI ditaruh di `core/` atau `data/`, dengan test di `core_test.dart`/`data_test.dart`.
- Warna lewat `context.w` (ThemeExtension `Warna`), bukan hex di widget, kecuali warna uang kertas dan kamera.
- Walkthrough: di `build()` panggil `panduan.atur([...])` dengan daftar langkah dinamis, lalu bungkus target dengan `panduan.sorot(context, id, widget)`. Target harus selalu dibangun; jangan pakai `ListView` lazy untuk layar yang target walkthrough-nya di luar layar.
- Widget test memakai `RepoPalsu` (`test/helper.dart`), bukan SQLite.
- Lint: `flutter_lints` bawaan.

## Akun demo
Tidak ada. Aplikasi lokal tanpa login. API key DeepSeek/OpenRouter diisi pengguna sendiri di Lainnya → Baca struk dan **tidak boleh** ditulis di kode, test, atau dokumen.

## Catatan lingkungan
- Flutter 3.38.5 / Dart 3.10.4, Android SDK di `D:\Android\Sdk`, JDK 21 dari Android Studio.
- `drift` tidak dipakai karena `drift_dev` bentrok versi dengan Flutter 3.38.5; database memakai `sqflite`.
- `intl` tidak dipakai karena dipin oleh `flutter_localizations`; format angka dan tanggal ditulis sendiri.

# Dokumen Teknis — Catatan Pengeluaran

## 1. Arsitektur
![Arsitektur](diagrams/arsitektur.png)

*Sumber: [`diagrams/arsitektur.mmd`](diagrams/arsitektur.mmd)*

Aplikasi berjalan sepenuhnya di HP Android tanpa backend. Lapisannya:

| Lapisan | Lokasi | Tanggung jawab |
|---|---|---|
| UI | `lib/features/*`, `lib/widgets/*` | Layar, walkthrough, interaksi |
| State | `lib/state.dart` | Provider Riverpod 3 (data, hari ini, pengaturan, API key) |
| Logika murni | `lib/core/*` | Parser nominal & input cepat, pecahan, pembagian diskon, format rupiah/tanggal, tema |
| Data | `lib/data/*` | Skema & CRUD SQLite, impor/ekspor CSV, Excel |
| Layanan | `lib/services/struk_ai.dart` | Klien HTTP DeepSeek dan validasi hasil |

Penyegaran data: setiap mutasi memanggil `revisiProvider.naik()`. `kategoriProvider` dan `pengeluaranProvider` me-*watch* revisi, sehingga semua tab ikut diperbarui. Volume data pribadi kecil, jadi seluruh catatan dibaca sekaligus dan agregasinya (harian, mingguan, bulanan, per kategori) dihitung di Dart.

## 2. Tech Stack
| Komponen | Paket / versi |
|---|---|
| Framework | Flutter 3.38.5, Dart 3.10.4, Material 3 |
| State | `flutter_riverpod` 3.3.2 |
| Database | `sqflite` 2.4.2 (test: `sqflite_common_ffi`) |
| Walkthrough | `showcaseview` 5.1.0 |
| HTTP | `http` 1.6.0 |
| Kamera/galeri | `image_picker` 1.2.3 (sisi maks. 1600 px, kualitas 85) |
| Penyimpanan kunci | `flutter_secure_storage` 11.2.0 (Android Keystore) |
| CSV / Excel | `csv` 8.0.0, `excel` 4.0.6 |
| Berkas & berbagi | `file_picker` 13.4.1, `share_plus` 13.3.1, `path_provider` |
| Lokalisasi | `flutter_localizations` (locale `id`) |
| Font | Plus Jakarta Sans (aset, OFL) |

Alasan pilihan:
- `drift` dibatalkan karena `drift_dev` tidak bisa diselesaikan versinya dengan `meta` dari Flutter 3.38.5.
- `intl` tidak dipakai karena dipin `flutter_localizations` dan bentrok. Format angka/tanggal Indonesia ditulis sendiri di `core/`.

## 3. Alur Data

### 3.1 Input cepat
![Alur input cepat](diagrams/alur-input-cepat.png)

*Sumber: [`diagrams/alur-input-cepat.mmd`](diagrams/alur-input-cepat.mmd)*

`parseInputCepat(teks, hariIni)` adalah fungsi murni. UI memanggilnya setiap kali teks berubah, lalu menimpa hasilnya dengan koreksi pengguna (dikunci per teks baris mentah). Saat disimpan, semua baris dimasukkan dalam satu transaksi dengan `sumber = cepat`.

### 3.2 Baca struk
![Alur struk](diagrams/alur-struk.png)

*Sumber: [`diagrams/alur-struk.mmd`](diagrams/alur-struk.mmd)*

- **Permintaan**: OpenAI-compatible chat completions, `response_format: json_object`, `max_tokens: 4000`. Batas token wajib: tanpa batas ini, OpenRouter memesan kuota 131k token dan dapat menolak dengan 402 pada saldo kecil (ditemukan saat uji nyata).
- **Routing OpenRouter**: `provider: {only: [fireworks, together, deepinfra], data_collection: "deny", zdr: true}`.
- **Validasi** (`HasilStruk.dariJson`):
  - Item tidak boleh kosong; jumlah item > 0; TOTAL > 0.
  - Angka boleh berupa string dengan pemisah.
  - Kategori di luar daftar → Lainnya.
  - Teks yang seluruhnya kapital dirapikan (`TOKO SUMBER REJEKI` → `Toko Sumber Rejeki`, kata berangka seperti `800ML` dibiarkan).
- **Penyimpanan**: per item memakai `bagiProporsional` agar jumlahnya tepat sama dengan TOTAL (atau jumlah item bila dipilih). Foto disalin ke `<documents>/struk/struk_<epoch>.jpg`.

### 3.3 Impor/ekspor
- **Impor**: `bacaCsv` (validasi per baris) lalu `imporCsv` (dedup di database dan di file) lalu `tambahBanyak` dalam satu transaksi.
- **Ekspor**: file ditulis ke direktori sementara aplikasi, lalu `SharePlus.instance.share(files: [...])`.
  - CSV memakai pemisah `,` dan baris `\n`, tanpa BOM, sama dengan `pengeluaran.csv`.
  - Excel berisi sheet *Catatan* dan *Ringkasan*.

## 4. Keamanan & Privasi
- Data catatan hanya ada di SQLite privat aplikasi. Tidak ada sinkronisasi.
- API key:
  - Diisi pengguna dan disimpan di Android Keystore.
  - Tidak ditanam di APK atau ditulis ke log.
  - Uji nyata (`tool/uji_struk.dart`) membaca key dari environment variable.
- Jaringan hanya dipakai untuk baca struk dan uji koneksi. Izin manifest hanya `INTERNET`. Kamera dibuka lewat intent `image_picker`, sehingga tidak perlu izin `CAMERA`.
- Jalur default OpenRouter ZDR sesuai syarat pengguna: zero data retention dan tanpa training. Layar Scan menampilkan jalur yang aktif sebelum foto dikirim.
- Hasil AI tidak pernah tersimpan otomatis (aturan bisnis 6).

## 5. Build & Deploy
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk (~59 MB, universal)
adb install -r build/app/outputs/flutter-apk/app-release.apk
```
- APK rilis saat ini masih ditandatangani dengan **debug key** (bawaan template Flutter). Siapkan keystore rilis sendiri sebelum distribusi di luar HP pribadi.
- Untuk APK lebih kecil per arsitektur: `flutter build apk --release --split-per-abi`.
- `android/gradle.properties` memakai `kotlin.incremental=false` untuk menghindari galat cache inkremental Kotlin, karena pub cache di drive C: sedangkan proyek di D:.
- Ikon peluncur: `android/app/src/main/res/mipmap-*/ic_launcher.png` (sumber `design/ikon-512.png`).

## 6. Pengujian
| Jenis | File | Cakupan |
|---|---|---|
| Unit | `test/core_test.dart` | Parser nominal (12 format + tidak valid), rupiah, PecahanState, bagiProporsional, tanggal, input cepat (format chat pengguna, konteks `kemarin`, tebakan kategori, galat) |
| Data | `test/data_test.dart` | SQLite FFI in-memory: CRUD, CHECK, arsip bawaan, pengaturan, validasi, impor `pengeluaran.csv`, galat per baris, round-trip CSV, Excel, klien AI (MockClient), perapian teks |
| Widget | `test/widget_test.dart` | Tombol `?` di 7 layar/kondisi ("Langkah 1/2 dari N", Lewati), tombol pecahan, input cepat + koreksi, tinjau struk per item & selisih, scan tanpa key, navigasi 3 tab |
| Nyata | `tool/uji_struk.dart` | Panggilan API sungguhan ke OpenRouter ZDR dan DeepSeek langsung dengan `test/fixtures/struk_contoh.jpg` |
| Manual | Emulator API 36 | Impor CSV lewat file picker, input cepat, form, scan dari galeri dan simpan, ekspor Excel ke menu Bagikan, uji koneksi, mode gelap (lihat `docs/screenshots/`) |

Hasil 26 Nov 2026: `flutter analyze` tanpa masalah dan 59/59 test lulus. Kedua jalur API membaca struk contoh dengan benar (3 item, diskon Rp1.000, TOTAL Rp33.400, selisih 0).

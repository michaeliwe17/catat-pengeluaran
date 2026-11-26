# Rencana Aplikasi Catatan Pengeluaran (Flutter)

Status: **SELESAI DIIMPLEMENTASI (v1.0, 26 Nov 2026)**. Dokumen ini adalah rencana historis; acuan yang berlaku sekarang adalah `spec.md`.
Perbedaan dari rencana: database memakai `sqflite` (bukan `drift`), tanpa `go_router`/`fl_chart`/`intl`, dan ekspor v1 berupa CSV + Excel (PDF belum).
Tanggal: 26 Nov 2026

## 1. Tujuan
Aplikasi Android untuk mencatat pengeluaran harian dengan cepat (contoh: "service ac 88rb" atau foto struk), melihat total per hari/bulan/kategori, dan mengekspor data bulanan. Data awal diambil dari `pengeluaran.csv` (7 transaksi, 25–26 Nov 2026).

## 2. Keputusan yang sudah ditetapkan
| # | Topik | Keputusan |
|---|---|---|
| 1 | Penyimpanan | Lokal di HP (offline, tanpa akun). Satu-satunya pengecualian adalah fitur baca struk, yang mengirim foto ke API AI dan hanya berjalan saat dipakai. |
| 2 | Platform | Android saja |
| 3 | Fitur v1 | Input cepat teks, tombol pecahan, foto struk (dibaca DeepSeek), ekspor bulanan. **Transaksi berulang tidak dibuat.** |
| 4 | Tanggal masa depan | Tidak boleh |
| 5 | Kategori | 9 kategori dari pengguna + **Lainnya**. Tagihan dan Kesehatan tidak dipakai. |
| 6 | Desain | Mengikuti `design/prototype-v2.html`: 3 tab (Catatan, Laporan, Lainnya), kolom ketik ala chat di bawah, tema terang/gelap |

## 3. Lingkup v1
1. Tambah, ubah, dan hapus pengeluaran (tanggal, kategori, keterangan, jumlah, catatan, foto struk opsional).
2. **Tombol pecahan rupiah** untuk mengisi jumlah: `500` · `1rb` · `2rb` · `5rb` · `10rb` · `20rb` · `50rb` · `100rb`. Setiap tombol yang ditekan **menambahkan** nilainya ke jumlah (contoh: 50rb + 20rb + 5rb + 2rb = Rp77.000). Tersedia tombol **Urungkan** (hapus pecahan terakhir) dan **Hapus** (kembali ke 0); rincian pecahan tampil di bawah jumlah. Jumlah tetap bisa diketik manual untuk nominal yang bukan kelipatan 500 (mis. Rp77.377 atau Rp504.044).
3. **Input cepat teks** di kolom ketik ala chat: `makan malam kfc 60500` → keterangan + nominal + tebakan kategori. Nominal bisa ditulis `88rb`, `88k`, `1,5jt`, `60500`, atau `77.377`. Mendukung **banyak baris sekaligus**; baris `kemarin`/`hari ini` mengubah tanggal untuk baris berikutnya. Pratinjau per baris muncul saat mengetik, dan baris yang belum lengkap bisa dikoreksi sebelum disimpan.
4. **Baca struk (DeepSeek)**: foto/galeri → AI mengekstrak toko, tanggal, item, dan total → layar tinjau → simpan sebagai 1 transaksi (total) atau dipecah per item.
5. Tab Catatan: total hari ini/minggu ini/bulan ini, strip 7 hari minggu ini, daftar per tanggal beserta subtotal.
6. Laporan bulanan: total, rata-rata per hari, kalender panas, batang bertumpuk + peringkat kategori dengan drill-down, navigasi antarbulan.
7. **Ekspor bulanan**: pilih bulan → file dibagikan lewat share sheet Android (format: lihat bagian 11).
8. Kelola kategori (tambah/ubah nama/ikon/warna, arsipkan).
9. Impor CSV (untuk data lama dan pemulihan) + ekspor semua data.
10. Walkthrough `showcaseview` di setiap layar, dibuka lewat tombol `?` (standar proyek).
11. Tema terang dan gelap.

**Kandidat v2:** anggaran per kategori, sinkronisasi cloud, widget layar utama, iOS.

## 4. Arsitektur & Tech Stack
| Aspek | Pilihan |
|---|---|
| Database | SQLite lokal via `drift` |
| State / navigasi | `flutter_riverpod`, `go_router` |
| Format | `intl` (locale `id_ID`) |
| Grafik | `fl_chart` (atau widget kustom untuk strip minggu & kalender) |
| Font | Plus Jakarta Sans (`google_fonts`, dibundel sebagai aset) |
| Walkthrough | `showcaseview` |
| Kamera/galeri | `image_picker` + kompresi (`flutter_image_compress`, sisi terpanjang ±1600px) |
| HTTP ke AI | `dio` |
| Simpan API key | `flutter_secure_storage` (Android Keystore) |
| CSV / Excel / bagikan | `csv`, `excel` (jika dipilih), `file_picker`, `share_plus` |

- Uang disimpan sebagai **integer rupiah**.
- **Tanpa backend sendiri**, sehingga Swagger `/api-docs` tidak relevan di v1.

### Baca struk: desain
- **Model:** DeepSeek Flash, yang menerima input gambar (dicek 26 Nov 2026: dokumentasi resmi DeepSeek *Vision* memakai model `deepseek-flash`; di OpenRouter `deepseek/deepseek-v4.1-flash` tercatat menerima input `text, image`).
- **Jalur API** (pilih, lihat bagian 11):
  - **A. OpenRouter + routing ZDR (rekomendasi)**: `provider: {data_collection: "deny", zdr: true, only: [fireworks, together, deepinfra]}`. Sesuai preferensi zero data retention dan tanpa training. Dukungan gambar di ketiga host ini akan dibuktikan dengan panggilan uji nyata di tahap 5.
  - **B. API DeepSeek langsung** (`api.deepseek.com`): paling sederhana, tetapi data diproses dengan kebijakan DeepSeek sendiri, bukan ZDR.
- **API key** dimasukkan pengguna di layar Pengaturan dan disimpan di secure storage. Key **tidak** di-hardcode ke APK.
- Permintaan memakai `response_format` JSON dengan skema `{toko, tanggal, item: [{nama, jumlah}], total}`. Hasilnya divalidasi di aplikasi; jika tidak valid, tampilkan pesan dan form manual.
- Hasil AI **tidak pernah disimpan otomatis**; pengguna selalu meninjau dulu. Kategori ditebak AI dari daftar kategori yang ada.
- Foto struk disimpan lokal di folder aplikasi, terhubung ke transaksinya.
- Tanpa internet atau tanpa API key: tombol struk menampilkan penjelasan, fitur lain tetap jalan.

### Struktur folder (rencana)
```
lib/
  main.dart, app.dart
  core/          # format_rupiah, parser_nominal, parser_input_cepat, tema
  data/          # database drift, tabel, repository, csv/excel io
  services/      # struk_ai_service (klien DeepSeek), secure storage
  features/
    catatan/ form_pengeluaran/ scan_struk/ laporan/ lainnya/
  widgets/       # komponen bersama: InputNominalPecahan, tombol '?', dsb.
test/
docs/            # erd.md, user-guide.md, dokumen-teknis.md, diagrams/, screenshots/
CLAUDE.md, spec.md
```
Proyek dibuat dengan `flutter create --project-name catatan_pengeluaran --platforms android .`

## 5. Kategori
Final (10): Makan · Jajan · Layanan · Barang · Admin/Parkir · Transportasi · Perawatan Diri · Perawatan Rumah · Hadiah · **Lainnya**

Lainnya adalah kategori bawaan yang tidak bisa diarsipkan, sebagai cadangan untuk impor dan AI. Setiap kategori punya ikon dan warna (lihat prototipe).

Pemetaan data lama:
| Transaksi | Kategori lama | Kategori baru |
|---|---|---|
| Makan siang ikan pecak | Makan | Makan |
| Makan malam KFC | Makan | Makan |
| Mouse | Barang | Barang |
| Racun semut | Barang | Perawatan Rumah *(usulan, belum dikonfirmasi)* |
| Sunscreen | Care | Perawatan Diri |
| Service AC | Layanan | Perawatan Rumah *(usulan, belum dikonfirmasi)* |
| Admin bank | Biaya Bank | Admin/Parkir |

## 6. Model Data
- **kategori**: id, nama (unik), ikon, warna, urutan, diarsipkan
- **pengeluaran**: id, tanggal, kategori_id, keterangan, jumlah (INT > 0), catatan?, sumber (`manual`/`cepat`/`struk`/`impor`), foto_struk_path?, dibuat_pada, diubah_pada

## 7. Aturan Bisnis (draf)
1. Jumlah wajib bilangan bulat > 0, maksimal Rp1.000.000.000 per transaksi.
2. Keterangan wajib (1–100 karakter); tanggal default = hari ini.
3. Tanggal tidak boleh melewati hari ini.
4. Kategori yang masih dipakai tidak bisa dihapus, hanya diarsipkan.
5. Parser nominal: `rb`/`ribu`/`k` = ×1.000; `jt`/`juta` = ×1.000.000; titik = pemisah ribuan; koma = desimal pada satuan (`1,5jt` = 1.500.000).
6. Input cepat dan AI struk hanya *menebak* kategori; hasilnya selalu ditinjau pengguna sebelum disimpan.
7. Hasil struk: AI juga mengekstrak diskon/pajak. Saat disimpan per item, diskon/pajak dibagi proporsional ke item (sisa pembulatan ke item terbesar) sehingga total = TOTAL struk. Jika selisih tetap tidak terjelaskan, tampilkan peringatan dan pengguna memilih nilai yang dipakai.
8. Input cepat multi-baris: baris yang hanya berisi `hari ini`/`kemarin` mengubah tanggal untuk baris-baris berikutnya; kata tanggal di awal baris hanya berlaku untuk baris itu. Kata kategori eksplisit di awal (mis. `barang`, `care`) dibuang dari keterangan; jika keterangan jadi kosong, baris wajib dilengkapi sebelum disimpan. Tombol simpan aktif hanya jika semua baris valid.
9. Impor CSV melewati duplikat (tanggal + keterangan + jumlah) dan menampilkan ringkasan.
10. Ekspor bulanan mencakup semua transaksi di bulan itu + ringkasan per kategori + total.
11. Tombol pecahan (500, 1.000, 2.000, 5.000, 10.000, 20.000, 50.000, 100.000) selalu menambah ke jumlah saat ini, termasuk jumlah yang diketik manual. Penambahan yang melewati batas aturan 1 ditolak dengan pesan. Rincian pecahan hanya bantuan input dan tidak disimpan ke database.

## 8. Layar
Navigasi bawah 3 tab: **Catatan · Laporan · Lainnya**.
1. **Catatan** (tab): ringkasan, strip minggu, daftar per tanggal, kolom ketik ala chat (tombol kamera, `+` form lengkap, kirim) dengan pratinjau dan lembar koreksi baris.
2. **Catat lengkap** (halaman): jumlah besar, tombol uang berbentuk lembaran (warna TE 2022, 500 berbentuk koin) dengan rincian dikelompokkan, grid kategori 5×2 berikon, keterangan dengan saran dari riwayat, tanggal (Hari ini/Kemarin/Pilih). Mode ubah punya tombol Hapus.
3. **Scan struk** (halaman): kamera gelap dengan bingkai sudut, galeri, keterangan privasi; animasi pindai saat diproses.
4. **Tinjau struk** (halaman): hasil AI dalam bentuk kertas struk, kategori per item bisa diganti, pilihan 1 catatan / per item.
5. **Laporan** (tab): tombol Ekspor di kanan atas → lembar pilihan format.
6. **Lainnya** (tab): kategori, jalur DeepSeek + API key + uji koneksi, impor/ekspor semua data, tema.

Setiap layar punya tombol `?` untuk walkthrough-nya.

## 9. Tahapan Kerja
| # | Tahap | Hasil |
|---|---|---|
| 0 | Persiapan | lisensi Android, cek JDK, `flutter create`, `CLAUDE.md`, `spec.md`, kerangka `docs/` |
| 1 | Logika inti (TDD) | akumulator pecahan (tambah/urungkan/hapus), parser nominal, parser input cepat multi-baris, pembagian diskon struk, format rupiah + unit test |
| 2 | Data | skema drift, repository, seed kategori, impor CSV awal |
| 3 | Catatan + Form | CRUD + kolom ketik + pratinjau |
| 4 | Laporan + Ekspor bulanan | agregat, grafik, file ekspor |
| 5 | Scan Struk | klien AI, panggilan uji nyata dengan struk contoh, layar tinjau |
| 6 | Lainnya (kategori, pengaturan, tema) | |
| 7 | Walkthrough | `showcaseview` di 6 layar + widget test ("Langkah 1 dari N") |
| 8 | Dokumentasi | ERD Mermaid → PNG, user guide dengan screenshot asli dari emulator, dokumen teknis |
| 9 | Build | `flutter analyze`, `flutter test`, `flutter build apk --release` |

## 10. Pengujian
- Unit: parser (`88rb`, `60500`, `77.377`, `1,5jt`, input tidak valid), input multi-baris (`kemarin` sebagai konteks, `care 77.377` → keterangan kosong), pembagian diskon proporsional, validasi JSON struk, agregat repository (DB in-memory), round-trip CSV, isi file ekspor bulanan.
- Klien AI: dites dengan respons tiruan di unit test, ditambah satu panggilan nyata ke API dengan struk contoh (memakai API key pengguna).
- Unit: akumulator pecahan (50rb+20rb+5rb = 75.000, urungkan, hapus, ketik manual lalu tambah pecahan, batas maksimum).
- Widget: tap tombol pecahan → jumlah dan rincian berubah; alur tambah/ubah/hapus, tinjau struk, tombol `?` di setiap layar.
- Verifikasi manual di emulator/HP Android.

## 11. Pertanyaan Tersisa
1. Jalur AI struk: A. OpenRouter + ZDR (rekomendasi) atau B. API DeepSeek langsung?
2. Format ekspor bulanan: CSV, Excel (.xlsx), PDF, atau kombinasi?
3. Pemetaan data lama: Service AC dan racun semut → Perawatan Rumah? (Care → Perawatan Diri dan Biaya Bank → Admin/Parkir dianggap jelas.)

## 12. Catatan Lingkungan (dicek 26 Nov 2026)
- Flutter 3.38.5 / Dart 3.10.4 ✅; Android SDK 36.1 ✅; ada 3 device terhubung ✅
- ⚠️ Lisensi Android belum diterima: `flutter doctor --android-licenses`
- ⚠️ `java` di PATH masih 1.8; build Android butuh JDK 17+ (cek JDK yang dipakai Flutter saat persiapan)
- Visual Studio tidak terpasang; hanya berpengaruh ke build Windows desktop

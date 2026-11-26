# spec.md — Catatan Pengeluaran

Versi spesifikasi: 1.0 · Implementasi: aplikasi Flutter Android `catatan_pengeluaran` 1.0.0+1

## 1. Tujuan
Mencatat pengeluaran harian pribadi secepat menulis chat ("service ac 88rb"), dengan bantuan tombol uang pecahan rupiah dan pembacaan struk oleh DeepSeek, lalu melihat total harian/mingguan/bulanan, rincian per kategori, dan mengekspor data bulanan. Semua data disimpan **hanya di HP**.

## 2. Peran dan Hak Akses
| Peran | Hak |
|---|---|
| Pemilik HP (satu-satunya pengguna) | Semua fitur: catat, ubah, hapus, laporan, ekspor/impor, kelola kategori, atur API key |

Tidak ada login, akun, atau server. **Akun demo: tidak diperlukan** (aplikasi lokal tanpa autentikasi).

## 3. Aturan Bisnis
1. Jumlah wajib bilangan bulat rupiah > 0 dan ≤ Rp1.000.000.000 (juga dijaga `CHECK` di database).
2. Keterangan wajib, 1–100 karakter setelah di-trim.
3. Tanggal tidak boleh melewati hari ini. Pemilih tanggal dibatasi sampai hari ini; tanggal struk di masa depan atau tidak terbaca diganti hari ini.
4. Kategori tidak bisa dihapus, hanya diarsipkan. Kategori yang diarsipkan tidak muncul di pilihan, tetapi catatan lamanya tetap ada. Kategori bawaan **Lainnya** tidak bisa diarsipkan dan tidak bisa diganti namanya.
5. Pembacaan nominal: `rb`/`ribu`/`k` = ×1.000; `jt`/`juta` = ×1.000.000; dengan satuan, `1,5`/`1.5` dibaca desimal; tanpa satuan, titik/koma adalah pemisah ribuan (`77.377` = 77377); awalan `Rp` diabaikan.
6. Input cepat dan AI struk hanya *menebak* kategori. Tidak ada yang tersimpan sebelum pengguna menekan Simpan.
7. Struk: AI mengekstrak item, diskon, pajak, dan TOTAL. `selisih = Σitem − diskon + pajak − TOTAL`. Jika selisih ≠ 0, pengguna memilih memakai TOTAL struk atau jumlah item. Saat disimpan per item, nilai target dibagi proporsional ke tiap item (pembulatan ke bawah, sisa ke item terbesar) sehingga jumlahnya tepat sama dengan target.
8. Input cepat multi-baris:
   - Baris tanpa nominal yang memuat `hari ini`/`kemarin` (juga `kemaren`, `kmrn`) mengubah tanggal untuk baris-baris berikutnya.
   - Kata tanggal di awal baris bernominal hanya berlaku untuk baris itu.
   - Nominal diambil dari akhir baris (`25rb`, `25 rb`, `Rp 25.000`).
   - Kata kategori eksplisit di awal (`barang`, `jajan`, `layanan`, `transportasi`, `hadiah`, `lainnya`, `care`, `perawatan diri/rumah`) dibuang dari keterangan, kecuali `makan`.
   - Jika tidak ada kata kategori, kategori ditebak dari kata kunci. Jika tidak cocok, kategori kosong dan wajib dipilih.
   - Tombol simpan aktif hanya jika **semua** baris valid. Baris yang kurang dikoreksi lewat lembar koreksi.
9. Impor CSV:
   - Header wajib `tanggal,kategori,keterangan,jumlah`. Pemisah `,` atau `;`; BOM diabaikan; tanggal `YYYY-MM-DD` atau `DD/MM/YYYY`; jumlah dibaca dengan aturan 5.
   - Duplikat (tanggal + keterangan tanpa beda besar/kecil + jumlah), baik di database maupun di dalam file, dilewati.
   - Baris tidak valid dilaporkan dengan nomor barisnya.
   - Nama kategori dicocokkan tanpa beda besar/kecil. Label lama `Care` → Perawatan Diri dan `Biaya Bank` → Admin/Parkir. Nama lain yang tidak dikenal masuk **Lainnya**.
10. Ekspor:
    - **CSV**: format sama persis dengan format impor (bisa diimpor ulang).
    - **Excel bulanan**: sheet *Catatan* (format impor) dan sheet *Ringkasan* (per kategori: jumlah catatan, total, persen; ditambah baris Total).
    - File dibagikan lewat menu Bagikan Android.
11. Tombol pecahan (500, 1.000, 2.000, 5.000, 10.000, 20.000, 50.000, 100.000) selalu **menambah** ke jumlah saat ini, termasuk ke nominal yang diketik. Urungkan menghapus pecahan terakhir; Hapus mengosongkan jumlah. Penambahan yang melewati batas aturan 1 ditolak dengan pesan. Mengetik nominal mengganti seluruh isian. Rincian pecahan tidak disimpan.
12. Foto struk dikirim ke AI hanya saat pengguna mengambil/memilih foto. Ukurannya diperkecil ke sisi maksimal 1600 px, JPEG kualitas 85. Salinan foto disimpan di folder aplikasi dan ditautkan ke catatan (`foto_struk`).

## 4. Data Awal
- **Kategori (10)**, berurutan: Makan, Jajan, Layanan, Barang, Admin/Parkir, Transportasi, Perawatan Diri, Perawatan Rumah, Hadiah, Lainnya (bawaan). Setiap kategori punya ikon dan warna (lihat `lib/core/kategori_bawaan.dart`).
- **Pengeluaran**: kosong saat instalasi. Data lama di `pengeluaran.csv` (7 catatan, 25–26 Nov 2026, total Rp797.180) diimpor lewat Lainnya → Impor CSV.

## 5. Model Data
Lihat `docs/erd.md`. Ringkasnya:
- `kategori(id, nama UNIQUE NOCASE, ikon, warna, urutan, diarsipkan, bawaan)`
- `pengeluaran(id, tanggal TEXT YYYY-MM-DD, kategori_id → kategori.id, keterangan, jumlah INTEGER CHECK 1..1e9, sumber manual|cepat|struk|impor, foto_struk?, dibuat_pada, diubah_pada)`, indeks pada `tanggal`
- `pengaturan(kunci PK, nilai)`, berisi kunci `tema` (system|light|dark) dan `jalur_ai` (openrouter|deepseek)
- API key **tidak** disimpan di SQLite, melainkan di Android Keystore (`flutter_secure_storage`, kunci `api_key_<jalur>`).

## 6. Endpoint API
Aplikasi **tidak punya backend sendiri**, sehingga Swagger `/api-docs` tidak berlaku. Satu-satunya panggilan jaringan adalah ke API pihak ketiga yang kompatibel dengan OpenAI:

| Jalur | Endpoint | Model | Catatan |
|---|---|---|---|
| OpenRouter (default) | `POST https://openrouter.ai/api/v1/chat/completions` | `deepseek/deepseek-v4.1-flash` | `provider: {only: [fireworks, together, deepinfra], data_collection: deny, zdr: true}` |
| DeepSeek langsung | `POST https://api.deepseek.com/chat/completions` | `deepseek-flash` | Mengikuti kebijakan data DeepSeek |

Isi permintaan:
- `temperature: 0`, `max_tokens: 4000`, `response_format: {type: json_object}`.
- Pesan sistem berisi skema JSON dan daftar kategori. Pesan pengguna berisi teks + `image_url` data URL base64.

Isi balasan yang diharapkan: `{toko, tanggal|null, item:[{nama, jumlah, kategori}], diskon, pajak, total}`.

Kode galat yang ditangani:
- 401/403 → "API key ditolak"
- 402 → "Saldo/kredit API tidak cukup"
- Kode lain ≠ 200 → pesan dengan kode tersebut
- JSON tidak valid atau item kosong → "Struk tidak terbaca…"

Uji koneksi memakai permintaan teks 1 token ke endpoint yang sama.

## 7. Daftar Layar
Navigasi bawah 3 tab.
1. **Catatan** (tab):
   - Total hari ini, minggu ini, dan bulan ini, plus strip 7 hari (hari yang belum terjadi digambar putus-putus).
   - Daftar per tanggal beserta subtotal.
   - Kolom ketik ala chat: tombol kamera, tombol `+` untuk form lengkap, dan tombol simpan. Saat mengetik muncul pratinjau per baris; mengetuk baris membuka lembar koreksi.
2. **Catat lengkap / Ubah catatan** (halaman):
   - Jumlah besar dan tombol uang pecahan dengan rincian berkelompok, Urungkan, dan Hapus.
   - Grid kategori 5×2 berikon.
   - Keterangan dengan saran dari riwayat.
   - Tanggal: Hari ini / Kemarin / Pilih.
   - Mode ubah menambahkan tombol Hapus dan "Lihat foto struk".
3. **Scan struk** (halaman, tema gelap): pilih kamera/galeri/manual, keterangan privasi sesuai jalur, animasi pindai saat diproses, pesan galat di tempat.
4. **Tinjau struk** (halaman):
   - Kertas struk dengan rincian Subtotal/Diskon/Pajak/TOTAL.
   - Pilihan 1 catatan (keterangan dan kategori bisa diubah) atau per item (kategori per item bisa diganti).
   - Pilihan selisih (aturan 7) dan tanggal.
5. **Laporan** (tab):
   - Navigasi bulan, total, rata-rata per hari, jumlah catatan.
   - Kalender panas yang bisa diketuk.
   - Batang bertumpuk dan peringkat kategori dengan rincian.
   - Tombol Ekspor (CSV/Excel).
6. **Lainnya** (tab): daftar kategori (ubah nama/warna/arsip), Baca struk (jalur, API key, uji koneksi), Impor CSV, Ekspor semua data, Tema (Sistem/Terang/Gelap).

Setiap layar punya tombol `?` yang menjalankan walkthrough `showcaseview` ("Langkah X dari N"). Daftar langkahnya dibangun dinamis; contohnya, langkah daftar catatan dan langkah selisih hanya muncul bila elemennya ada.

## 8. Konfigurasi
- Android `applicationId`: `com.micha.catatan_pengeluaran`. Izin yang dipakai hanya `INTERNET`, untuk baca struk. Orientasi potret.
- API key diisi pengguna di Lainnya → Baca struk. **Tidak ada key yang ditanam di APK.**
- Font Plus Jakarta Sans dibundel di `assets/fonts` (lisensi OFL, `assets/fonts/OFL.txt`).
- `android/gradle.properties`: `kotlin.incremental=false` karena pub cache (C:) dan proyek (D:) berbeda drive.

## 9. Kebutuhan Non-fungsional
- **Privasi**: data catatan tidak pernah keluar dari HP kecuali diekspor pengguna. Foto struk hanya dikirim saat diproses; jalur default memakai ZDR tanpa training.
- **Offline**: semua fitur selain baca struk dan uji koneksi berjalan tanpa internet.
- **Ketepatan uang**: semua nominal `int` rupiah tanpa floating point.
- **Aksesibilitas**: target sentuh minimal 44 px; tombol uang dan sel kalender punya label semantik; tema terang dan gelap.
- **Bahasa**: UI berbahasa Indonesia; nama hari/bulan tanpa data locale.

## 10. Pengujian
`flutter test` (59 test, lulus 26 Nov 2026):
- `test/core_test.dart`: parser nominal, format rupiah, PecahanState, pembagian proporsional, tanggal, input cepat (termasuk format chat pengguna).
- `test/data_test.dart` (SQLite FFI in-memory):
  - Repository CRUD, CHECK jumlah, arsip kategori bawaan, pengaturan.
  - Validasi aturan 1–3.
  - Impor `pengeluaran.csv` (7 catatan, total 797.180, duplikat dilewati), galat per baris, CSV round-trip, Excel bulanan.
  - Klien AI dengan `MockClient`: body ZDR, jalur langsung, galat 401/402/500, JSON tidak valid, perapian teks kapital.
- `test/widget_test.dart`:
  - Walkthrough `?` di 7 layar/kondisi.
  - Tombol pecahan (tambah, urungkan, ketik + pecahan, simpan).
  - Input cepat multi-baris dengan koreksi.
  - Tinjau struk per item (pembagian diskon) dan selisih tak terjelaskan.
  - Scan tanpa API key; navigasi 3 tab.

Uji nyata:
- `dart run tool/uji_struk.dart openrouter|deepseek` dengan struk contoh `test/fixtures/struk_contoh.jpg`. Kedua jalur berhasil membaca 3 item, diskon Rp1.000, TOTAL Rp33.400, selisih 0.
- Alur lengkap di emulator Android 16 (API 36): impor CSV, input cepat, form, scan dari galeri, simpan per item, ekspor Excel ke menu Bagikan, uji koneksi.

## 11. Riwayat Perubahan
| Tanggal | Versi | Perubahan |
|---|---|---|
| 26 Nov 2026 | 0.1 | Rencana awal (`PLAN.md`), prototipe desain v1 |
| 26 Nov 2026 | 0.2 | Desain v2 (`design/prototype-v2.html`): input ala chat multi-baris, uang berbentuk lembaran, 3 tab. Transaksi berulang dibatalkan; kategori = 9 pilihan pengguna + Lainnya |
| 26 Nov 2026 | 1.0 | Implementasi Flutter Android: semua layar di atas, SQLite (sqflite), baca struk DeepSeek (OpenRouter ZDR/langsung), ekspor CSV + Excel, walkthrough `?`, 59 test |

### Keputusan yang masih terbuka
- **Format ekspor**: v1 menyediakan CSV dan Excel. PDF belum dibuat dan menunggu keputusan pengguna.
- **Jalur DeepSeek default**: OpenRouter ZDR (rekomendasi). DeepSeek langsung tersedia sebagai pilihan.
- **Pemetaan data lama**: usulan Service AC dan racun semut → Perawatan Rumah belum dikonfirmasi. Saat ini impor memakai label di CSV (Layanan/Barang); ubah manual setelah impor bila disetujui.

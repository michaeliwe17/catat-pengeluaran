# Panduan Pengguna — Catatan Pengeluaran

Aplikasi ini hanya punya satu peran: **pemilik HP**. Tidak ada login; semua data tersimpan di HP. Setiap layar punya tombol **?** di kanan atas untuk tur singkat langkah demi langkah.

Semua gambar di bawah adalah screenshot asli dari emulator Android (26 Nov 2026).

---

## 1. Layar Catatan

![Gambar 1 - Layar Catatan](screenshots/01-catatan.png)

*Gambar 1 - Layar Catatan: total hari ini/minggu ini/bulan ini, strip 7 hari, dan daftar per tanggal.*

- Angka besar menunjukkan total hari ini. Di bawahnya ada total minggu ini, total bulan ini, dan jumlah catatan hari ini.
- Strip minggu menampilkan pengeluaran per hari. Hari yang belum terjadi digambar putus-putus. Ketuk batang suatu hari untuk melompat ke catatannya.
- Ketuk satu catatan untuk mengubah atau menghapusnya. Catatan dari struk diberi tanda 🧾 *struk*.

## 2. Mencatat cepat seperti chat

![Gambar 2 - Input cepat multi-baris](screenshots/02-input-cepat.png)

*Gambar 2 - Input cepat multi-baris dengan pratinjau. Baris "care 45rb" ditandai karena keterangannya kosong.*

Ketik di kolom bawah persis seperti menulis chat. Boleh beberapa baris sekaligus:

```
kemarin
parkir motor 2rb
jajan es teh 5000
care 45rb
```

- **Nominal** di akhir baris: `25rb`, `25 rb`, `88k`, `1,5jt`, `60500`, `77.377`, `Rp 25.000`.
- **Kategori** bisa ditulis di awal (`barang`, `jajan`, `care`, …) atau ditebak dari kata kunci (`kfc` → Makan, `parkir` → Admin/Parkir).
- **Tanggal**: baris `kemarin` atau `hari ini` mengubah tanggal untuk baris-baris di bawahnya. `kemarin parkir 2rb` hanya berlaku untuk baris itu.
- Baris yang kurang lengkap ditandai jingga. Tombol simpan (panah ke atas) baru aktif setelah semua baris benar.

![Gambar 3 - Koreksi baris](screenshots/02b-koreksi-baris.png)

*Gambar 3 - Mengetuk baris pratinjau membuka lembar koreksi untuk mengisi keterangan dan memilih kategori.*

Tombol **+** di dalam kolom membuka form lengkap. Jika kolom berisi satu baris, isinya ikut dibawa ke form.

## 3. Form lengkap dan tombol uang

![Gambar 4 - Form dengan tombol uang pecahan](screenshots/03-form-pecahan.png)

*Gambar 4 - Form Catat pengeluaran: 50rb + 20rb + 5rb + 2rb = Rp77.000, kategori Jajan.*

1. **Jumlah**: ketik langsung, atau ketuk uang. Setiap ketukan *menambah* nilai. Rincian tampil berkelompok (mis. `50rb ×2`).
   - **Urungkan** menghapus uang terakhir yang diketuk; **Hapus** mengosongkan jumlah.
   - Nominal yang diketik (mis. 77.377) masih bisa ditambah uang (mis. +2rb untuk parkir).
2. **Kategori**: pilih salah satu dari 10 ikon.
3. **Keterangan**: saran dari riwayatmu muncul di bawah kolom.
4. **Tanggal**: Hari ini, Kemarin, atau Pilih… (paling lambat hari ini).
5. Tombol bawah menjelaskan isian yang kurang ("Isi jumlah", "Pilih kategori", "Isi keterangan"), lalu berubah menjadi **Simpan · Rp…**.

Pada mode ubah ada tombol **Hapus catatan ini**, dan untuk catatan dari struk ada tombol **Lihat foto struk**.

## 4. Scan struk dengan DeepSeek

Sebelum pertama kali dipakai, isi API key di **Lainnya → Baca struk** (lihat bagian 7).

![Gambar 5 - Layar Scan struk](screenshots/04-scan-struk.png)

*Gambar 5 - Layar Scan struk: Galeri, tombol potret, Manual, dan keterangan ke mana foto dikirim.*

![Gambar 6 - Struk sedang dibaca](screenshots/05-scan-memproses.png)

*Gambar 6 - Foto struk sedang dibaca DeepSeek (garis pindai hijau).*

![Gambar 7 - Tinjau struk per item](screenshots/06-tinjau-struk.png)

*Gambar 7 - Tinjau struk: hasil baca AI dalam bentuk kertas struk. Mode "3 catatan per item" membagi diskon Rp1.000 secara proporsional.*

- Cocokkan hasil dengan struk asli. Ketuk label kategori untuk menggantinya.
- **1 catatan**: satu catatan senilai TOTAL dengan keterangan nama toko (bisa diubah).
- **Per item**: satu catatan per barang. Diskon/pajak dibagi proporsional sehingga totalnya tetap sama dengan struk.
- Jika jumlah item tidak cocok dengan TOTAL dan tidak terjelaskan diskon/pajak, akan muncul pilihan memakai TOTAL struk atau jumlah item.
- Tidak ada yang tersimpan sampai kamu menekan **Simpan**.

## 5. Laporan bulanan dan ekspor

![Gambar 8 - Laporan bulanan](screenshots/07-laporan.png)

*Gambar 8 - Laporan November 2026: total, rata-rata per hari, kalender panas, dan peringkat kategori.*

- Panah kiri/kanan mengganti bulan.
- Di kalender, semakin gelap warnanya semakin besar pengeluaran hari itu. Ketuk tanggal untuk melihat totalnya.
- Ketuk kategori untuk melihat rinciannya.

![Gambar 9 - Pilihan format ekspor](screenshots/08-ekspor.png)

*Gambar 9 - Tombol Ekspor: pilih CSV atau Excel.*

![Gambar 10 - Membagikan file ekspor](screenshots/09-bagikan.png)

*Gambar 10 - File `pengeluaran-2026-11.xlsx` siap dibagikan ke Drive, Gmail, dan lainnya.*

- **CSV**: format yang sama dengan file impor, sehingga bisa diimpor ulang.
- **Excel**: sheet *Catatan* dan sheet *Ringkasan* (per kategori, persen, total).

## 6. Tur `?`

![Gambar 11 - Walkthrough](screenshots/10-walkthrough.png)

*Gambar 11 - Tombol ? menjalankan tur "Langkah 1 dari 6" di layar Catatan.*

Ketuk **Lanjut** untuk langkah berikutnya atau **Lewati** untuk keluar.

## 7. Lainnya: kategori, API key, data, tema

![Gambar 12 - Daftar kategori](screenshots/11-lainnya.png)

*Gambar 12 - Daftar kategori beserta jumlah catatannya.*

Ketuk kategori untuk mengubah nama atau warna, atau untuk mengarsipkannya. Kategori yang diarsipkan tidak muncul di pilihan, tetapi catatan lamanya tetap ada. **Lainnya** adalah kategori bawaan dan tidak bisa diarsipkan.

![Gambar 13 - Baca struk, data, dan tema](screenshots/11b-lainnya-struk.png)

*Gambar 13 - Pengaturan baca struk (jalur, API key tersamar, uji koneksi), impor/ekspor, dan tema.*

- **Jalur**:
  - **OpenRouter · ZDR** (disarankan): foto hanya diproses host yang tidak menyimpan data dan tidak memakainya untuk training.
  - **DeepSeek langsung**: mengikuti kebijakan data DeepSeek.
- **API key**: tempel key, tekan **Simpan key**, lalu **Uji koneksi**. Mengosongkan kolom lalu menekan Simpan akan menghapus key.
- **Impor CSV**: pilih file berformat `tanggal,kategori,keterangan,jumlah` (mis. `pengeluaran.csv`). Duplikat dilewati otomatis.
- **Ekspor semua data**: cadangan lengkap dalam CSV.
- **Tema**: Sistem, Terang, atau Gelap.

![Gambar 14 - Hasil impor CSV](screenshots/12-impor-selesai.png)

*Gambar 14 - Hasil impor `pengeluaran.csv`: 7 catatan diimpor.*

![Gambar 15 - Mode gelap](screenshots/13-mode-gelap.png)

*Gambar 15 - Layar Catatan dalam mode gelap.*

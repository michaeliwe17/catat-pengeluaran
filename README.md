# Catatan Pengeluaran

Aplikasi Android (Flutter) untuk mencatat pengeluaran harian:
- input cepat ala chat (`makan siang 25rb`, banyak baris sekaligus)
- tombol uang pecahan rupiah
- baca struk dengan DeepSeek (OpenRouter ZDR / langsung)
- laporan bulanan dan ekspor CSV/Excel

Semua data tersimpan di HP.

- Spesifikasi: [spec.md](spec.md)
- Panduan pengguna: [docs/user-guide.md](docs/user-guide.md)
- Dokumen teknis: [docs/dokumen-teknis.md](docs/dokumen-teknis.md)
- Panduan kerja di repo ini: [CLAUDE.md](CLAUDE.md)

```bash
flutter pub get && flutter test && flutter build apk --release
```

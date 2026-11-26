# ERD — Catatan Pengeluaran

Sumber diagram: [`diagrams/erd.mmd`](diagrams/erd.mmd) · Render: [`diagrams/erd.png`](diagrams/erd.png)

![ERD](diagrams/erd.png)

```mermaid
erDiagram
    KATEGORI ||--o{ PENGELUARAN : "dipakai oleh"
    KATEGORI {
        INTEGER id PK
        TEXT nama UK "unik, tanpa beda huruf besar/kecil"
        TEXT ikon "kunci ikon"
        INTEGER warna "ARGB"
        INTEGER urutan
        INTEGER diarsipkan "0/1"
        INTEGER bawaan "1 = Lainnya"
    }
    PENGELUARAN {
        INTEGER id PK
        TEXT tanggal "YYYY-MM-DD, <= hari ini"
        INTEGER kategori_id FK
        TEXT keterangan "1-100 karakter"
        INTEGER jumlah "1 .. 1.000.000.000"
        TEXT sumber "manual | cepat | struk | impor"
        TEXT foto_struk "path lokal, opsional"
        TEXT dibuat_pada
        TEXT diubah_pada
    }
    PENGATURAN {
        TEXT kunci PK "tema | jalur_ai"
        TEXT nilai
    }
```

## Catatan
- Skema dibuat di `Repository.buatSkema` (`lib/data/repository.dart`), versi database `1`. Foreign key aktif lewat `PRAGMA foreign_keys = ON`.
- `pengeluaran.jumlah` dijaga `CHECK (jumlah > 0 AND jumlah <= 1000000000)`; indeks `idx_pengeluaran_tanggal`.
- `kategori` tidak pernah dihapus (aturan bisnis 4), jadi relasi selalu valid. Arsip memakai kolom `diarsipkan`.
- `PENGATURAN` berdiri sendiri, tanpa relasi.
- API key **tidak** ada di database, melainkan di Android Keystore (`flutter_secure_storage`).

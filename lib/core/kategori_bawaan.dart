/// Definisi 10 kategori bawaan (keputusan pengguna: 9 kategori + Lainnya).
library;

class KategoriBawaan {
  const KategoriBawaan(this.nama, this.ikon, this.warna);
  final String nama;
  final String ikon; // kunci ikon, lihat widgets/kategori_ikon.dart
  final int warna; // ARGB
}

const String kategoriLainnya = 'Lainnya';

const List<KategoriBawaan> kategoriBawaan = [
  KategoriBawaan('Makan', 'makan', 0xFFC8692B),
  KategoriBawaan('Jajan', 'jajan', 0xFFB98A10),
  KategoriBawaan('Layanan', 'layanan', 0xFF4D78A6),
  KategoriBawaan('Barang', 'barang', 0xFF55606F),
  KategoriBawaan('Admin/Parkir', 'parkir', 0xFF7A7F87),
  KategoriBawaan('Transportasi', 'transportasi', 0xFF1F8A8A),
  KategoriBawaan('Perawatan Diri', 'diri', 0xFFB5577F),
  KategoriBawaan('Perawatan Rumah', 'rumah', 0xFF5E8A3A),
  KategoriBawaan('Hadiah', 'hadiah', 0xFFA8453A),
  KategoriBawaan(kategoriLainnya, 'lainnya', 0xFF8F8A80),
];

/// Pemetaan label kategori lama di `pengeluaran.csv` ke kategori baru.
const Map<String, String> aliasKategoriLama = {
  'care': 'Perawatan Diri',
  'biaya bank': 'Admin/Parkir',
};

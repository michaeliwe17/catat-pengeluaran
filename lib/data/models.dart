import '../core/tanggal.dart';

class Kategori {
  const Kategori({
    required this.id,
    required this.nama,
    required this.ikon,
    required this.warna,
    required this.urutan,
    this.diarsipkan = false,
    this.bawaan = false,
  });

  final int id;
  final String nama;
  final String ikon;
  final int warna;
  final int urutan;
  final bool diarsipkan;

  /// Kategori bawaan (Lainnya) tidak bisa diarsipkan.
  final bool bawaan;

  factory Kategori.dariMap(Map<String, Object?> m) => Kategori(
        id: m['id'] as int,
        nama: m['nama'] as String,
        ikon: m['ikon'] as String,
        warna: m['warna'] as int,
        urutan: m['urutan'] as int,
        diarsipkan: (m['diarsipkan'] as int) == 1,
        bawaan: (m['bawaan'] as int) == 1,
      );
}

enum Sumber { manual, cepat, struk, impor }

class Pengeluaran {
  const Pengeluaran({
    this.id,
    required this.tanggal,
    required this.kategoriId,
    required this.keterangan,
    required this.jumlah,
    this.sumber = Sumber.manual,
    this.fotoStruk,
    this.kategoriNama,
  });

  final int? id;
  final DateTime tanggal;
  final int kategoriId;
  final String keterangan;
  final int jumlah;
  final Sumber sumber;
  final String? fotoStruk;

  /// Diisi saat dibaca dengan JOIN ke tabel kategori.
  final String? kategoriNama;

  factory Pengeluaran.dariMap(Map<String, Object?> m) => Pengeluaran(
        id: m['id'] as int,
        tanggal: dariIso(m['tanggal'] as String),
        kategoriId: m['kategori_id'] as int,
        keterangan: m['keterangan'] as String,
        jumlah: m['jumlah'] as int,
        sumber: Sumber.values.byName(m['sumber'] as String),
        fotoStruk: m['foto_struk'] as String?,
        kategoriNama: m['kategori_nama'] as String?,
      );
}

/// Validasi aturan bisnis 1–3. Mengembalikan pesan galat atau `null`.
String? validasiPengeluaran({
  required int jumlah,
  required String keterangan,
  required DateTime tanggal,
  required DateTime hariIni,
}) {
  if (jumlah <= 0) return 'Jumlah harus lebih dari 0';
  if (jumlah > 1000000000) return 'Jumlah melebihi Rp1.000.000.000';
  final k = keterangan.trim();
  if (k.isEmpty) return 'Keterangan wajib diisi';
  if (k.length > 100) return 'Keterangan maksimal 100 karakter';
  if (tanggalSaja(tanggal).isAfter(tanggalSaja(hariIni))) return 'Tanggal tidak boleh melewati hari ini';
  return null;
}

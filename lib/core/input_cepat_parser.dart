import 'nominal_parser.dart';
import 'tanggal.dart';

/// Satu baris hasil input cepat.
class BarisCepat {
  const BarisCepat({
    required this.mentah,
    this.tanggal,
    this.kategori,
    this.keterangan = '',
    this.jumlah,
    this.galat,
  });

  final String mentah;
  final DateTime? tanggal;
  final String? kategori;
  final String keterangan;
  final int? jumlah;

  /// Pesan bila nominal tidak terbaca.
  final String? galat;

  /// Baris siap disimpan: nominal terbaca, kategori dan keterangan terisi.
  bool get valid => galat == null && jumlah != null && kategori != null && keterangan.trim().isNotEmpty;

  BarisCepat salin({String? kategori, String? keterangan}) => BarisCepat(
        mentah: mentah,
        tanggal: tanggal,
        kategori: kategori ?? this.kategori,
        keterangan: keterangan ?? this.keterangan,
        jumlah: jumlah,
        galat: galat,
      );
}

/// Kata kategori eksplisit di awal baris. Kata ini dibuang dari keterangan
/// kecuali `makan` (karena "makan siang …" adalah keterangan yang wajar).
const _prefix = <(String, String)>[
  ('perawatan diri', 'Perawatan Diri'),
  ('perawatan rumah', 'Perawatan Rumah'),
  ('admin/parkir', 'Admin/Parkir'),
  ('care', 'Perawatan Diri'),
  ('barang', 'Barang'),
  ('jajan', 'Jajan'),
  ('layanan', 'Layanan'),
  ('transportasi', 'Transportasi'),
  ('transport', 'Transportasi'),
  ('hadiah', 'Hadiah'),
  ('lainnya', 'Lainnya'),
  ('makan', 'Makan'),
];

/// Kata kunci untuk menebak kategori bila tidak disebut eksplisit.
final _kataKunci = <(RegExp, String)>[
  (RegExp(r'\b(makan|sarapan|nasi|kfc|mcd|warteg|pecak|bakso|soto|mie|ayam|padang)\b'), 'Makan'),
  (RegExp(r'\b(kopi|es|teh|boba|snack|gorengan|martabak|roti|cilok|seblak)\b'), 'Jajan'),
  (RegExp(r'\b(admin|parkir|tol)\b'), 'Admin/Parkir'),
  (RegExp(r'\b(bensin|pertalite|pertamax|gojek|grab|ojek|ojol|krl|mrt|bus|angkot|taksi|kereta)\b'), 'Transportasi'),
  (RegExp(r'\b(sunscreen|sabun|sampo|shampo|skincare|cukur|pangkas|odol|parfum)\b'), 'Perawatan Diri'),
  (RegExp(r'\b(service ac|servis|racun|semut|lampu|keran|galon|sapu|pel)\b'), 'Perawatan Rumah'),
  (RegExp(r'\b(laundry|jasa|kurir|ongkir|fotokopi|print)\b'), 'Layanan'),
  (RegExp(r'\b(kado|angpao|sumbangan|hadiah)\b'), 'Hadiah'),
  (RegExp(r'\b(mouse|kabel|baju|sepatu|charger|casing|beli)\b'), 'Barang'),
];

final _kataTanggal = RegExp(r'\b(hari ini|hr ini|kemarin|kemaren|kmrn|kmarin)\b');
final _awalTanggal = RegExp(r'^(hari ini|hr ini|kemarin|kemaren|kmrn|kmarin)\s*');
final _satuan = RegExp(r'^(rb|ribu|k|jt|juta)$');

DateTime _keTanggal(String kata, DateTime hariIni) =>
    kata.startsWith('h') ? hariIni : hariIni.subtract(const Duration(days: 1));

String _kapital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Mengurai teks multi-baris menjadi daftar catatan (aturan bisnis 8).
///
/// * Baris tanpa nominal yang memuat `hari ini`/`kemarin` mengubah tanggal
///   untuk baris-baris berikutnya.
/// * Kata tanggal di awal baris bernominal hanya berlaku untuk baris itu.
/// * Nominal diambil dari akhir baris (`25rb`, `25 rb`, `Rp 25.000`).
List<BarisCepat> parseInputCepat(String teks, DateTime hariIni) {
  final today = tanggalSaja(hariIni);
  var konteks = today;
  final hasil = <BarisCepat>[];

  for (var baris in teks.split('\n')) {
    baris = baris.trim().replaceFirst(RegExp(r'[:,;]+$'), '');
    if (baris.isEmpty) continue;
    final kecil = baris.toLowerCase();
    final token = baris.split(RegExp(r'\s+'));

    int? jumlah;
    var potong = token.length;
    if (token.length > 1 && _satuan.hasMatch(token.last.toLowerCase())) {
      jumlah = parseNominal(token.sublist(token.length - 2).join());
      if (jumlah != null) potong -= 2;
    }
    if (jumlah == null) {
      jumlah = parseNominal(token.last);
      if (jumlah != null) potong -= 1;
    }

    if (jumlah == null) {
      final t = _kataTanggal.firstMatch(kecil);
      if (t != null) {
        konteks = _keTanggal(t.group(1)!, today);
        continue;
      }
      hasil.add(BarisCepat(mentah: baris, galat: 'Nominal tidak terbaca'));
      continue;
    }

    final kata = token.sublist(0, potong);
    if (kata.isNotEmpty && RegExp(r'^rp\.?$', caseSensitive: false).hasMatch(kata.last)) {
      kata.removeLast();
    }
    var sisa = kata.join(' ');
    var tanggal = konteks;
    final awal = _awalTanggal.firstMatch(sisa.toLowerCase());
    if (awal != null) {
      tanggal = _keTanggal(awal.group(1)!, today);
      sisa = sisa.substring(awal.group(0)!.length);
    }

    String? kategori;
    final sisaKecil = sisa.toLowerCase();
    for (final (p, k) in _prefix) {
      if (sisaKecil == p || sisaKecil.startsWith('$p ')) {
        kategori = k;
        if (p != 'makan') sisa = sisa.substring(p.length).trim();
        break;
      }
    }
    if (kategori == null) {
      final cari = ' $sisaKecil ';
      for (final (re, k) in _kataKunci) {
        if (re.hasMatch(cari)) {
          kategori = k;
          break;
        }
      }
    }

    hasil.add(BarisCepat(
      mentah: baris,
      tanggal: tanggal,
      kategori: kategori,
      keterangan: _kapital(sisa.trim()),
      jumlah: jumlah,
    ));
  }
  return hasil;
}

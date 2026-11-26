import 'rupiah.dart';

final _pola = RegExp(r'^(\d+(?:[.,]\d+)*)(rb|ribu|k|jt|juta)?$');
final _desimal = RegExp(r'^\d+[.,]\d{1,2}$');

/// Membaca nominal dari teks bebas (aturan bisnis 5).
///
/// * `88rb`, `88k`, `88ribu` → 88.000
/// * `1,5jt`, `1.5jt` → 1.500.000
/// * `77.377`, `60500`, `Rp25.000` → apa adanya (titik/koma = pemisah ribuan)
///
/// Mengembalikan `null` bila tidak terbaca, ≤ 0, atau melewati [maxJumlah].
int? parseNominal(String raw) {
  var s = raw.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  s = s.replaceFirst(RegExp(r'^rp\.?'), '');
  final m = _pola.firstMatch(s);
  if (m == null) return null;
  final angka = m.group(1)!;
  final satuan = m.group(2);
  double nilai;
  if (satuan != null) {
    final kali = (satuan == 'jt' || satuan == 'juta') ? 1000000 : 1000;
    final dasar = _desimal.hasMatch(angka)
        ? double.parse(angka.replaceAll(',', '.'))
        : double.parse(angka.replaceAll(RegExp(r'[.,]'), ''));
    nilai = dasar * kali;
  } else {
    nilai = double.parse(angka.replaceAll(RegExp(r'[.,]'), ''));
  }
  final hasil = nilai.round();
  if (hasil <= 0 || hasil > maxJumlah) return null;
  return hasil;
}

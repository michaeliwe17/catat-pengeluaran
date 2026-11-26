/// Format dan konstanta uang rupiah. Semua nominal disimpan sebagai `int`
/// (rupiah bulat) agar tidak ada galat pembulatan.
library;

/// Batas maksimal satu catatan (aturan bisnis 1).
const int maxJumlah = 1000000000;

/// Pecahan yang tersedia di tombol uang (aturan bisnis 11).
const List<int> pecahanRupiah = [500, 1000, 2000, 5000, 10000, 20000, 50000, 100000];

/// `1234567` → `1.234.567`.
String ribuan(int n) {
  final neg = n < 0;
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return neg ? '-$buf' : buf.toString();
}

/// `88000` → `Rp88.000`; negatif → `−Rp1.000`.
String rupiah(int n) => n < 0 ? '−Rp${ribuan(-n)}' : 'Rp${ribuan(n)}';

/// Label singkat pecahan: `500`, `2rb`, `100rb`.
String labelPecahan(int v) => v >= 1000 ? '${v ~/ 1000}rb' : '$v';

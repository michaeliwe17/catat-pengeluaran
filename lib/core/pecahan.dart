import 'rupiah.dart';

/// Status isian jumlah: nominal yang diketik ([diketik]) ditambah tumpukan
/// pecahan yang diketuk ([tumpukan]), sesuai aturan bisnis 11.
class PecahanState {
  const PecahanState({this.diketik = 0, this.tumpukan = const []});

  final int diketik;
  final List<int> tumpukan;

  int get total => diketik + tumpukan.fold(0, (a, b) => a + b);
  bool get kosong => total == 0;

  /// Menambah satu pecahan. Mengembalikan `null` jika melewati [maxJumlah].
  PecahanState? tambah(int pecahan) {
    if (total + pecahan > maxJumlah) return null;
    return PecahanState(diketik: diketik, tumpukan: [...tumpukan, pecahan]);
  }

  PecahanState urungkan() => tumpukan.isEmpty
      ? this
      : PecahanState(diketik: diketik, tumpukan: tumpukan.sublist(0, tumpukan.length - 1));

  PecahanState hapus() => const PecahanState();

  /// Mengetik nominal manual mengganti seluruh isian (rincian pecahan direset).
  static PecahanState ketik(int nilai) => PecahanState(diketik: nilai);

  /// Rincian dikelompokkan dari pecahan terbesar: `{100000: 2, 50000: 1}`.
  Map<int, int> get rincian {
    final m = <int, int>{};
    for (final v in tumpukan) {
      m[v] = (m[v] ?? 0) + 1;
    }
    final kunci = m.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final k in kunci) k: m[k]!};
  }
}

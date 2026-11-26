/// Membagi [target] ke [nilai] secara proporsional (aturan bisnis 7).
///
/// Dipakai untuk menyebar diskon/pajak struk ke tiap item. Setiap bagian
/// dibulatkan ke bawah; sisa pembulatan diberikan ke item terbesar sehingga
/// jumlah hasil selalu sama persis dengan [target].
List<int> bagiProporsional(List<int> nilai, int target) {
  if (nilai.isEmpty) return const [];
  final total = nilai.fold<int>(0, (a, b) => a + b);
  if (total == 0) {
    final out = List<int>.filled(nilai.length, 0);
    out[0] = target;
    return out;
  }
  final out = [for (final v in nilai) (v * target) ~/ total];
  final sisa = target - out.fold<int>(0, (a, b) => a + b);
  var iMax = 0;
  for (var i = 1; i < nilai.length; i++) {
    if (nilai[i] > nilai[iMax]) iMax = i;
  }
  out[iMax] += sisa;
  return out;
}

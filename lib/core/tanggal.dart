/// Utilitas tanggal berbahasa Indonesia tanpa ketergantungan data locale.
library;

const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const hariSingkat = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const namaBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

DateTime tanggalSaja(DateTime d) => DateTime(d.year, d.month, d.day);

/// Format penyimpanan: `2026-11-26`.
String keIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dariIso(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

bool samaHari(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// `Kamis, 26 Nov`
String namaTanggal(DateTime d) => '${namaHari[d.weekday - 1]}, ${d.day} ${namaBulan[d.month - 1].substring(0, 3)}';

/// `Hari ini`, `Kemarin`, atau `Rabu, 25 Nov`.
String labelRelatif(DateTime d, DateTime hariIni) {
  final t = tanggalSaja(hariIni);
  if (samaHari(d, t)) return 'Hari ini';
  if (samaHari(d, t.subtract(const Duration(days: 1)))) return 'Kemarin';
  return namaTanggal(d);
}

/// Senin pada minggu yang memuat [d].
DateTime awalMinggu(DateTime d) => tanggalSaja(d).subtract(Duration(days: d.weekday - 1));

String namaBulanTahun(DateTime d) => '${namaBulan[d.month - 1]} ${d.year}';

import '../core/tanggal.dart';
import 'csv_excel.dart';
import 'models.dart';
import 'repository.dart';

class RingkasanImpor {
  const RingkasanImpor({required this.diimpor, required this.duplikat, required this.galat});
  final int diimpor;
  final int duplikat;
  final List<String> galat;

  String get pesan {
    final b = StringBuffer('$diimpor catatan diimpor');
    if (duplikat > 0) b.write(', $duplikat duplikat dilewati');
    if (galat.isNotEmpty) b.write(', ${galat.length} baris gagal');
    return b.toString();
  }
}

/// Impor CSV ke database (aturan bisnis 9): duplikat — di database maupun di
/// dalam file yang sama — dilewati, baris tidak valid dilaporkan.
Future<RingkasanImpor> imporCsv(Repository repo, String teks, DateTime hariIni) async {
  final kategori = await repo.semuaKategori();
  final hasil = bacaCsv(teks, kategori: [for (final k in kategori) k.nama], hariIni: hariIni);
  final idPerNama = {for (final k in kategori) k.nama: k.id};
  final baru = <Pengeluaran>[];
  final kunciFile = <String>{};
  var duplikat = 0;
  for (final b in hasil.baris) {
    final kunci = '${keIso(b.tanggal)}|${b.keterangan.toLowerCase()}|${b.jumlah}';
    if (kunciFile.contains(kunci) || await repo.sudahAda(b.tanggal, b.keterangan, b.jumlah)) {
      duplikat++;
      continue;
    }
    kunciFile.add(kunci);
    baru.add(Pengeluaran(
      tanggal: b.tanggal,
      kategoriId: idPerNama[b.kategori]!,
      keterangan: b.keterangan,
      jumlah: b.jumlah,
      sumber: Sumber.impor,
    ));
  }
  await repo.tambahBanyak(baru);
  return RingkasanImpor(diimpor: baru.length, duplikat: duplikat, galat: hasil.galat);
}

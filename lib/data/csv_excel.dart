import 'package:csv/csv.dart';
import 'package:excel/excel.dart';

import '../core/kategori_bawaan.dart';
import '../core/nominal_parser.dart';
import '../core/tanggal.dart';
import 'models.dart';

const headerCsv = ['tanggal', 'kategori', 'keterangan', 'jumlah'];

/// Baris CSV yang sudah tervalidasi, siap disimpan.
class BarisImpor {
  const BarisImpor(this.tanggal, this.kategori, this.keterangan, this.jumlah);
  final DateTime tanggal;
  final String kategori;
  final String keterangan;
  final int jumlah;
}

class HasilBacaCsv {
  HasilBacaCsv(this.baris, this.galat);
  final List<BarisImpor> baris;

  /// Pesan per baris yang gagal, mis. `Baris 4: jumlah tidak terbaca`.
  final List<String> galat;
}

DateTime? _bacaTanggal(String s) {
  s = s.trim();
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(s);
  if (iso != null) {
    return DateTime(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
  }
  final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(s);
  if (dmy != null) {
    return DateTime(int.parse(dmy[3]!), int.parse(dmy[2]!), int.parse(dmy[1]!));
  }
  return null;
}

/// Mencocokkan nama kategori dari CSV ke kategori yang ada (tanpa beda
/// huruf besar/kecil), termasuk label lama (`Care`, `Biaya Bank`).
/// Nama yang tidak dikenal masuk ke `Lainnya`.
String petakanKategori(String nama, List<String> tersedia) {
  final kecil = nama.trim().toLowerCase();
  for (final t in tersedia) {
    if (t.toLowerCase() == kecil) return t;
  }
  final alias = aliasKategoriLama[kecil];
  if (alias != null && tersedia.contains(alias)) return alias;
  return kategoriLainnya;
}

/// Membaca CSV berformat `tanggal,kategori,keterangan,jumlah`
/// (pemisah `,` atau `;`, BOM diabaikan).
HasilBacaCsv bacaCsv(String teks, {required List<String> kategori, required DateTime hariIni}) {
  teks = teks.replaceFirst('\uFEFF', '');
  final barisPertama = teks.split(RegExp(r'\r?\n')).first;
  final pemisah = barisPertama.contains(';') && !barisPertama.contains(',') ? ';' : ',';
  final rows = Csv(fieldDelimiter: pemisah).decode(teks);
  final hasil = <BarisImpor>[];
  final galat = <String>[];
  if (rows.isEmpty) return HasilBacaCsv(hasil, ['File kosong']);

  final header = rows.first.map((e) => e.toString().trim().toLowerCase()).toList();
  final idx = {for (final h in headerCsv) h: header.indexOf(h)};
  if (idx.values.any((i) => i < 0)) {
    return HasilBacaCsv(hasil, ['Header wajib: ${headerCsv.join(',')}']);
  }

  for (var i = 1; i < rows.length; i++) {
    final r = rows[i].map((e) => e.toString()).toList();
    if (r.every((c) => c.trim().isEmpty)) continue;
    String sel(String h) => idx[h]! < r.length ? r[idx[h]!].trim() : '';
    final nomor = i + 1;
    final tgl = _bacaTanggal(sel('tanggal'));
    final jumlah = parseNominal(sel('jumlah'));
    final ket = sel('keterangan');
    final err = tgl == null
        ? 'tanggal tidak terbaca'
        : jumlah == null
            ? 'jumlah tidak terbaca'
            : validasiPengeluaran(jumlah: jumlah, keterangan: ket, tanggal: tgl, hariIni: hariIni);
    if (err != null) {
      galat.add('Baris $nomor: ${err[0].toLowerCase()}${err.substring(1)}');
      continue;
    }
    hasil.add(BarisImpor(tgl!, petakanKategori(sel('kategori'), kategori), ket, jumlah!));
  }
  return HasilBacaCsv(hasil, galat);
}

final _csvTulis = Csv(lineDelimiter: '\n');

/// Ekspor CSV dengan format yang sama dengan format impor.
String tulisCsv(List<Pengeluaran> daftar) {
  final urut = [...daftar]..sort((a, b) {
      final c = a.tanggal.compareTo(b.tanggal);
      return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
    });
  return '${_csvTulis.encode([
        headerCsv,
        for (final p in urut) [keIso(p.tanggal), p.kategoriNama ?? '', p.keterangan, p.jumlah],
      ])}\n';
}

/// Ringkasan per kategori, urut dari total terbesar.
List<(String, int, int)> ringkasanKategori(List<Pengeluaran> daftar) {
  final m = <String, (int, int)>{};
  for (final p in daftar) {
    final k = p.kategoriNama ?? kategoriLainnya;
    final lama = m[k] ?? (0, 0);
    m[k] = (lama.$1 + p.jumlah, lama.$2 + 1);
  }
  final out = [for (final e in m.entries) (e.key, e.value.$1, e.value.$2)];
  out.sort((a, b) => b.$2.compareTo(a.$2));
  return out;
}

/// Ekspor bulanan Excel: sheet "Catatan" (format impor) + sheet "Ringkasan"
/// (per kategori, persentase, total) — aturan bisnis 10.
List<int> tulisExcelBulanan(List<Pengeluaran> daftar, DateTime bulan) {
  final excel = Excel.createExcel();
  final bawaan = excel.getDefaultSheet()!;
  excel.rename(bawaan, 'Catatan');
  final catatan = excel['Catatan'];
  final tebal = CellStyle(bold: true);
  catatan.appendRow([for (final h in headerCsv) TextCellValue(h)]);
  final urut = [...daftar]..sort((a, b) => a.tanggal.compareTo(b.tanggal));
  for (final p in urut) {
    catatan.appendRow([
      TextCellValue(keIso(p.tanggal)),
      TextCellValue(p.kategoriNama ?? ''),
      TextCellValue(p.keterangan),
      IntCellValue(p.jumlah),
    ]);
  }
  for (var c = 0; c < headerCsv.length; c++) {
    catatan.cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0)).cellStyle = tebal;
  }
  catatan.setColumnWidth(2, 36);

  final ring = excel['Ringkasan'];
  final total = daftar.fold<int>(0, (a, p) => a + p.jumlah);
  ring.appendRow([TextCellValue('Pengeluaran ${namaBulanTahun(bulan)}')]);
  ring.appendRow([]);
  ring.appendRow([TextCellValue('kategori'), TextCellValue('catatan'), TextCellValue('jumlah'), TextCellValue('persen')]);
  for (final (k, j, n) in ringkasanKategori(daftar)) {
    ring.appendRow([
      TextCellValue(k),
      IntCellValue(n),
      IntCellValue(j),
      DoubleCellValue(total == 0 ? 0 : double.parse((j * 100 / total).toStringAsFixed(1))),
    ]);
  }
  ring.appendRow([TextCellValue('Total'), IntCellValue(daftar.length), IntCellValue(total)]);
  ring.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).cellStyle = tebal;
  ring.setColumnWidth(0, 22);
  return excel.encode()!;
}

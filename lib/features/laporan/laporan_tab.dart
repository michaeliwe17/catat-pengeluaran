import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/rupiah.dart';
import '../../core/tanggal.dart';
import '../../core/tema.dart';
import '../../data/csv_excel.dart';
import '../../data/models.dart';
import '../../state.dart';
import '../../widgets/kategori.dart';
import '../../widgets/panduan.dart';

class LaporanTab extends ConsumerStatefulWidget {
  const LaporanTab({super.key});

  @override
  ConsumerState<LaporanTab> createState() => _LaporanTabState();
}

class _LaporanTabState extends ConsumerState<LaporanTab> with PanduanState {
  @override
  String get namaPanduan => 'laporan';

  DateTime? _bulan;
  DateTime? _hariDipilih;
  String? _kategoriTerbuka;

  Future<void> _ekspor(List<Pengeluaran> daftar, DateTime bulan) async {
    final pilihan = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
            child: Text('Ekspor ${namaBulanTahun(bulan)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Text('${daftar.length} catatan bulan ini.', style: TextStyle(color: c.w.ink2, fontSize: 13)),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('CSV'),
            subtitle: const Text('Format sama dengan impor: tanggal, kategori, keterangan, jumlah'),
            onTap: () => Navigator.pop(c, 'csv'),
          ),
          ListTile(
            leading: const Icon(Icons.grid_on_outlined),
            title: const Text('Excel (.xlsx)'),
            subtitle: const Text('Sheet Catatan + sheet Ringkasan per kategori dan total'),
            onTap: () => Navigator.pop(c, 'xlsx'),
          ),
          const SizedBox(height: 12),
        ]),
      ),
    );
    if (pilihan == null) return;
    final kode = '${bulan.year}-${bulan.month.toString().padLeft(2, '0')}';
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'pengeluaran-$kode.$pilihan'));
    if (pilihan == 'csv') {
      await file.writeAsString(tulisCsv(daftar), flush: true);
    } else {
      await file.writeAsBytes(tulisExcelBulanan(daftar, bulan), flush: true);
    }
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path)],
      subject: 'Pengeluaran ${namaBulanTahun(bulan)}',
    ));
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final hariIni = ref.watch(hariIniProvider);
    final bulan = _bulan ?? DateTime(hariIni.year, hariIni.month);
    final semua = ref.watch(pengeluaranProvider).value ?? const <Pengeluaran>[];
    final peta = ref.watch(petaKategoriProvider);
    final daftar = semua.where((x) => x.tanggal.year == bulan.year && x.tanggal.month == bulan.month).toList();
    final total = daftar.fold<int>(0, (a, x) => a + x.jumlah);
    final bulanIni = bulan.year == hariIni.year && bulan.month == hariIni.month;
    final jumlahHari = DateUtils.getDaysInMonth(bulan.year, bulan.month);
    final hariBerjalan = bulanIni ? hariIni.day : jumlahHari;
    final ringkasan = ringkasanKategori(daftar);
    final dipilih = _hariDipilih != null && _hariDipilih!.month == bulan.month && _hariDipilih!.year == bulan.year
        ? _hariDipilih!
        : (bulanIni ? hariIni : DateTime(bulan.year, bulan.month, 1));

    panduan.atur([
      ('bulan', 'Ganti bulan yang ditampilkan.'),
      ('total', 'Total pengeluaran bulan ini dan rata-rata per hari.'),
      ('kalender', 'Semakin gelap, semakin besar pengeluaran hari itu. Ketuk tanggal untuk melihat totalnya.'),
      if (ringkasan.isNotEmpty) ('kategori', 'Kategori dari yang terbesar. Ketuk untuk melihat rinciannya.'),
      ('ekspor', 'Ekspor catatan bulan ini ke CSV atau Excel, lalu bagikan.'),
    ]);

    final perHari = <String, int>{};
    for (final x in daftar) {
      perHari.update(keIso(x.tanggal), (v) => v + x.jumlah, ifAbsent: () => x.jumlah);
    }
    final maks = perHari.values.fold(1, math.max);
    final catatanHari = daftar.where((x) => samaHari(x.tanggal, dipilih)).toList();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
        child: Row(children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: panduan.sorot(
            context,
            'bulan',
            Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => _bulan = DateTime(bulan.year, bulan.month - 1)),
              ),
              Flexible(
                child: Text(namaBulanTahun(bulan),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                icon: const Icon(Icons.chevron_right),
                onPressed: bulanIni ? null : () => setState(() => _bulan = DateTime(bulan.year, bulan.month + 1)),
              ),
            ]),
              ),
            ),
          ),
          panduan.sorot(
            context,
            'ekspor',
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 14)),
              onPressed: daftar.isEmpty ? null : () => _ekspor(daftar, bulan),
              child: const Text('Ekspor'),
            ),
          ),
          TombolBantuan(onTekan: panduan.mulai),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          panduan.sorot(
            context,
            'total',
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Total pengeluaran', style: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(rupiah(total), style: gayaAngka(context, 38)),
                const SizedBox(height: 10),
                Wrap(spacing: 22, runSpacing: 8, children: [
                  _Stat(
                    rupiah(hariBerjalan == 0 ? 0 : (total / hariBerjalan).round()),
                    'Rata-rata/hari (1–$hariBerjalan ${namaBulan[bulan.month - 1].substring(0, 3)})',
                  ),
                  _Stat('${daftar.length}', 'Catatan'),
                ]),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
            child: panduan.sorot(
              context,
              'kalender',
              Container(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                decoration: BoxDecoration(color: w.surface, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  Row(children: [
                    for (final h in hariSingkat)
                      Expanded(
                        child: Text(h,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10.5, color: w.ink3, fontWeight: FontWeight.w700)),
                      ),
                  ]),
                  const SizedBox(height: 6),
                  GridView.count(
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: 1.2,
                    children: [
                      for (var i = 1; i < DateTime(bulan.year, bulan.month, 1).weekday; i++) const SizedBox(),
                      for (var d = 1; d <= jumlahHari; d++)
                        _SelKalender(
                          tanggal: DateTime(bulan.year, bulan.month, d),
                          nilai: perHari[keIso(DateTime(bulan.year, bulan.month, d))] ?? 0,
                          maks: maks,
                          hariIni: hariIni,
                          dipilih: samaHari(dipilih, DateTime(bulan.year, bulan.month, d)),
                          onTap: () => setState(() => _hariDipilih = DateTime(bulan.year, bulan.month, d)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: Text(namaTanggal(dipilih), style: TextStyle(fontSize: 13, color: w.ink2))),
                    Text(
                      catatanHari.isEmpty
                          ? 'Tidak ada catatan'
                          : '${rupiah(catatanHari.fold(0, (a, x) => a + x.jumlah))} · ${catatanHari.length} catatan',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: angkaTabular),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
          if (ringkasan.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Text('Belum ada catatan di ${namaBulanTahun(bulan)}.',
                  textAlign: TextAlign.center, style: TextStyle(color: w.ink2)),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 8),
              child: Row(children: [
                Expanded(
                  child: Text('PER KATEGORI',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: .9, color: w.ink3)),
                ),
                Text('${ringkasan.length} kategori', style: TextStyle(fontSize: 11.5, color: w.ink3)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 12,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (var i = 0; i < ringkasan.length; i++) ...[
                      if (i > 0) const SizedBox(width: 2),
                      Expanded(
                        flex: math.max(1, (ringkasan[i].$2 * 1000 / total).round()),
                        child: ColoredBox(color: Color(peta[ringkasan[i].$1]?.warna ?? 0xFF8F8A80)),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: panduan.sorot(
                context,
                'kategori',
                Container(
                  decoration: BoxDecoration(color: w.surface, borderRadius: BorderRadius.circular(18)),
                  clipBehavior: Clip.antiAlias,
                  child: Column(children: [
                    for (var i = 0; i < ringkasan.length; i++) ...[
                      if (i > 0) const Divider(),
                      _BarisKategori(
                        kategori: peta[ringkasan[i].$1],
                        nama: ringkasan[i].$1,
                        jumlah: ringkasan[i].$2,
                        catatan: ringkasan[i].$3,
                        persen: ringkasan[i].$2 * 100 / total,
                        terbuka: _kategoriTerbuka == ringkasan[i].$1,
                        rincian: daftar.where((x) => x.kategoriNama == ringkasan[i].$1).toList()
                          ..sort((a, b) => b.jumlah.compareTo(a.jumlah)),
                        onTap: () => setState(
                            () => _kategoriTerbuka = _kategoriTerbuka == ringkasan[i].$1 ? null : ringkasan[i].$1),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ],
        ]),
        ),
      ),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.nilai, this.label);
  final String nilai, label;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(nilai, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: angkaTabular)),
        Text(label, style: TextStyle(fontSize: 12, color: context.w.ink2)),
      ]);
}

class _SelKalender extends StatelessWidget {
  const _SelKalender({
    required this.tanggal,
    required this.nilai,
    required this.maks,
    required this.hariIni,
    required this.dipilih,
    required this.onTap,
  });
  final DateTime tanggal, hariIni;
  final int nilai, maks;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final nanti = tanggal.isAfter(hariIni);
    final ada = nilai > 0;
    final warna = ada ? Color.lerp(w.surface2, w.accent, .25 + .75 * math.sqrt(nilai / maks))! : w.surface2;
    return Semantics(
      label: '${namaTanggal(tanggal)} ${rupiah(nilai)}',
      button: !nanti,
      excludeSemantics: true,
      child: InkWell(
        onTap: nanti ? null : onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: nanti ? Colors.transparent : warna,
            borderRadius: BorderRadius.circular(9),
            border: nanti
                ? Border.all(color: w.line)
                : dipilih
                    ? Border.all(color: w.ink, width: 2)
                    : null,
          ),
          child: Text(
            '${tanggal.day}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: samaHari(tanggal, hariIni) ? FontWeight.w800 : FontWeight.w600,
              color: nanti ? w.ink3 : (ada ? Colors.white : w.ink2),
              decoration: samaHari(tanggal, hariIni) ? TextDecoration.underline : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarisKategori extends StatelessWidget {
  const _BarisKategori({
    required this.kategori,
    required this.nama,
    required this.jumlah,
    required this.catatan,
    required this.persen,
    required this.terbuka,
    required this.rincian,
    required this.onTap,
  });
  final Kategori? kategori;
  final String nama;
  final int jumlah, catatan;
  final double persen;
  final bool terbuka;
  final List<Pengeluaran> rincian;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Column(children: [
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(children: [
            KategoriIkon(kategori: kategori),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nama, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('$catatan catatan', style: TextStyle(fontSize: 12, color: w.ink2)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(rupiah(jumlah), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: angkaTabular)),
              Text('${persen.toStringAsFixed(1).replaceAll('.', ',')}%', style: TextStyle(fontSize: 12, color: w.ink2)),
            ]),
          ]),
        ),
      ),
      if (terbuka)
        Padding(
          padding: const EdgeInsets.fromLTRB(64, 0, 14, 10),
          child: Column(children: [
            for (final x in rincian)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(
                    child: Text('${x.keterangan} · ${x.tanggal.day} ${namaBulan[x.tanggal.month - 1].substring(0, 3)}',
                        style: TextStyle(fontSize: 13, color: w.ink2), overflow: TextOverflow.ellipsis),
                  ),
                  Text(rupiah(x.jumlah), style: TextStyle(fontSize: 13, color: w.ink2, fontFeatures: angkaTabular)),
                ]),
              ),
          ]),
        ),
    ]);
  }
}

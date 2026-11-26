import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/input_cepat_parser.dart';
import '../../core/rupiah.dart';
import '../../core/tanggal.dart';
import '../../core/tema.dart';
import '../../data/models.dart';
import '../../state.dart';
import '../../widgets/kategori.dart';
import '../../widgets/panduan.dart';
import '../form/form_screen.dart';
import '../struk/scan_screen.dart';

class CatatanTab extends ConsumerStatefulWidget {
  const CatatanTab({super.key});

  @override
  ConsumerState<CatatanTab> createState() => _CatatanTabState();
}

class _CatatanTabState extends ConsumerState<CatatanTab> with PanduanState {
  @override
  String get namaPanduan => 'catatan';

  final _ketik = TextEditingController();
  final _fokus = FocusNode();
  final _kunciHari = <String, GlobalKey>{};

  /// Koreksi manual per baris mentah (kategori/keterangan).
  final Map<String, BarisCepat> _koreksi = {};
  List<BarisCepat> _baris = const [];

  @override
  void dispose() {
    _ketik.dispose();
    _fokus.dispose();
    super.dispose();
  }

  void _urai() {
    final hasil = parseInputCepat(_ketik.text, ref.read(hariIniProvider));
    setState(() {
      _baris = [
        for (final b in hasil)
          if (_koreksi[b.mentah] case final k?)
            b.salin(kategori: k.kategori, keterangan: k.keterangan)
          else
            b,
      ];
    });
  }

  Future<void> _simpan() async {
    final peta = ref.read(petaKategoriProvider);
    final repo = ref.read(repoProvider);
    final siap = _baris.where((b) => b.valid).toList();
    await repo.tambahBanyak([
      for (final b in siap)
        Pengeluaran(
          tanggal: b.tanggal!,
          kategoriId: peta[b.kategori]!.id,
          keterangan: b.keterangan.trim(),
          jumlah: b.jumlah!,
          sumber: Sumber.cepat,
        ),
    ]);
    ref.read(revisiProvider.notifier).naik();
    final total = siap.fold<int>(0, (a, b) => a + b.jumlah!);
    _ketik.clear();
    _koreksi.clear();
    setState(() => _baris = const []);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(siap.length == 1
          ? 'Tersimpan: ${siap.first.keterangan} ${rupiah(total)}'
          : '${siap.length} catatan tersimpan · ${rupiah(total)}'),
    ));
  }

  Future<void> _koreksiBaris(int i) async {
    final b = _baris[i];
    final daftar = ref.read(kategoriProvider).value ?? const [];
    final hasil = await showModalBottomSheet<BarisCepat>(
      context: context,
      isScrollControlled: true,
      builder: (c) => _LembarKoreksi(baris: b, kategori: daftar),
    );
    if (hasil == null) return;
    _koreksi[b.mentah] = hasil;
    _urai();
  }

  Future<void> _bukaForm() async {
    _fokus.unfocus();
    final peta = ref.read(petaKategoriProvider);
    final calon = _baris.where((b) => b.galat == null).toList();
    Pengeluaran? isi;
    if (calon.length == 1) {
      final b = calon.first;
      isi = Pengeluaran(
        tanggal: b.tanggal!,
        kategoriId: peta[b.kategori]?.id ?? -1,
        keterangan: b.keterangan,
        jumlah: b.jumlah!,
        kategoriNama: b.kategori,
      );
    }
    final tersimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormScreen(isian: isi)),
    );
    if (tersimpan == true && isi != null) {
      _ketik.clear();
      _koreksi.clear();
      setState(() => _baris = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final hariIni = ref.watch(hariIniProvider);
    final data = ref.watch(pengeluaranProvider);
    final peta = ref.watch(petaKategoriProvider);
    final semua = data.value ?? const <Pengeluaran>[];

    panduan.atur([
      ('ringkasan', 'Total hari ini, minggu ini, dan bulan ini.'),
      ('minggu', 'Pengeluaran per hari minggu ini. Hari yang belum terjadi digambar putus-putus.'),
      if (semua.isNotEmpty) ('daftar', 'Catatan per tanggal. Ketuk satu baris untuk mengubah atau menghapusnya.'),
      ('ketik', 'Ketik seperti chat, misalnya "makan siang 25rb". Bisa beberapa baris sekaligus; baris "kemarin" mengubah tanggal baris di bawahnya.'),
      ('kamera', 'Foto struk, lalu DeepSeek membacanya untukmu.'),
      ('form', 'Form lengkap dengan tombol uang pecahan.'),
    ]);

    final valid = _baris.isNotEmpty && _baris.every((b) => b.valid);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 12, 4),
        child: Row(children: [
          const Expanded(child: Text('Pengeluaran', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
          TombolBantuan(onTekan: panduan.mulai),
        ]),
      ),
      Expanded(
        child: Stack(children: [
          if (data.isLoading && data.value == null)
            const Center(child: CircularProgressIndicator())
          else
            _Daftar(
              semua: semua,
              hariIni: hariIni,
              peta: peta,
              panduan: panduan,
              kunciHari: _kunciHari,
            ),
          if (_baris.isNotEmpty)
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: _Pratinjau(baris: _baris, peta: peta, hariIni: hariIni, onKoreksi: _koreksiBaris),
            ),
        ]),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(color: w.bg, border: Border(top: BorderSide(color: w.line))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          panduan.sorot(
            context,
            'kamera',
            _Bulat(
              ikon: Icons.photo_camera_outlined,
              label: 'Scan struk',
              onTap: () {
                _fokus.unfocus();
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanStrukScreen()));
              },
            ),
            radius: 24,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: panduan.sorot(
              context,
              'ketik',
              Container(
                decoration: BoxDecoration(
                  color: w.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _fokus.hasFocus ? w.accent : w.line, width: 1.5),
                ),
                padding: const EdgeInsets.only(left: 14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Focus(
                      onFocusChange: (_) => setState(() {}),
                      child: TextField(
                        key: const Key('isian-cepat'),
                        controller: _ketik,
                        focusNode: _fokus,
                        minLines: 1,
                        maxLines: 5,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.none,
                        onChanged: (_) => _urai(),
                        decoration: const InputDecoration(
                          hintText: 'makan siang 25rb',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                  panduan.sorot(
                    context,
                    'form',
                    IconButton(
                      tooltip: 'Form lengkap',
                      onPressed: _bukaForm,
                      icon: Icon(Icons.add_rounded, color: w.ink2),
                    ),
                    radius: 24,
                  ),
                ]),
              ),
              radius: 22,
            ),
          ),
          const SizedBox(width: 6),
          _Bulat(
            ikon: Icons.arrow_upward_rounded,
            label: 'Simpan',
            utama: true,
            onTap: valid ? _simpan : null,
          ),
        ]),
      ),
    ]);
  }
}

class _Bulat extends StatelessWidget {
  const _Bulat({required this.ikon, required this.label, required this.onTap, this.utama = false});
  final IconData ikon;
  final String label;
  final VoidCallback? onTap;
  final bool utama;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final aktif = onTap != null;
    return Tooltip(
      message: label,
      child: Material(
        shape: CircleBorder(side: utama ? BorderSide.none : BorderSide(color: w.line, width: 1.5)),
        color: utama ? (aktif ? w.accent : w.surface2) : w.surface,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(ikon, color: utama ? (aktif ? w.accentInk : w.ink3) : w.ink),
          ),
        ),
      ),
    );
  }
}

class _Daftar extends StatelessWidget {
  const _Daftar({
    required this.semua,
    required this.hariIni,
    required this.peta,
    required this.panduan,
    required this.kunciHari,
  });

  final List<Pengeluaran> semua;
  final DateTime hariIni;
  final Map<String, Kategori> peta;
  final Panduan panduan;
  final Map<String, GlobalKey> kunciHari;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    int jumlah(Iterable<Pengeluaran> x) => x.fold(0, (a, p) => a + p.jumlah);
    final senin = awalMinggu(hariIni);
    final minggu = [for (var i = 0; i < 7; i++) senin.add(Duration(days: i))];
    final perHari = <String, List<Pengeluaran>>{};
    for (final p in semua) {
      (perHari[keIso(p.tanggal)] ??= []).add(p);
    }
    final hariIniList = perHari[keIso(hariIni)] ?? const [];
    final bulanIni = semua.where((p) => p.tanggal.year == hariIni.year && p.tanggal.month == hariIni.month);
    final mingguIni = semua.where((p) => !p.tanggal.isBefore(senin) && !p.tanggal.isAfter(hariIni));
    final nilaiMinggu = [for (final d in minggu) jumlah(perHari[keIso(d)] ?? const [])];
    final maks = nilaiMinggu.fold(1, (a, b) => b > a ? b : a);
    final hari = perHari.keys.toList()..sort((a, b) => b.compareTo(a));

    Widget stat(String nilai, String label) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(nilai, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: angkaTabular, color: w.ink)),
          Text(label, style: TextStyle(fontSize: 12, color: w.ink2)),
        ]);

    return CustomScrollView(cacheExtent: 800, slivers: [
      SliverToBoxAdapter(
        child: panduan.sorot(
          context,
          'ringkasan',
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hari ini · ${namaTanggal(hariIni)}',
                  style: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              _AngkaBesar(nilai: jumlah(hariIniList), ukuran: 44),
              const SizedBox(height: 12),
              Wrap(spacing: 22, runSpacing: 8, children: [
                stat(rupiah(jumlah(mingguIni)), 'Minggu ini'),
                stat(rupiah(jumlah(bulanIni)), namaBulan[hariIni.month - 1]),
                stat('${hariIniList.length}', 'Catatan hari ini'),
              ]),
            ]),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
          child: panduan.sorot(
            context,
            'minggu',
            Container(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
              decoration: BoxDecoration(color: w.surface, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _BatangHari(
                      tanggal: minggu[i],
                      nilai: nilaiMinggu[i],
                      maks: maks,
                      hariIni: hariIni,
                      onTap: perHari.containsKey(keIso(minggu[i]))
                          ? () {
                              final c = kunciHari[keIso(minggu[i])]?.currentContext;
                              if (c != null) {
                                Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
                              }
                            }
                          : null,
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
      if (hari.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(30, 60, 30, 30),
            child: Column(children: [
              Text('Belum ada catatan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: w.ink)),
              const SizedBox(height: 4),
              Text('Ketik di bawah, misalnya “makan siang 25rb”.\nData lama bisa diimpor dari Lainnya → Impor CSV.',
                  textAlign: TextAlign.center, style: TextStyle(color: w.ink2, height: 1.5)),
            ]),
          ),
        )
      else
        SliverList.builder(
          itemCount: hari.length,
          itemBuilder: (context, i) {
            final grup = _GrupHari(
              key: kunciHari.putIfAbsent(hari[i], GlobalKey.new),
              tanggal: dariIso(hari[i]),
              hariIni: hariIni,
              daftar: perHari[hari[i]]!,
              peta: peta,
            );
            // Hanya grup pertama yang disorot walkthrough (selalu terlihat di awal).
            return i == 0 ? panduan.sorot(context, 'daftar', grup) : grup;
          },
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 120)),
    ]);
  }
}

class _AngkaBesar extends StatelessWidget {
  const _AngkaBesar({required this.nilai, required this.ukuran});
  final int nilai;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Semantics(
      label: rupiah(nilai),
      excludeSemantics: true,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: EdgeInsets.only(top: ukuran * .1, right: 4),
          child: Text('Rp', style: TextStyle(fontSize: ukuran * .45, fontWeight: FontWeight.w700, color: w.ink3)),
        ),
        Text(ribuan(nilai), style: gayaAngka(context, ukuran)),
      ]),
    );
  }
}

class _BatangHari extends StatelessWidget {
  const _BatangHari({required this.tanggal, required this.nilai, required this.maks, required this.hariIni, this.onTap});
  final DateTime tanggal;
  final int nilai, maks;
  final DateTime hariIni;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final nanti = tanggal.isAfter(hariIni);
    final hariIniKah = samaHari(tanggal, hariIni);
    final tinggi = nilai == 0 ? 0.0 : (nilai / maks).clamp(.08, 1.0) * 64;
    return Semantics(
      label: '${namaTanggal(tanggal)} ${rupiah(nilai)}',
      button: onTap != null,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(children: [
          SizedBox(
            height: 15,
            child: Text(
              nilai == 0 ? '' : (nilai >= 1000 ? '${(nilai / 1000).round()}k' : '$nilai'),
              style: TextStyle(fontSize: 10.5, color: w.ink2, fontFeatures: angkaTabular),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 26,
            height: 64,
            child: CustomPaint(
              painter: nanti ? _GarisPutus(w.line) : null,
              child: nanti
                  ? null
                  : Container(
                      decoration: BoxDecoration(color: w.surface2, borderRadius: BorderRadius.circular(7)),
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: tinggi,
                        decoration: BoxDecoration(
                          color: hariIniKah ? w.accent : w.ink,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${hariSingkat[tanggal.weekday - 1]} ${tanggal.day}',
            maxLines: 1,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: hariIniKah ? w.ink : w.ink3,
            ),
          ),
        ]),
      ),
    );
  }
}

class _GarisPutus extends CustomPainter {
  _GarisPutus(this.warna);
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(7)));
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), cat);
      }
    }
  }

  @override
  bool shouldRepaint(_GarisPutus old) => old.warna != warna;
}

class _GrupHari extends ConsumerWidget {
  const _GrupHari({super.key, required this.tanggal, required this.hariIni, required this.daftar, required this.peta});
  final DateTime tanggal, hariIni;
  final List<Pengeluaran> daftar;
  final Map<String, Kategori> peta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = context.w;
    final rel = labelRelatif(tanggal, hariIni);
    final judul = rel == namaTanggal(tanggal) ? rel : '$rel · ${namaTanggal(tanggal)}';
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
          child: Row(children: [
            Expanded(child: Text(judul, style: TextStyle(fontSize: 13, color: w.ink2, fontWeight: FontWeight.w600))),
            Text(rupiah(daftar.fold(0, (a, p) => a + p.jumlah)),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, fontFeatures: angkaTabular)),
          ]),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: w.surface, borderRadius: BorderRadius.circular(18)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < daftar.length; i++) ...[
              if (i > 0) const Divider(indent: 64),
              BarisPengeluaran(p: daftar[i], kategori: peta[daftar[i].kategoriNama]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class BarisPengeluaran extends StatelessWidget {
  const BarisPengeluaran({super.key, required this.p, required this.kategori});
  final Pengeluaran p;
  final Kategori? kategori;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return InkWell(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        Navigator.push(context, MaterialPageRoute(builder: (_) => FormScreen(isian: p)));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(children: [
          KategoriIkon(kategori: kategori),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.keterangan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              Row(children: [
                Flexible(
                  child: Text(p.kategoriNama ?? '',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: w.ink2)),
                ),
                if (p.sumber == Sumber.struk) ...[
                  Text(' · ', style: TextStyle(color: w.ink2)),
                  Icon(Icons.receipt_long_outlined, size: 13, color: w.ink2),
                  Text(' struk', style: TextStyle(fontSize: 12.5, color: w.ink2)),
                ],
              ]),
            ]),
          ),
          Text(rupiah(p.jumlah), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: angkaTabular)),
        ]),
      ),
    );
  }
}

class _Pratinjau extends StatelessWidget {
  const _Pratinjau({required this.baris, required this.peta, required this.hariIni, required this.onKoreksi});
  final List<BarisCepat> baris;
  final Map<String, Kategori> peta;
  final DateTime hariIni;
  final ValueChanged<int> onKoreksi;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final total = baris.where((b) => b.valid).fold<int>(0, (a, b) => a + b.jumlah!);
    return Material(
      color: w.surface,
      elevation: 8,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 300),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(children: [
              Expanded(
                child: Text('Terbaca ${baris.length} catatan',
                    style: TextStyle(fontSize: 12, color: w.ink2, fontWeight: FontWeight.w600)),
              ),
              Text(rupiah(total), style: TextStyle(fontSize: 12, color: w.ink2, fontWeight: FontWeight.w700)),
            ]),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 4),
              itemCount: baris.length,
              separatorBuilder: (_, _) => const Divider(indent: 52),
              itemBuilder: (c, i) {
                final b = baris[i];
                if (b.galat != null) {
                  return ListTile(
                    dense: true,
                    leading: KategoriIkon(kategori: null, ukuran: 28),
                    title: Text(b.mentah, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${b.galat}. Contoh: 25rb, 60500, 1,5jt',
                        style: TextStyle(color: w.warn, fontWeight: FontWeight.w700)),
                  );
                }
                final kurang = b.kategori == null
                    ? 'Pilih kategori'
                    : b.keterangan.trim().isEmpty
                        ? 'Isi keterangan'
                        : null;
                return ListTile(
                  key: Key('pratinjau-$i'),
                  dense: true,
                  onTap: () => onKoreksi(i),
                  leading: KategoriIkon(kategori: peta[b.kategori], ukuran: 28),
                  title: Text(
                    b.keterangan.isEmpty ? 'Keterangan kosong' : b.keterangan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontStyle: b.keterangan.isEmpty ? FontStyle.italic : null,
                      color: b.keterangan.isEmpty ? w.warn : w.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${kurang ?? b.kategori} · ${labelRelatif(b.tanggal!, hariIni)}',
                    style: TextStyle(
                      color: kurang != null ? w.warn : w.ink2,
                      fontWeight: kurang != null ? FontWeight.w700 : null,
                    ),
                  ),
                  trailing: Text(rupiah(b.jumlah!),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: angkaTabular)),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _LembarKoreksi extends StatefulWidget {
  const _LembarKoreksi({required this.baris, required this.kategori});
  final BarisCepat baris;
  final List<Kategori> kategori;

  @override
  State<_LembarKoreksi> createState() => _LembarKoreksiState();
}

class _LembarKoreksiState extends State<_LembarKoreksi> {
  late final _ket = TextEditingController(text: widget.baris.keterangan);
  late String? _kat = widget.baris.kategori;

  @override
  void dispose() {
    _ket.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final b = widget.baris;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Koreksi baris', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('“${b.mentah}” · ${rupiah(b.jumlah!)}', style: TextStyle(color: w.ink2, fontSize: 13)),
            const SizedBox(height: 14),
            TextField(
              key: const Key('koreksi-keterangan'),
              controller: _ket,
              maxLength: 100,
              autofocus: b.keterangan.isEmpty,
              decoration: const InputDecoration(labelText: 'Keterangan', counterText: ''),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Text('Kategori', style: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            KategoriGrid(daftar: widget.kategori, terpilih: _kat, onPilih: (k) => setState(() => _kat = k.nama)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, b.salin(kategori: _kat, keterangan: _ket.text.trim())),
              child: const Text('Selesai'),
            ),
          ]),
        ),
      ),
    );
  }
}

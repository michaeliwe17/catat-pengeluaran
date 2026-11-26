import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pembagian.dart';
import '../../core/rupiah.dart';
import '../../core/tanggal.dart';
import '../../core/tema.dart';
import '../../data/models.dart';
import '../../services/struk_ai.dart';
import '../../state.dart';
import '../../widgets/kategori.dart';
import '../../widgets/panduan.dart';

/// Tinjau hasil baca struk. Tidak ada yang tersimpan sebelum pengguna
/// menekan Simpan (aturan bisnis 6).
class TinjauStrukScreen extends ConsumerStatefulWidget {
  const TinjauStrukScreen({super.key, required this.hasil, this.fotoStruk});
  final HasilStruk hasil;
  final String? fotoStruk;

  @override
  ConsumerState<TinjauStrukScreen> createState() => _TinjauStrukScreenState();
}

class _TinjauStrukScreenState extends ConsumerState<TinjauStrukScreen> with PanduanState {
  @override
  String get namaPanduan => 'tinjau';

  late HasilStruk _h = widget.hasil;
  bool _perItem = false;

  /// Saat ada selisih tak terjelaskan: true = pakai TOTAL struk.
  bool _pakaiTotalStruk = true;
  late final _ket = TextEditingController(text: widget.hasil.toko);
  late String _katGabungan = _kategoriTerbesar(widget.hasil);
  late DateTime _tanggal = _tanggalAwal();

  static String _kategoriTerbesar(HasilStruk h) => h.item.reduce((a, b) => b.jumlah > a.jumlah ? b : a).kategori;

  DateTime _tanggalAwal() {
    final hariIni = ref.read(hariIniProvider);
    final t = widget.hasil.tanggal;
    return (t == null || t.isAfter(hariIni)) ? hariIni : t; // aturan bisnis 3
  }

  @override
  void dispose() {
    _ket.dispose();
    super.dispose();
  }

  int get _target => _h.selisih == 0 || _pakaiTotalStruk ? _h.total : _h.subtotal - _h.diskon + _h.pajak;

  List<int> get _bagian => bagiProporsional([for (final i in _h.item) i.jumlah], _target);

  Future<void> _simpan() async {
    final peta = ref.read(petaKategoriProvider);
    final repo = ref.read(repoProvider);
    if (_perItem) {
      final bagian = _bagian;
      await repo.tambahBanyak([
        for (var i = 0; i < _h.item.length; i++)
          if (bagian[i] > 0)
            Pengeluaran(
              tanggal: _tanggal,
              kategoriId: peta[_h.item[i].kategori]!.id,
              keterangan: _h.item[i].nama,
              jumlah: bagian[i],
              sumber: Sumber.struk,
              fotoStruk: widget.fotoStruk,
            ),
      ]);
    } else {
      final ket = _ket.text.trim().isEmpty ? _h.toko : _ket.text.trim();
      await repo.tambah(Pengeluaran(
        tanggal: _tanggal,
        kategoriId: peta[_katGabungan]!.id,
        keterangan: ket.length > 100 ? ket.substring(0, 100) : ket,
        jumlah: _target,
        sumber: Sumber.struk,
        fotoStruk: widget.fotoStruk,
      ));
    }
    ref.read(revisiProvider.notifier).naik();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(content: Text('Struk tersimpan · ${rupiah(_target)}')));
  }

  Future<void> _gantiKategori(int? i) async {
    final daftar = ref.read(kategoriProvider).value ?? const <Kategori>[];
    final k = await pilihKategori(
      context,
      daftar,
      i == null ? _katGabungan : _h.item[i].kategori,
      judul: i == null ? 'Kategori catatan' : _h.item[i].nama,
    );
    if (k == null) return;
    setState(() {
      if (i == null) {
        _katGabungan = k.nama;
      } else {
        _h = _h.denganItem([for (var j = 0; j < _h.item.length; j++) j == i ? _h.item[j].denganKategori(k.nama) : _h.item[j]]);
      }
    });
  }

  Future<void> _pilihTanggal() async {
    final t = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: ref.read(hariIniProvider),
    );
    if (t != null) setState(() => _tanggal = t);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final peta = ref.watch(petaKategoriProvider);
    final hariIni = ref.watch(hariIniProvider);
    final bagian = _bagian;
    panduan.atur([
      ('struk', 'Hasil baca AI. Cocokkan dengan struk aslinya.'),
      if (_h.selisih != 0) ('selisih', 'Jumlah item tidak cocok dengan TOTAL. Pilih nilai yang dipakai.'),
      ('kategori', 'Ketuk kategori untuk menggantinya.'),
      ('mode', 'Simpan sebagai satu catatan atau per item.'),
      ('simpan', 'Simpan setelah semuanya benar.'),
    ]);

    Widget pill(String kategori, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.fromLTRB(4, 3, 8, 3),
            decoration: BoxDecoration(
              color: w.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: w.line),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              KategoriIkon(kategori: peta[kategori], ukuran: 20),
              const SizedBox(width: 5),
              Flexible(
                child: Text(kategori,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: w.ink2)),
              ),
              Icon(Icons.expand_more, size: 14, color: w.ink2),
            ]),
          ),
        );

    Widget baris(String a, String b, {bool tebal = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(
                child: Text(a,
                    style: TextStyle(
                        color: tebal ? w.ink : w.ink2,
                        fontWeight: tebal ? FontWeight.w800 : FontWeight.w500,
                        fontSize: tebal ? 16 : 13.5))),
            Text(b,
                style: TextStyle(
                    color: tebal ? w.ink : w.ink2,
                    fontWeight: tebal ? FontWeight.w800 : FontWeight.w500,
                    fontSize: tebal ? 16 : 13.5,
                    fontFeatures: angkaTabular)),
          ]),
        );

    final garis = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: CustomPaint(size: const Size(double.infinity, 1.5), painter: _Putus(w.line)),
    );

    final kertas = Column(children: [
      Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
        decoration: BoxDecoration(color: w.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(6))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_h.toko.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .8, fontSize: 14)),
          Text(_h.tanggal == null ? 'Tanggal tidak terbaca' : namaTanggal(_h.tanggal!),
              textAlign: TextAlign.center, style: TextStyle(color: w.ink2, fontSize: 12)),
          garis,
          if (_perItem)
            for (var i = 0; i < _h.item.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_h.item[i].nama, style: const TextStyle(fontWeight: FontWeight.w600)),
                      i == 0
                          ? panduan.sorot(context, 'kategori', pill(_h.item[i].kategori, () => _gantiKategori(i)))
                          : pill(_h.item[i].kategori, () => _gantiKategori(i)),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(rupiah(bagian[i]), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: angkaTabular)),
                    if (bagian[i] != _h.item[i].jumlah)
                      Text(rupiah(_h.item[i].jumlah),
                          style: TextStyle(
                              fontSize: 11.5, color: w.ink3, decoration: TextDecoration.lineThrough, fontFeatures: angkaTabular)),
                  ]),
                ]),
              )
          else ...[
            for (final it in _h.item) baris(it.nama, rupiah(it.jumlah)),
            const SizedBox(height: 10),
            TextField(
              controller: _ket,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Dicatat sebagai', counterText: '', isDense: true),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: panduan.sorot(context, 'kategori', pill(_katGabungan, () => _gantiKategori(null))),
            ),
          ],
          garis,
          baris('Subtotal', rupiah(_h.subtotal)),
          if (_h.diskon > 0) baris('Diskon', rupiah(-_h.diskon)),
          if (_h.pajak > 0) baris('Pajak', rupiah(_h.pajak)),
          baris('TOTAL', rupiah(_h.total), tebal: true),
        ]),
      ),
      CustomPaint(size: const Size(double.infinity, 12), painter: _Gerigi(w.surface)),
    ]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tinjau struk'),
        actions: [TombolBantuan(onTekan: panduan.mulai), const SizedBox(width: 8)],
      ),
      body: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        panduan.sorot(context, 'struk', kertas, radius: 6),
        if (_perItem && (_h.diskon > 0 || _h.pajak > 0 || _h.selisih != 0))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('Diskon/pajak dibagi proporsional ke tiap item supaya totalnya sama dengan ${rupiah(_target)}.',
                style: TextStyle(fontSize: 12.5, color: w.ink2, height: 1.5)),
          ),
        if (_h.selisih != 0)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: panduan.sorot(
              context,
              'selisih',
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: w.warnSoft, borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(
                    'Selisih ${rupiah(_h.selisih.abs())}: jumlah item ${rupiah(_h.subtotal)} tidak cocok dengan TOTAL ${rupiah(_h.total)}.',
                    style: TextStyle(color: w.warn, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(width: double.infinity, child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: true, label: Text('Total ${rupiah(_h.total)}')),
                      ButtonSegment(value: false, label: Text('Item ${rupiah(_h.subtotal - _h.diskon + _h.pajak)}')),
                    ],
                    selected: {_pakaiTotalStruk},
                    onSelectionChanged: (s) => setState(() => _pakaiTotalStruk = s.first),
                  )),
                ]),
              ),
            ),
          ),
        const SizedBox(height: 18),
        panduan.sorot(
          context,
          'mode',
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Simpan sebagai', style: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: false, label: Text('1 catatan')),
                ButtonSegment(value: true, label: Text('${_h.item.length} catatan per item')),
              ],
              selected: {_perItem},
              onSelectionChanged: (s) => setState(() => _perItem = s.first),
            )),
          ]),
        ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_outlined),
          title: Text('Tanggal: ${labelRelatif(_tanggal, hariIni)}'),
          subtitle: Text(namaTanggal(_tanggal)),
          trailing: TextButton(onPressed: _pilihTanggal, child: const Text('Ubah')),
        ),
      ])),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: w.line))),
          child: Row(children: [
            OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            const SizedBox(width: 8),
            Expanded(
              child: panduan.sorot(
                context,
                'simpan',
                FilledButton(
                  key: const Key('simpan-struk'),
                  onPressed: _simpan,
                  child: Text('Simpan · ${rupiah(_target)}'),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Putus extends CustomPainter {
  _Putus(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = c
      ..strokeWidth = s.height;
    for (double x = 0; x < s.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), p);
    }
  }

  @override
  bool shouldRepaint(_Putus o) => o.c != c;
}

/// Tepi bawah kertas struk bergerigi.
class _Gerigi extends CustomPainter {
  _Gerigi(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size s) {
    const step = 12.0;
    final path = Path()..moveTo(0, 0);
    for (double x = 0; x < s.width; x += step) {
      path
        ..lineTo(x + step / 2, s.height)
        ..lineTo(x + step, 0);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = c);
  }

  @override
  bool shouldRepaint(_Gerigi o) => o.c != c;
}

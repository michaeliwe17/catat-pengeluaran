import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pecahan.dart';
import '../../core/rupiah.dart';
import '../../core/tanggal.dart';
import '../../core/tema.dart';
import '../../data/models.dart';
import '../../state.dart';
import '../../widgets/kategori.dart';
import '../../widgets/panduan.dart';
import '../../widgets/uang.dart';

/// Catat lengkap / ubah catatan. [isian] dengan `id` = mode ubah; tanpa `id`
/// = catatan baru yang sudah diisi sebagian (mis. dari input cepat).
class FormScreen extends ConsumerStatefulWidget {
  const FormScreen({super.key, this.isian});
  final Pengeluaran? isian;

  @override
  ConsumerState<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends ConsumerState<FormScreen> with PanduanState {
  @override
  String get namaPanduan => 'form';

  late PecahanState _jumlah = widget.isian == null ? const PecahanState() : PecahanState.ketik(widget.isian!.jumlah);
  late final _ket = TextEditingController(text: widget.isian?.keterangan ?? '');
  late String? _kategori = widget.isian?.kategoriNama;
  late DateTime _tanggal = widget.isian?.tanggal ?? ref.read(hariIniProvider);
  bool _menyimpan = false;

  bool get _ubah => widget.isian?.id != null;

  @override
  void dispose() {
    _ket.dispose();
    super.dispose();
  }

  String? get _kurang {
    if (_jumlah.total <= 0) return 'Isi jumlah';
    if (_kategori == null) return 'Pilih kategori';
    if (_ket.text.trim().isEmpty) return 'Isi keterangan';
    return null;
  }

  Future<void> _simpan() async {
    final hariIni = ref.read(hariIniProvider);
    final galat = validasiPengeluaran(
      jumlah: _jumlah.total,
      keterangan: _ket.text,
      tanggal: _tanggal,
      hariIni: hariIni,
    );
    if (galat != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(galat)));
      return;
    }
    setState(() => _menyimpan = true);
    final repo = ref.read(repoProvider);
    final p = Pengeluaran(
      id: widget.isian?.id,
      tanggal: _tanggal,
      kategoriId: ref.read(petaKategoriProvider)[_kategori]!.id,
      keterangan: _ket.text.trim(),
      jumlah: _jumlah.total,
      sumber: widget.isian?.sumber ?? Sumber.manual,
      fotoStruk: widget.isian?.fotoStruk,
    );
    if (_ubah) {
      await repo.ubah(p);
    } else {
      await repo.tambah(p);
    }
    ref.read(revisiProvider.notifier).naik();
    if (!mounted) return;
    final pesan = '${_ubah ? 'Diperbarui' : 'Tersimpan'}: ${p.keterangan} ${rupiah(p.jumlah)}';
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context, true);
    messenger.showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _hapus() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('${widget.isian!.keterangan} · ${rupiah(widget.isian!.jumlah)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(repoProvider).hapus(widget.isian!.id!);
    ref.read(revisiProvider.notifier).naik();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context, true);
    messenger.showSnackBar(const SnackBar(content: Text('Catatan dihapus')));
  }

  Future<void> _pilihTanggal() async {
    final hariIni = ref.read(hariIniProvider);
    final t = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: hariIni, // aturan bisnis 3
      helpText: 'Pilih tanggal',
    );
    if (t != null) setState(() => _tanggal = t);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final hariIni = ref.watch(hariIniProvider);
    final kemarin = hariIni.subtract(const Duration(days: 1));
    final daftar = ref.watch(kategoriProvider).value ?? const <Kategori>[];
    final semua = ref.watch(pengeluaranProvider).value ?? const <Pengeluaran>[];
    final ketik = _ket.text.trim().toLowerCase();
    final saran = <String>{
      for (final p in semua)
        if ((_kategori == null || p.kategoriNama == _kategori) &&
            p.keterangan.toLowerCase().contains(ketik) &&
            p.keterangan.toLowerCase() != ketik)
          p.keterangan,
    }.take(6).toList();
    final lain = !samaHari(_tanggal, hariIni) && !samaHari(_tanggal, kemarin);

    panduan.atur([
      ('jumlah', 'Ketik nominal langsung, misalnya 77.377.'),
      ('uang', 'Atau ketuk uang: 50 + 20 + 5 = Rp75.000. Nilainya bisa ditambah ke nominal yang sudah diketik.'),
      ('kategori', 'Pilih satu dari sepuluh kategori.'),
      ('keterangan', 'Keterangan singkat, dengan saran dari riwayatmu.'),
      ('tanggal', 'Tanggal paling lambat hari ini.'),
      ('simpan', 'Simpan catatan.'),
    ]);

    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(t, style: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600)),
        );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Tutup', onPressed: () => Navigator.pop(context)),
        title: Text(_ubah ? 'Ubah catatan' : 'Catat pengeluaran'),
        actions: [TombolBantuan(onTekan: panduan.mulai), const SizedBox(width: 8)],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InputNominalPecahan(
            nilai: _jumlah,
            onBerubah: (s) => setState(() => _jumlah = s),
            kunciJumlah: (c) => panduan.sorot(context, 'jumlah', c),
            kunciUang: (c) => panduan.sorot(context, 'uang', c),
          ),
          const SizedBox(height: 22),
          panduan.sorot(
            context,
            'kategori',
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              label('Kategori'),
              KategoriGrid(daftar: daftar, terpilih: _kategori, onPilih: (k) => setState(() => _kategori = k.nama)),
            ]),
          ),
          const SizedBox(height: 18),
          panduan.sorot(
            context,
            'keterangan',
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              label('Keterangan'),
              TextField(
                key: const Key('isian-keterangan'),
                controller: _ket,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'mis. Makan siang ikan pecak', counterText: ''),
                onChanged: (_) => setState(() {}),
              ),
              if (saran.isNotEmpty)
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(top: 8),
                    children: [
                      for (final s in saran)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text(s),
                            labelStyle: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600),
                            backgroundColor: Colors.transparent,
                            side: BorderSide(color: w.line),
                            shape: const StadiumBorder(),
                            onPressed: () => setState(() => _ket.text = s),
                          ),
                        ),
                    ],
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 18),
          panduan.sorot(
            context,
            'tanggal',
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              label('Tanggal'),
              SizedBox(width: double.infinity, child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(value: 0, label: Text('Hari ini')),
                  const ButtonSegment(value: 1, label: Text('Kemarin')),
                  ButtonSegment(value: 2, label: Text(lain ? namaTanggal(_tanggal) : 'Pilih…')),
                ],
                selected: {samaHari(_tanggal, hariIni) ? 0 : samaHari(_tanggal, kemarin) ? 1 : 2},
                onSelectionChanged: (s) {
                  switch (s.first) {
                    case 0:
                      setState(() => _tanggal = hariIni);
                    case 1:
                      setState(() => _tanggal = kemarin);
                    default:
                      _pilihTanggal();
                  }
                },
              )),
            ]),
          ),
          if (widget.isian?.fotoStruk != null && File(widget.isian!.fotoStruk!).existsSync()) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Lihat foto struk'),
              onPressed: () => showDialog(
                context: context,
                builder: (c) => Dialog(child: InteractiveViewer(child: Image.file(File(widget.isian!.fotoStruk!)))),
              ),
            ),
          ],
          if (_ubah) ...[
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: _hapus,
              style: OutlinedButton.styleFrom(
                foregroundColor: w.danger,
                side: BorderSide(color: w.danger.withValues(alpha: .3), width: 1.5),
              ),
              child: const Text('Hapus catatan ini'),
            ),
          ],
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: w.line))),
          child: panduan.sorot(
            context,
            'simpan',
            FilledButton(
              key: const Key('tombol-simpan'),
              onPressed: _kurang == null && !_menyimpan ? _simpan : null,
              child: Text(_kurang ?? 'Simpan · ${rupiah(_jumlah.total)}'),
            ),
          ),
        ),
      ),
    );
  }
}

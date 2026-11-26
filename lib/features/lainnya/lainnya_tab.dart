import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/tema.dart';
import '../../data/csv_excel.dart';
import '../../data/impor.dart';
import '../../data/models.dart';
import '../../services/struk_ai.dart';
import '../../state.dart';
import '../../widgets/kategori.dart';
import '../../widgets/panduan.dart';

const paletKategori = [
  0xFFC8692B, 0xFFB98A10, 0xFF4D78A6, 0xFF55606F, 0xFF7A7F87, 0xFF1F8A8A,
  0xFFB5577F, 0xFF5E8A3A, 0xFFA8453A, 0xFF8F8A80, 0xFF6E4496, 0xFF2C60A6,
];

class LainnyaTab extends ConsumerStatefulWidget {
  const LainnyaTab({super.key, this.pilihFile});

  /// Dapat diganti pada test: mengembalikan isi file CSV.
  final Future<String?> Function()? pilihFile;

  @override
  ConsumerState<LainnyaTab> createState() => _LainnyaTabState();
}

class _LainnyaTabState extends ConsumerState<LainnyaTab> with PanduanState {
  @override
  String get namaPanduan => 'lainnya';

  final _kunci = TextEditingController();
  bool _lihatKunci = false;
  bool _sibuk = false;
  JalurAi? _jalurTerbaca;

  @override
  void dispose() {
    _kunci.dispose();
    super.dispose();
  }

  Future<void> _muatKunci(JalurAi j) async {
    _jalurTerbaca = j;
    final k = await ref.read(penyimpanKunciProvider).baca(j);
    if (mounted) setState(() => _kunci.text = k ?? '');
  }

  void _pesan(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _simpanKunci(JalurAi j) async {
    await ref.read(penyimpanKunciProvider).simpan(j, _kunci.text.trim());
    _pesan(_kunci.text.trim().isEmpty ? 'API key dihapus' : 'API key disimpan');
  }

  Future<void> _uji(JalurAi j) async {
    setState(() => _sibuk = true);
    try {
      await ref.read(strukAiProvider).uji(jalur: j, apiKey: _kunci.text.trim());
      _pesan('Koneksi berhasil');
    } on GalatStruk catch (e) {
      _pesan('Gagal: ${e.pesan}');
    } catch (_) {
      _pesan('Gagal terhubung. Periksa internet.');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _impor() async {
    String? teks;
    if (widget.pilihFile != null) {
      teks = await widget.pilihFile!();
    } else {
      final f = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['csv']);
      if (f.isEmpty) return;
      teks = utf8.decode(await f.first.readAsBytes(), allowMalformed: true);
    }
    if (teks == null) return;
    final hasil = await imporCsv(ref.read(repoProvider), teks, ref.read(hariIniProvider));
    ref.read(revisiProvider.notifier).naik();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Impor selesai'),
        content: SingleChildScrollView(
          child: Text([hasil.pesan, ...hasil.galat.take(20)].join('\n')),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _eksporSemua() async {
    final semua = ref.read(pengeluaranProvider).value ?? const <Pengeluaran>[];
    if (semua.isEmpty) return _pesan('Belum ada catatan');
    final file = File(p.join((await getTemporaryDirectory()).path, 'semua-pengeluaran.csv'));
    await file.writeAsString(tulisCsv(semua), flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Semua pengeluaran'));
  }

  Future<void> _ubahKategori(Kategori k, int jumlahCatatan) async {
    final berubah = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => _LembarKategori(kategori: k, jumlahCatatan: jumlahCatatan),
    );
    if (berubah == true) ref.read(revisiProvider.notifier).naik();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final kategori = ref.watch(kategoriProvider).value ?? const <Kategori>[];
    final semua = ref.watch(pengeluaranProvider).value ?? const <Pengeluaran>[];
    final atur = ref.watch(pengaturanProvider).value ?? const Pengaturan();
    if (_jalurTerbaca != atur.jalur) _muatKunci(atur.jalur);

    panduan.atur([
      ('kategori', 'Ubah nama atau warna kategori, atau arsipkan yang tidak dipakai.'),
      ('ai', 'Jalur DeepSeek dan API key untuk fitur baca struk.'),
      ('data', 'Impor CSV lama, ekspor semua data, dan pilih tema.'),
    ]);

    Widget judul(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 8),
          child: Text(t.toUpperCase(),
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: .9, color: w.ink3)),
        );
    BoxDecoration kartu() => BoxDecoration(color: w.surface, borderRadius: BorderRadius.circular(18));

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 12, 0),
        child: Row(children: [
          const Expanded(child: Text('Lainnya', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
          TombolBantuan(onTekan: panduan.mulai),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          judul('Kategori'),
          panduan.sorot(
            context,
            'kategori',
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: kartu(),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (var i = 0; i < kategori.length; i++) ...[
                  if (i > 0) const Divider(indent: 64),
                  Builder(builder: (_) {
                    final k = kategori[i];
                    final n = semua.where((x) => x.kategoriId == k.id).length;
                    return ListTile(
                      leading: Opacity(opacity: k.diarsipkan ? .4 : 1, child: KategoriIkon(kategori: k)),
                      title: Row(children: [
                        Flexible(child: Text(k.nama, style: const TextStyle(fontWeight: FontWeight.w600))),
                        if (k.bawaan) const _Label('bawaan'),
                        if (k.diarsipkan) const _Label('diarsipkan'),
                      ]),
                      subtitle: Text('$n catatan'),
                      trailing: Icon(Icons.chevron_right, color: w.ink3),
                      onTap: () => _ubahKategori(k, n),
                    );
                  }),
                ],
              ]),
            ),
          ),
          judul('Baca struk'),
          panduan.sorot(
            context,
            'ai',
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.all(14),
              decoration: kartu(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(width: double.infinity, child: SegmentedButton<JalurAi>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: JalurAi.openrouter, label: Text('OpenRouter · ZDR')),
                    ButtonSegment(value: JalurAi.deepseek, label: Text('DeepSeek langsung')),
                  ],
                  selected: {atur.jalur},
                  onSelectionChanged: (s) => ref.read(pengaturanProvider.notifier).setJalur(s.first),
                )),
                const SizedBox(height: 8),
                Text(
                  atur.jalur == JalurAi.openrouter
                      ? 'Disarankan. Hanya diproses host dengan zero data retention (Fireworks, Together, DeepInfra) dan tanpa pengumpulan data untuk training.'
                      : 'Lebih sederhana, tetapi foto diproses dengan kebijakan data DeepSeek, bukan ZDR.',
                  style: TextStyle(fontSize: 12.5, color: w.ink2, height: 1.5),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('isian-api-key'),
                  controller: _kunci,
                  obscureText: !_lihatKunci,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: atur.jalur == JalurAi.openrouter ? 'API key OpenRouter (sk-or-…)' : 'API key DeepSeek (sk-…)',
                    suffixIcon: IconButton(
                      tooltip: _lihatKunci ? 'Sembunyikan' : 'Tampilkan',
                      icon: Icon(_lihatKunci ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => _lihatKunci = !_lihatKunci),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: _sibuk || _kunci.text.trim().isEmpty ? null : () => _uji(atur.jalur),
                      child: Text(_sibuk ? 'Menguji…' : 'Uji koneksi'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                      onPressed: () => _simpanKunci(atur.jalur),
                      child: const Text('Simpan key'),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Text('Disimpan terenkripsi di Android Keystore.', style: TextStyle(fontSize: 12, color: w.ink3)),
              ]),
            ),
          ),
          judul('Data & tampilan'),
          panduan.sorot(
            context,
            'data',
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: kartu(),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: const Text('Impor CSV'),
                  subtitle: const Text('tanggal, kategori, keterangan, jumlah'),
                  onTap: _impor,
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.ios_share_outlined),
                  title: const Text('Ekspor semua data'),
                  subtitle: const Text('Cadangan lengkap dalam CSV'),
                  onTap: _eksporSemua,
                ),
                const Divider(indent: 56),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Text('Tema', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    SizedBox(width: double.infinity, child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                        ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                      ],
                      selected: {atur.tema},
                      onSelectionChanged: (s) => ref.read(pengaturanProvider.notifier).setTema(s.first),
                    )),
                  ]),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Catatan Pengeluaran 1.0.0 · data tersimpan hanya di HP ini',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: w.ink3)),
          ),
        ]),
        ),
      ),
    ]);
  }
}

class _Label extends StatelessWidget {
  const _Label(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(border: Border.all(color: context.w.line), borderRadius: BorderRadius.circular(5)),
        child: Text(t.toUpperCase(),
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: .5, color: context.w.ink3)),
      );
}

class _LembarKategori extends ConsumerStatefulWidget {
  const _LembarKategori({required this.kategori, required this.jumlahCatatan});
  final Kategori kategori;
  final int jumlahCatatan;

  @override
  ConsumerState<_LembarKategori> createState() => _LembarKategoriState();
}

class _LembarKategoriState extends ConsumerState<_LembarKategori> {
  late final _nama = TextEditingController(text: widget.kategori.nama);
  late int _warna = widget.kategori.warna;
  late bool _arsip = widget.kategori.diarsipkan;
  String? _galat;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final repo = ref.read(repoProvider);
    final k = widget.kategori;
    final nama = _nama.text.trim();
    if (nama.isEmpty) return setState(() => _galat = 'Nama wajib diisi');
    try {
      await repo.ubahKategori(k.id, nama: k.bawaan ? null : nama, warna: _warna);
      if (_arsip != k.diarsipkan) await repo.setArsip(k.id, _arsip);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      setState(() => _galat = 'Nama sudah dipakai kategori lain');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final k = widget.kategori;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            KategoriIkon(
              kategori: Kategori(id: k.id, nama: k.nama, ikon: k.ikon, warna: _warna, urutan: k.urutan),
              ukuran: 44,
            ),
            const SizedBox(width: 12),
            Text('Ubah kategori', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: _nama,
            enabled: !k.bawaan,
            maxLength: 30,
            decoration: InputDecoration(
              labelText: 'Nama',
              counterText: '',
              errorText: _galat,
              helperText: k.bawaan ? 'Lainnya adalah kategori bawaan dan tidak bisa diubah namanya.' : null,
            ),
          ),
          const SizedBox(height: 14),
          Text('Warna', style: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final c in paletKategori)
              Semantics(
                button: true,
                selected: c == _warna,
                label: 'Warna',
                child: GestureDetector(
                  onTap: () => setState(() => _warna = c),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(color: c == _warna ? w.ink : Colors.transparent, width: 3),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Arsipkan'),
            subtitle: Text(k.bawaan
                ? 'Kategori bawaan tidak bisa diarsipkan.'
                : 'Tidak muncul di pilihan kategori. ${widget.jumlahCatatan} catatan lama tetap ada.'),
            value: _arsip,
            onChanged: k.bawaan ? null : (v) => setState(() => _arsip = v),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _simpan, child: const Text('Simpan')),
        ]),
      ),
    );
  }
}

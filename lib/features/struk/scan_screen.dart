import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/models.dart';
import '../../services/struk_ai.dart';
import '../../state.dart';
import '../../widgets/panduan.dart';
import '../form/form_screen.dart';
import 'tinjau_screen.dart';

const _hitam = Color(0xFF0B0B0A);

class ScanStrukScreen extends ConsumerStatefulWidget {
  const ScanStrukScreen({super.key, this.pemilih});

  /// Dapat diganti pada test.
  final Future<Uint8List?> Function(ImageSource sumber)? pemilih;

  @override
  ConsumerState<ScanStrukScreen> createState() => _ScanStrukScreenState();
}

class _ScanStrukScreenState extends ConsumerState<ScanStrukScreen>
    with PanduanState, SingleTickerProviderStateMixin {
  @override
  String get namaPanduan => 'scan';

  late final AnimationController _pindai;
  Uint8List? _foto;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _pindai = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  }

  @override
  void dispose() {
    _pindai.dispose();
    super.dispose();
  }

  Future<Uint8List?> _ambil(ImageSource s) async {
    if (widget.pemilih != null) return widget.pemilih!(s);
    final f = await ImagePicker().pickImage(source: s, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
    return f?.readAsBytes();
  }

  Future<void> _mulai(ImageSource sumber) async {
    final pengaturan = await ref.read(pengaturanProvider.future);
    final kunci = await ref.read(penyimpanKunciProvider).baca(pengaturan.jalur);
    if (kunci == null || kunci.isEmpty) {
      setState(() => _galat = 'API key belum diisi. Buka Lainnya → Baca struk, lalu isi API key.');
      return;
    }
    final foto = await _ambil(sumber);
    if (foto == null || !mounted) return;
    setState(() {
      _foto = foto;
      _galat = null;
    });
    if (!MediaQuery.of(context).disableAnimations) _pindai.repeat(reverse: true);
    try {
      final kategori = <String>[
        for (final k in ref.read(kategoriProvider).value ?? const <Kategori>[]) if (!k.diarsipkan) k.nama,
      ];
      final hasil = await ref.read(strukAiProvider).baca(
            jalur: pengaturan.jalur,
            apiKey: kunci,
            jpeg: foto,
            kategori: kategori,
          );
      final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'struk'));
      await dir.create(recursive: true);
      final file = File(p.join(dir.path, 'struk_${DateTime.now().millisecondsSinceEpoch}.jpg'));
      await file.writeAsBytes(foto);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => TinjauStrukScreen(hasil: hasil, fotoStruk: file.path)),
      );
    } on GalatStruk catch (e) {
      if (!mounted) return;
      _pindai.stop();
      setState(() => _galat = e.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jalur = ref.watch(pengaturanProvider).value?.jalur ?? JalurAi.openrouter;
    final proses = _foto != null && _galat == null;
    panduan.atur([
      ('bingkai', 'Posisikan struk sampai baris TOTAL terlihat jelas.'),
      ('jepret', 'Ambil foto dengan kamera, atau pilih dari galeri di sebelah kiri.'),
      ('privasi', 'Foto hanya dikirim saat diproses, lewat jalur yang dipilih di Lainnya → Baca struk.'),
    ]);

    return Theme(
      data: Theme.of(context).copyWith(
        appBarTheme: Theme.of(context).appBarTheme.copyWith(backgroundColor: _hitam, foregroundColor: Colors.white),
      ),
      child: Scaffold(
        backgroundColor: _hitam,
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Tutup', onPressed: () => Navigator.pop(context)),
          title: const Text('Scan struk', style: TextStyle(color: Colors.white)),
          actions: [TombolBantuan(onTekan: panduan.mulai, gelap: true), const SizedBox(width: 8)],
        ),
        body: Column(children: [
          Expanded(
            child: panduan.sorot(
              context,
              'bingkai',
              Container(
                margin: const EdgeInsets.fromLTRB(22, 4, 22, 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const RadialGradient(colors: [Color(0xFF3A3833), Color(0xFF1A1916)], radius: .9),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(fit: StackFit.expand, children: [
                  if (_foto != null)
                    Padding(padding: const EdgeInsets.all(18), child: Image.memory(_foto!, fit: BoxFit.contain))
                  else
                    const _KertasContoh(),
                  const _Sudut(),
                  if (proses)
                    AnimatedBuilder(
                      animation: _pindai,
                      builder: (_, _) => Align(
                        alignment: Alignment(0, -.8 + 1.6 * _pindai.value),
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 26),
                          decoration: const BoxDecoration(
                            color: Color(0xFF4CC497),
                            boxShadow: [BoxShadow(color: Color(0x994CC497), blurRadius: 18, spreadRadius: 4)],
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 18,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(99)),
                        child: Text(
                          _galat ?? (proses ? 'Membaca struk…' : 'Foto struk dengan kamera atau galeri'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _galat != null ? const Color(0xFFFFB4A9) : Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              radius: 18,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(30, 20, 30, 10),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _Samping(
                ikon: Icons.photo_library_outlined,
                label: 'Galeri',
                onTap: proses ? null : () => _mulai(ImageSource.gallery),
              ),
              panduan.sorot(
                context,
                'jepret',
                Semantics(
                  button: true,
                  label: 'Ambil foto',
                  child: GestureDetector(
                    onTap: proses ? null : () => _mulai(ImageSource.camera),
                    child: Opacity(
                      opacity: proses ? .35 : 1,
                      child: Container(
                        width: 76,
                        height: 76,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
                        child: const DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white)),
                      ),
                    ),
                  ),
                ),
                radius: 40,
              ),
              _Samping(
                ikon: Icons.edit_note_rounded,
                label: 'Manual',
                onTap: proses
                    ? null
                    : () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const FormScreen())),
              ),
            ]),
          ),
          panduan.sorot(
            context,
            'privasi',
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 4, 26, 18),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(color: Colors.white60, fontSize: 11.5, height: 1.45),
                  children: jalur == JalurAi.openrouter
                      ? const [
                          TextSpan(text: 'Dikirim ke '),
                          TextSpan(text: 'DeepSeek Flash', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          TextSpan(text: ' lewat OpenRouter dengan '),
                          TextSpan(
                              text: 'zero data retention',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          TextSpan(text: ': tidak disimpan dan tidak dipakai untuk melatih AI.'),
                        ]
                      : const [
                          TextSpan(text: 'Dikirim '),
                          TextSpan(text: 'langsung', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          TextSpan(text: ' ke API DeepSeek dan mengikuti kebijakan data DeepSeek.'),
                        ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            radius: 12,
          ),
        ]),
      ),
    );
  }
}

class _Samping extends StatelessWidget {
  const _Samping({required this.ikon, required this.label, this.onTap});
  final IconData ikon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .35 : 1,
        child: InkResponse(
          onTap: onTap,
          radius: 36,
          child: SizedBox(
            width: 64,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(ikon, color: Colors.white, size: 26),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
            ]),
          ),
        ),
      );
}

class _Sudut extends StatelessWidget {
  const _Sudut();

  @override
  Widget build(BuildContext context) {
    Widget s(Alignment a) {
      final kiri = a.x < 0, atas = a.y < 0;
      const side = BorderSide(color: Colors.white, width: 3);
      return Align(
        alignment: a,
        child: Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(
              top: atas ? side : BorderSide.none,
              bottom: atas ? BorderSide.none : side,
              left: kiri ? side : BorderSide.none,
              right: kiri ? BorderSide.none : side,
            ),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(atas && kiri ? 10 : 0),
              topRight: Radius.circular(atas && !kiri ? 10 : 0),
              bottomLeft: Radius.circular(!atas && kiri ? 10 : 0),
              bottomRight: Radius.circular(!atas && !kiri ? 10 : 0),
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      child: Stack(children: [
        s(Alignment.topLeft),
        s(Alignment.topRight),
        s(Alignment.bottomLeft),
        s(Alignment.bottomRight),
      ]),
    );
  }
}

/// Ilustrasi kertas struk sebagai pemandu (bukan pratinjau kamera langsung:
/// pemotretan memakai aplikasi kamera bawaan Android).
class _KertasContoh extends StatelessWidget {
  const _KertasContoh();

  @override
  Widget build(BuildContext context) {
    const abu = Color(0xFFCFCAC0);
    Widget garis(double f, {double h = 6, Color c = abu}) => FractionallySizedBox(
          widthFactor: f,
          alignment: Alignment.centerLeft,
          child: Container(
            height: h,
            margin: const EdgeInsets.only(bottom: 9),
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
          ),
        );
    return Center(
      child: Transform.rotate(
        angle: -.05,
        child: FractionallySizedBox(
          widthFactor: .58,
          heightFactor: .72,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F1E8),
              borderRadius: BorderRadius.circular(3),
              boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 40, offset: Offset(0, 18))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Center(child: SizedBox(width: 60, child: garis(1, h: 8, c: const Color(0xFFB5B0A5)))),
              const SizedBox(height: 6),
              for (final f in [.9, .7, .8, .6, .85, .5, .75]) garis(f),
              const Spacer(),
              garis(1, h: 8, c: const Color(0xFFB5B0A5)),
            ]),
          ),
        ),
      ),
    );
  }
}

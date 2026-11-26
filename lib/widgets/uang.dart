import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/pecahan.dart';
import '../core/rupiah.dart';
import '../core/tema.dart';

/// Warna uang kertas Tahun Emisi 2022 (500 = koin).
const Map<int, Color> warnaUang = {
  500: Color(0xFFA9ACB0),
  1000: Color(0xFF7E9433),
  2000: Color(0xFF6C727A),
  5000: Color(0xFF8A6431),
  10000: Color(0xFF6E4496),
  20000: Color(0xFF2E8754),
  50000: Color(0xFF2C60A6),
  100000: Color(0xFFC4353A),
};

/// Tombol berbentuk lembaran uang (atau koin untuk 500).
class TombolUang extends StatelessWidget {
  const TombolUang({super.key, required this.nilai, required this.onTap});
  final int nilai;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final koin = nilai < 1000;
    final c = warnaUang[nilai]!;
    return Semantics(
      button: true,
      label: 'Tambah ${rupiah(nilai)}',
      excludeSemantics: true,
      child: koin
          ? Center(
              child: Material(
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Ink(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: Alignment(-.3, -.4),
                        colors: [Color(0xFFF4F4F2), Color(0xFFB9BBBE), Color(0xFF94979B)],
                        stops: [0, .6, 1],
                      ),
                    ),
                    child: const Center(
                      child: Text('500',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF2F3133))),
                    ),
                  ),
                ),
              ),
            )
          : Material(
              color: c,
              borderRadius: BorderRadius.circular(7),
              clipBehavior: Clip.antiAlias,
              elevation: 1,
              child: InkWell(
                onTap: onTap,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: Colors.white.withValues(alpha: .28), width: 1.5),
                  ),
                  child: Stack(children: [
                    Positioned(
                      right: -10,
                      top: 6,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: .28), width: 1.5),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 5, 4, 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${nilai ~/ 1000}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1, letterSpacing: -.6)),
                        const SizedBox(height: 2),
                        Text('RIBU',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: .85),
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
    );
  }
}

/// Memformat ketikan menjadi `1.234.567` sambil mengetik.
class _FormatRibuan extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue lama, TextEditingValue baru) {
    final digit = baru.text.replaceAll(RegExp(r'\D'), '');
    if (digit.isEmpty) return const TextEditingValue();
    final n = int.parse(digit.length > 10 ? digit.substring(0, 10) : digit);
    final teks = ribuan(n);
    return TextEditingValue(text: teks, selection: TextSelection.collapsed(offset: teks.length));
  }
}

/// Isian jumlah + tombol pecahan rupiah (aturan bisnis 11).
class InputNominalPecahan extends StatefulWidget {
  const InputNominalPecahan({
    super.key,
    required this.nilai,
    required this.onBerubah,
    this.kunciJumlah,
    this.kunciUang,
  });

  final PecahanState nilai;
  final ValueChanged<PecahanState> onBerubah;

  /// Kunci untuk walkthrough.
  final Widget Function(Widget child)? kunciJumlah;
  final Widget Function(Widget child)? kunciUang;

  @override
  State<InputNominalPecahan> createState() => _InputNominalPecahanState();
}

class _InputNominalPecahanState extends State<InputNominalPecahan> with SingleTickerProviderStateMixin {
  late final _ctrl = TextEditingController(text: _teks(widget.nilai));
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
  String? _galat;

  String _teks(PecahanState s) => s.total == 0 ? '' : ribuan(s.total);

  @override
  void didUpdateWidget(covariant InputNominalPecahan old) {
    super.didUpdateWidget(old);
    final t = _teks(widget.nilai);
    if (_ctrl.text != t) _ctrl.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _anim.dispose();
    super.dispose();
  }

  void _tambah(int v) {
    final baru = widget.nilai.tambah(v);
    HapticFeedback.selectionClick();
    if (baru == null) {
      setState(() => _galat = 'Melebihi batas ${rupiah(maxJumlah)}');
      return;
    }
    setState(() => _galat = null);
    if (!MediaQuery.of(context).disableAnimations) _anim.forward(from: 0);
    widget.onBerubah(baru);
  }

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final s = widget.nilai;
    final skala = Tween(begin: 1.0, end: 1.035).chain(CurveTween(curve: Curves.easeOut));
    Widget jumlah = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Jumlah', style: TextStyle(fontSize: 12.5, color: w.ink2, fontWeight: FontWeight.w600)),
      AnimatedBuilder(
        animation: _anim,
        builder: (_, child) => Transform.scale(
          scale: _anim.value < .5 ? skala.transform(_anim.value * 2) : skala.transform((1 - _anim.value) * 2),
          alignment: Alignment.centerLeft,
          child: child,
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text('Rp', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: w.ink3)),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              key: const Key('isian-jumlah'),
              controller: _ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [_FormatRibuan()],
              style: gayaAngka(context, 40),
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: gayaAngka(context, 40).copyWith(color: w.ink3),
                filled: false,
                border: UnderlineInputBorder(borderSide: BorderSide(color: w.line, width: 2)),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: w.line, width: 2)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: w.accent, width: 2)),
                contentPadding: const EdgeInsets.only(bottom: 4),
                isDense: true,
              ),
              onChanged: (t) {
                final n = int.tryParse(t.replaceAll('.', '')) ?? 0;
                if (n > maxJumlah) {
                  setState(() => _galat = 'Melebihi batas ${rupiah(maxJumlah)}');
                  return;
                }
                setState(() => _galat = null);
                widget.onBerubah(PecahanState.ketik(n));
              },
            ),
          ),
        ]),
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: 40,
        child: Row(children: [
          Expanded(child: _Rincian(s)),
          TextButton.icon(
            onPressed: s.tumpukan.isEmpty ? null : () => widget.onBerubah(s.urungkan()),
            icon: const Icon(Icons.undo_rounded, size: 18),
            label: const Text('Urungkan'),
            style: TextButton.styleFrom(foregroundColor: w.ink2, padding: const EdgeInsets.symmetric(horizontal: 6)),
          ),
          TextButton(
            onPressed: s.kosong ? null : () => widget.onBerubah(s.hapus()),
            style: TextButton.styleFrom(foregroundColor: w.ink2, padding: const EdgeInsets.symmetric(horizontal: 6)),
            child: const Text('Hapus'),
          ),
        ]),
      ),
      if (_galat != null)
        Text(_galat!, style: TextStyle(color: w.danger, fontSize: 12, fontWeight: FontWeight.w700)),
    ]);
    Widget uang = GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.62,
      padding: EdgeInsets.zero,
      children: [for (final v in pecahanRupiah) TombolUang(key: Key('uang-$v'), nilai: v, onTap: () => _tambah(v))],
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      widget.kunciJumlah?.call(jumlah) ?? jumlah,
      const SizedBox(height: 6),
      widget.kunciUang?.call(uang) ?? uang,
    ]);
  }
}

class _Rincian extends StatelessWidget {
  const _Rincian(this.s);
  final PecahanState s;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    if (s.kosong) {
      return Text('Ketuk uang di bawah, atau ketik nominal.',
          style: TextStyle(fontSize: 12.5, color: w.ink3), overflow: TextOverflow.ellipsis);
    }
    final chip = <Widget>[];
    void plus() {
      if (chip.isNotEmpty) chip.add(Text(' + ', style: TextStyle(color: w.ink3, fontSize: 12)));
    }

    if (s.diketik > 0) {
      chip.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: w.surface2, borderRadius: BorderRadius.circular(5)),
        child: Text(rupiah(s.diketik), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: w.ink2)),
      ));
    }
    s.rincian.forEach((v, n) {
      plus();
      final koin = v < 1000;
      chip.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: warnaUang[v], borderRadius: BorderRadius.circular(koin ? 11 : 5)),
        child: Text('${labelPecahan(v)}${n > 1 ? ' ×$n' : ''}',
            style: TextStyle(
                fontSize: 11.5, fontWeight: FontWeight.w800, color: koin ? const Color(0xFF2B2B2B) : Colors.white)),
      ));
    });
    return SingleChildScrollView(
      key: const Key('rincian-pecahan'),
      scrollDirection: Axis.horizontal,
      child: Row(children: chip),
    );
  }
}

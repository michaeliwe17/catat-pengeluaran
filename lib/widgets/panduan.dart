import 'package:flutter/material.dart';
import 'package:showcaseview/showcaseview.dart';

import '../core/tema.dart';

/// Walkthrough per layar (standar proyek: tombol `?` + showcaseview).
///
/// Setiap layar memakai [scope] sendiri. Daftar langkah dibangun dinamis di
/// `build()` lewat [atur] sehingga langkah untuk elemen yang tidak tampil
/// (mis. daftar kosong) tidak ikut dihitung dalam "Langkah X dari N".
class Panduan {
  Panduan(this.scope);

  final String scope;
  final Map<String, GlobalKey> _kunci = {};
  final Map<String, String> _teks = {};
  List<String> _aktif = const [];

  void daftar() {
    ShowcaseView.register(
      scope: scope,
      skipIfTargetNotPresent: true,
      enableAutoScroll: true,
      disableMovingAnimation: true,
      globalTooltipActionConfig: const TooltipActionConfig(
        position: TooltipActionPosition.inside,
        alignment: MainAxisAlignment.spaceBetween,
        gapBetweenContentAndAction: 12,
      ),
      globalTooltipActions: const [
        TooltipActionButton(
          type: TooltipDefaultActionType.skip,
          name: 'Lewati',
          backgroundColor: Color(0x22808080),
          textStyle: TextStyle(fontFamily: fontApp, color: Color(0xFF7C776D), fontWeight: FontWeight.w700),
        ),
        TooltipActionButton(
          type: TooltipDefaultActionType.next,
          name: 'Lanjut',
          backgroundColor: Color(0xFF0B6B4F),
          textStyle: TextStyle(fontFamily: fontApp, color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  void lepas() => ShowcaseView.getNamed(scope).unregister();

  /// Menetapkan langkah aktif (urut) beserta teksnya untuk build saat ini.
  void atur(List<(String, String)> langkah) {
    _aktif = [for (final (id, _) in langkah) id];
    for (final (id, teks) in langkah) {
      _teks[id] = teks;
      _kunci.putIfAbsent(id, () => GlobalKey(debugLabel: '$scope/$id'));
    }
  }

  int get jumlahLangkah => _aktif.length;

  void mulai() {
    // Catatan: GlobalKey milik Showcase tidak dipasang sebagai key elemen,
    // jadi currentContext selalu null. Target yang belum dirender dilewati
    // oleh `skipIfTargetNotPresent`; layar menjaga semua target tetap dibangun.
    final keys = [for (final id in _aktif) _kunci[id]!];
    if (keys.isNotEmpty) ShowcaseView.getNamed(scope).startShowCase(keys);
  }

  /// Membungkus [child] sebagai target langkah [id] (bila aktif).
  Widget sorot(BuildContext context, String id, Widget child, {double radius = 16}) {
    final i = _aktif.indexOf(id);
    if (i < 0) return child;
    final w = context.w;
    return Showcase(
      key: _kunci[id]!,
      scope: scope,
      title: 'Langkah ${i + 1} dari ${_aktif.length}',
      description: _teks[id],
      titleTextStyle: TextStyle(fontFamily: fontApp, color: w.accent, fontWeight: FontWeight.w800, fontSize: 12.5),
      descTextStyle: TextStyle(fontFamily: fontApp, color: w.ink, fontSize: 14.5, height: 1.45),
      titleAlignment: Alignment.centerLeft,
      descriptionAlignment: Alignment.centerLeft,
      tooltipBackgroundColor: w.surface,
      textColor: w.ink,
      tooltipPadding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      tooltipBorderRadius: BorderRadius.circular(18),
      targetBorderRadius: BorderRadius.circular(radius),
      targetPadding: const EdgeInsets.all(4),
      overlayOpacity: .66,
      child: child,
    );
  }
}

/// Tombol `?` di kanan atas setiap layar.
class TombolBantuan extends StatelessWidget {
  const TombolBantuan({super.key, required this.onTekan, this.gelap = false});
  final VoidCallback onTekan;
  final bool gelap;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    return Tooltip(
      message: 'Panduan layar ini',
      child: InkResponse(
        onTap: onTekan,
        radius: 24,
        child: Container(
          width: 34,
          height: 34,
          margin: const EdgeInsets.all(5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: gelap ? Colors.transparent : w.surface,
            border: Border.all(color: gelap ? Colors.white38 : w.line, width: 1.5),
          ),
          child: Text('?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: gelap ? Colors.white : w.ink2)),
        ),
      ),
    );
  }
}

/// Mixin State untuk mendaftarkan/melepas [Panduan] mengikuti siklus hidup layar.
mixin PanduanState<T extends StatefulWidget> on State<T> {
  late final Panduan panduan = Panduan(namaPanduan);
  String get namaPanduan;

  @override
  void initState() {
    super.initState();
    panduan.daftar();
  }

  @override
  void dispose() {
    panduan.lepas();
    super.dispose();
  }
}

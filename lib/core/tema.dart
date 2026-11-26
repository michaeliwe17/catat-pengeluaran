import 'package:flutter/material.dart';

/// Token warna sesuai `design/prototype-v2.html`.
@immutable
class Warna extends ThemeExtension<Warna> {
  const Warna({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.line,
    required this.accent,
    required this.accentInk,
    required this.accentSoft,
    required this.warn,
    required this.warnSoft,
    required this.danger,
  });

  final Color bg, surface, surface2, ink, ink2, ink3, line, accent, accentInk, accentSoft, warn, warnSoft, danger;

  static const terang = Warna(
    bg: Color(0xFFF3F0E8),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEAE6DC),
    ink: Color(0xFF191814),
    ink2: Color(0xFF5F5B52),
    ink3: Color(0xFF958F84),
    line: Color(0xFFE1DCD0),
    accent: Color(0xFF0B6B4F),
    accentInk: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFDCECE3),
    warn: Color(0xFF8A5300),
    warnSoft: Color(0xFFF7EAD0),
    danger: Color(0xFFB42318),
  );

  static const gelap = Warna(
    bg: Color(0xFF11110F),
    surface: Color(0xFF1B1A17),
    surface2: Color(0xFF26251F),
    ink: Color(0xFFF1EEE6),
    ink2: Color(0xFFB4AFA4),
    ink3: Color(0xFF7C776D),
    line: Color(0xFF2E2C27),
    accent: Color(0xFF4CC497),
    accentInk: Color(0xFF0A1E16),
    accentSoft: Color(0xFF18362A),
    warn: Color(0xFFF0B354),
    warnSoft: Color(0xFF3A2D14),
    danger: Color(0xFFFF8A80),
  );

  @override
  Warna copyWith() => this;

  @override
  Warna lerp(ThemeExtension<Warna>? other, double t) => (other is Warna && t > .5) ? other : this;
}

extension WarnaX on BuildContext {
  Warna get w => Theme.of(this).extension<Warna>()!;
}

const fontApp = 'PlusJakartaSans';

ThemeData buatTema(Brightness b) {
  final w = b == Brightness.dark ? Warna.gelap : Warna.terang;
  final base = ThemeData(
    brightness: b,
    useMaterial3: true,
    fontFamily: fontApp,
    colorScheme: ColorScheme.fromSeed(
      seedColor: w.accent,
      brightness: b,
      primary: w.accent,
      onPrimary: w.accentInk,
      surface: w.bg,
      onSurface: w.ink,
      error: w.danger,
    ),
  );
  OutlineInputBorder garis(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: 1.5),
      );
  return base.copyWith(
    scaffoldBackgroundColor: w.bg,
    extensions: [w],
    textTheme: base.textTheme.apply(bodyColor: w.ink, displayColor: w.ink, fontFamily: fontApp),
    appBarTheme: AppBarTheme(
      backgroundColor: w.bg,
      foregroundColor: w.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: fontApp, fontSize: 18, fontWeight: FontWeight.w700, color: w.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: w.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: garis(w.line),
      enabledBorder: garis(w.line),
      focusedBorder: garis(w.accent),
      hintStyle: TextStyle(color: w.ink3),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: w.accent,
        foregroundColor: w.accentInk,
        disabledBackgroundColor: w.surface2,
        disabledForegroundColor: w.ink3,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: fontApp, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: w.ink,
        backgroundColor: w.surface,
        side: BorderSide(color: w.line, width: 1.5),
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: fontApp, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: w.surface,
      indicatorColor: w.accentSoft,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? w.accent : w.ink3),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: fontApp,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: s.contains(WidgetState.selected) ? w.ink : w.ink3,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: w.bg,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: w.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: w.ink,
      contentTextStyle: TextStyle(fontFamily: fontApp, color: w.bg, fontWeight: FontWeight.w600),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(color: w.line, thickness: 1, space: 1),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
        side: WidgetStatePropertyAll(BorderSide(color: w.line, width: 1.5)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? w.accentSoft : w.surface),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? w.ink : w.ink2),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: fontApp, fontWeight: FontWeight.w700, fontSize: 13.5)),
      ),
    ),
  );
}

/// Gaya angka besar (jumlah, total).
TextStyle gayaAngka(BuildContext c, double size) => TextStyle(
      fontFamily: fontApp,
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: -size * .035,
      height: 1.05,
      color: c.w.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

const angkaTabular = [FontFeature.tabularFigures()];

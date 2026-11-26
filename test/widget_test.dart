import 'package:catatan_pengeluaran/app.dart';
import 'package:catatan_pengeluaran/features/catatan/catatan_tab.dart';
import 'package:catatan_pengeluaran/features/form/form_screen.dart';
import 'package:catatan_pengeluaran/features/lainnya/lainnya_tab.dart';
import 'package:catatan_pengeluaran/features/laporan/laporan_tab.dart';
import 'package:catatan_pengeluaran/features/struk/scan_screen.dart';
import 'package:catatan_pengeluaran/features/struk/tinjau_screen.dart';
import 'package:catatan_pengeluaran/services/struk_ai.dart';
import 'package:catatan_pengeluaran/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helper.dart';

const hasilContoh = HasilStruk(
  toko: 'Toko Sumber Rejeki',
  tanggal: null,
  item: [
    ItemStruk('Sabun cuci piring', 15900, 'Perawatan Rumah'),
    ItemStruk('Tisu gulung', 12500, 'Perawatan Rumah'),
    ItemStruk('Air mineral', 6000, 'Jajan'),
  ],
  diskon: 1000,
  pajak: 0,
  total: 33400,
);

void main() {
  setUp(() {
    final v = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first;
    v.physicalSize = const Size(1080, 2400);
    v.devicePixelRatio = 2.75;
  });

  Future<void> tunggu(WidgetTester t) async {
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 250));
    }
  }

  /// Tombol `?` → "Langkah 1 dari N" (standar proyek).
  Future<void> ujiPanduan(WidgetTester t, int n) async {
    await t.tap(find.byTooltip('Panduan layar ini').first);
    await tunggu(t);
    expect(find.text('Langkah 1 dari $n'), findsOneWidget);
    await t.tap(find.text('Lanjut'));
    await tunggu(t);
    expect(find.text('Langkah 2 dari $n'), findsOneWidget);
    await t.tap(find.text('Lewati'));
    await tunggu(t);
    expect(find.textContaining('Langkah'), findsNothing);
  }

  group('Walkthrough tombol ?', () {
    testWidgets('Catatan (6 langkah bila ada data, 5 bila kosong)', (t) async {
      await t.pumpWidget(bungkus(const CatatanTab(), repo: RepoPalsu(awal: dataAwal())));
      await tunggu(t);
      await ujiPanduan(t, 6);
    });
    testWidgets('Catatan kosong', (t) async {
      await t.pumpWidget(bungkus(const CatatanTab(), repo: RepoPalsu()));
      await tunggu(t);
      await ujiPanduan(t, 5);
    });
    testWidgets('Form', (t) async {
      await t.pumpWidget(bungkus(const FormScreen(), repo: RepoPalsu()));
      await tunggu(t);
      await ujiPanduan(t, 6);
    });
    testWidgets('Laporan', (t) async {
      await t.pumpWidget(bungkus(const LaporanTab(), repo: RepoPalsu(awal: dataAwal())));
      await tunggu(t);
      await ujiPanduan(t, 5);
    });
    testWidgets('Lainnya', (t) async {
      await t.pumpWidget(bungkus(const LainnyaTab(), repo: RepoPalsu()));
      await tunggu(t);
      await ujiPanduan(t, 3);
    });
    testWidgets('Scan struk', (t) async {
      await t.pumpWidget(bungkus(const ScanStrukScreen(), repo: RepoPalsu()));
      await tunggu(t);
      await ujiPanduan(t, 3);
    });
    testWidgets('Tinjau struk (langkah selisih hanya muncul bila ada selisih)', (t) async {
      await t.pumpWidget(bungkus(const TinjauStrukScreen(hasil: hasilContoh), repo: RepoPalsu()));
      await tunggu(t);
      await ujiPanduan(t, 4);
    });
  });

  testWidgets('Form: tombol pecahan menambah jumlah, urungkan, simpan', (t) async {
    final repo = RepoPalsu();
    await t.pumpWidget(bungkus(const FormScreen(), repo: repo));
    await tunggu(t);
    for (final v in [50000, 20000, 5000, 50000]) {
      await t.tap(find.byKey(Key('uang-$v')));
      await t.pump();
    }
    expect(find.widgetWithText(TextField, '125.000'), findsOneWidget);
    expect(find.text('50rb ×2'), findsOneWidget);
    await t.tap(find.text('Urungkan'));
    await t.pump();
    expect(find.widgetWithText(TextField, '75.000'), findsOneWidget);
    expect(find.text('Pilih kategori'), findsOneWidget, reason: 'tombol simpan menjelaskan isian yang kurang');

    await t.tap(find.text('Makan'));
    await t.enterText(find.byKey(const Key('isian-keterangan')), 'Makan siang');
    await t.pump();
    await t.tap(find.text('Simpan · Rp75.000'));
    await tunggu(t);
    expect(repo.data.single.jumlah, 75000);
    expect(repo.data.single.kategoriNama, 'Makan');
  });

  testWidgets('Form: ketik nominal lalu tambah pecahan', (t) async {
    await t.pumpWidget(bungkus(const FormScreen(), repo: RepoPalsu()));
    await tunggu(t);
    await t.enterText(find.byKey(const Key('isian-jumlah')), '77377');
    await t.pump();
    await t.tap(find.byKey(const Key('uang-2000')));
    await t.pump();
    expect(find.widgetWithText(TextField, '79.377'), findsOneWidget);
    expect(find.text('Rp77.377'), findsOneWidget);
  });

  testWidgets('Input cepat multi-baris: pratinjau, koreksi, simpan', (t) async {
    final repo = RepoPalsu();
    await t.pumpWidget(bungkus(const CatatanTab(), repo: repo));
    await tunggu(t);
    await t.enterText(find.byKey(const Key('isian-cepat')), 'kemarin\nmakan siang ikan pecak 25rb\ncare 77.377');
    await t.pump();
    expect(find.text('Terbaca 2 catatan'), findsOneWidget);
    expect(find.text('Keterangan kosong'), findsOneWidget);
    final simpan = find.byTooltip('Simpan');
    InkWell tombol() => t.widget<InkWell>(find.descendant(of: simpan, matching: find.byType(InkWell)));
    expect(tombol().onTap, isNull, reason: 'baris belum lengkap');

    await t.tap(find.byKey(const Key('pratinjau-1')));
    await tunggu(t);
    await t.enterText(find.byKey(const Key('koreksi-keterangan')), 'Sunscreen');
    await t.tap(find.text('Selesai'));
    await tunggu(t);
    expect(tombol().onTap, isNotNull);
    await t.tap(simpan);
    await tunggu(t);
    expect(repo.data.map((p) => (p.keterangan, p.kategoriNama, p.jumlah)), [
      ('Makan siang ikan pecak', 'Makan', 25000),
      ('Sunscreen', 'Perawatan Diri', 77377),
    ]);
    expect(repo.data.every((p) => p.tanggal == DateTime(2026, 11, 25)), isTrue);
    expect(find.text('Terbaca 2 catatan'), findsNothing);
  });

  testWidgets('Tinjau struk: per item, diskon dibagi proporsional', (t) async {
    final repo = RepoPalsu();
    await t.pumpWidget(bungkus(const TinjauStrukScreen(hasil: hasilContoh), repo: repo));
    await tunggu(t);
    await t.tap(find.text('3 catatan per item'));
    await tunggu(t);
    await t.tap(find.byKey(const Key('simpan-struk')));
    await tunggu(t);
    expect(repo.data.map((p) => p.jumlah), [15439, 12136, 5825]);
    expect(repo.data.fold<int>(0, (a, p) => a + p.jumlah), 33400);
    expect(repo.data.first.tanggal, hariIniUji, reason: 'tanggal struk tak terbaca → hari ini');
  });

  testWidgets('Tinjau struk: selisih tak terjelaskan memunculkan pilihan', (t) async {
    final repo = RepoPalsu();
    final h = HasilStruk(
      toko: 'Warung',
      tanggal: DateTime(2026, 12, 30), // masa depan → hari ini
      item: const [ItemStruk('Nasi', 10000, 'Makan')],
      diskon: 0,
      pajak: 0,
      total: 9000,
    );
    await t.pumpWidget(bungkus(TinjauStrukScreen(hasil: h), repo: repo));
    await tunggu(t);
    expect(find.textContaining('Selisih Rp1.000'), findsOneWidget);
    await t.tap(find.text('Item Rp10.000'));
    await tunggu(t);
    await t.tap(find.byKey(const Key('simpan-struk')));
    await tunggu(t);
    expect(repo.data.single.jumlah, 10000);
    expect(repo.data.single.tanggal, hariIniUji);
  });

  testWidgets('Scan struk tanpa API key menampilkan petunjuk', (t) async {
    await t.pumpWidget(bungkus(const ScanStrukScreen(), repo: RepoPalsu()));
    await tunggu(t);
    await t.tap(find.bySemanticsLabel('Ambil foto'));
    await tunggu(t);
    expect(find.textContaining('API key belum diisi'), findsOneWidget);
  });

  testWidgets('Aplikasi: 3 tab dan data tampil', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        repoProvider.overrideWithValue(RepoPalsu(awal: dataAwal())),
        hariIniProvider.overrideWithValue(hariIniUji),
        penyimpanKunciProvider.overrideWithValue(KunciPalsu()),
      ],
      child: const AplikasiCatatan(),
    ));
    await tunggu(t);
    expect(find.text('Service AC'), findsOneWidget);
    expect(find.text('Rp797.180'), findsWidgets);
    await t.tap(find.text('Laporan'));
    await tunggu(t);
    expect(find.text('November 2026'), findsOneWidget);
    await t.tap(find.text('Lainnya').last);
    await tunggu(t);
    expect(find.text('OpenRouter · ZDR'), findsOneWidget);
  });
}

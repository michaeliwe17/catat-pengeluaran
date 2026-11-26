// Uji nyata fitur baca struk terhadap API (bukan bagian dari aplikasi).
//
//   OPENROUTER_API_KEY=... dart run tool/uji_struk.dart openrouter [gambar.jpg]
//   DEEPSEEK_API_KEY=...   dart run tool/uji_struk.dart deepseek   [gambar.jpg]
import 'dart:io';

import 'package:catatan_pengeluaran/core/kategori_bawaan.dart';
import 'package:catatan_pengeluaran/core/rupiah.dart';
import 'package:catatan_pengeluaran/services/struk_ai.dart';

Future<void> main(List<String> args) async {
  final jalur = JalurAi.values.byName(args.isEmpty ? 'openrouter' : args[0]);
  final file = args.length > 1 ? args[1] : 'test/fixtures/struk_contoh.jpg';
  final key = Platform.environment[jalur == JalurAi.openrouter ? 'OPENROUTER_API_KEY' : 'DEEPSEEK_API_KEY'];
  if (key == null || key.isEmpty) {
    stderr.writeln('API key tidak ada di environment');
    exit(2);
  }
  final sw = Stopwatch()..start();
  final h = await StrukAiService().baca(
    jalur: jalur,
    apiKey: key,
    jpeg: await File(file).readAsBytes(),
    kategori: [for (final k in kategoriBawaan) k.nama],
  );
  stdout.writeln('jalur=${jalur.name} waktu=${sw.elapsed.inMilliseconds}ms');
  stdout.writeln('toko=${h.toko} tanggal=${h.tanggal}');
  for (final i in h.item) {
    stdout.writeln('  ${i.nama} | ${rupiah(i.jumlah)} | ${i.kategori}');
  }
  stdout.writeln('subtotal=${rupiah(h.subtotal)} diskon=${rupiah(h.diskon)} pajak=${rupiah(h.pajak)} '
      'total=${rupiah(h.total)} selisih=${h.selisih}');
}

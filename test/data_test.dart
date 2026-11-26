import 'dart:convert';
import 'dart:typed_data';

import 'package:catatan_pengeluaran/core/kategori_bawaan.dart';
import 'package:catatan_pengeluaran/core/tanggal.dart';
import 'package:catatan_pengeluaran/data/csv_excel.dart';
import 'package:catatan_pengeluaran/data/impor.dart';
import 'package:catatan_pengeluaran/data/models.dart';
import 'package:catatan_pengeluaran/data/repository.dart';
import 'package:catatan_pengeluaran/services/struk_ai.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Isi `pengeluaran.csv` milik pengguna (label kategori lama).
const csvAsli = '''tanggal,kategori,keterangan,jumlah
2026-11-25,Makan,Makan siang ikan pecak,25000
2026-11-25,Makan,Makan malam KFC,60500
2026-11-25,Barang,Mouse,504044
2026-11-25,Barang,Racun semut,40259
2026-11-25,Care,Sunscreen,77377
2026-11-26,Layanan,Service AC,88000
2026-11-26,Biaya Bank,Admin bank,2000
''';

void main() {
  final hariIni = DateTime(2026, 11, 26);
  late Database db;
  late Repository repo;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: Repository.versi,
        onConfigure: Repository.konfigurasi,
        onCreate: Repository.buatSkema,
        singleInstance: false,
      ),
    );
    repo = Repository(db);
  });
  tearDown(() => db.close());

  group('Repository', () {
    test('seed 10 kategori, Lainnya bawaan', () async {
      final k = await repo.semuaKategori();
      expect(k.map((e) => e.nama), [for (final b in kategoriBawaan) b.nama]);
      expect(k.singleWhere((e) => e.bawaan).nama, 'Lainnya');
    });

    test('tambah, ubah, hapus', () async {
      final idMakan = await repo.idKategori('Makan');
      final id = await repo.tambah(Pengeluaran(tanggal: hariIni, kategoriId: idMakan, keterangan: ' Nasi ', jumlah: 15000));
      var semua = await repo.semuaPengeluaran();
      expect(semua.single.keterangan, 'Nasi');
      expect(semua.single.kategoriNama, 'Makan');
      await repo.ubah(Pengeluaran(id: id, tanggal: hariIni, kategoriId: idMakan, keterangan: 'Nasi padang', jumlah: 20000));
      semua = await repo.semuaPengeluaran();
      expect((semua.single.keterangan, semua.single.jumlah), ('Nasi padang', 20000));
      await repo.hapus(id);
      expect(await repo.semuaPengeluaran(), isEmpty);
    });

    test('database menolak jumlah <= 0', () async {
      final id = await repo.idKategori('Makan');
      expect(
        () => repo.tambah(Pengeluaran(tanggal: hariIni, kategoriId: id, keterangan: 'x', jumlah: 0)),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('kategori bawaan tidak bisa diarsipkan; kategori lain bisa', () async {
      final k = await repo.semuaKategori();
      expect(() => repo.setArsip(k.last.id, true), throwsStateError);
      await repo.setArsip(k.first.id, true);
      expect((await repo.semuaKategori()).first.diarsipkan, isTrue);
    });

    test('pengaturan disimpan', () async {
      await repo.simpanPengaturan('tema', 'dark');
      await repo.simpanPengaturan('tema', 'light');
      expect(await repo.bacaPengaturan('tema'), 'light');
      expect(await repo.bacaPengaturan('tidak-ada'), isNull);
    });
  });

  group('validasi', () {
    test('aturan 1–3', () {
      String? v(int j, String k, DateTime t) => validasiPengeluaran(jumlah: j, keterangan: k, tanggal: t, hariIni: hariIni);
      expect(v(1000, 'ok', hariIni), isNull);
      expect(v(0, 'ok', hariIni), isNotNull);
      expect(v(1000000001, 'ok', hariIni), isNotNull);
      expect(v(1000, '  ', hariIni), isNotNull);
      expect(v(1000, 'x' * 101, hariIni), isNotNull);
      expect(v(1000, 'ok', DateTime(2026, 11, 27)), 'Tanggal tidak boleh melewati hari ini');
    });
  });

  group('Impor/ekspor CSV', () {
    test('impor pengeluaran.csv: label lama dipetakan, duplikat dilewati', () async {
      final r1 = await imporCsv(repo, csvAsli, hariIni);
      expect((r1.diimpor, r1.duplikat), (7, 0));
      expect(r1.galat, isEmpty);
      final semua = await repo.semuaPengeluaran();
      expect(semua.fold<int>(0, (a, p) => a + p.jumlah), 797180);
      final peta = {for (final p in semua) p.keterangan: p.kategoriNama};
      expect(peta['Sunscreen'], 'Perawatan Diri');
      expect(peta['Admin bank'], 'Admin/Parkir');
      expect(semua.every((p) => p.sumber == Sumber.impor), isTrue);

      final r2 = await imporCsv(repo, csvAsli, hariIni);
      expect((r2.diimpor, r2.duplikat), (0, 7));
      expect(r2.pesan, '0 catatan diimpor, 7 duplikat dilewati');
    });

    test('baris tidak valid dilaporkan dengan nomor baris; pemisah ; dan BOM', () async {
      const teks = '\uFEFFtanggal;kategori;keterangan;jumlah\n'
          '2026-11-20;Jajan;Kopi;18.000\n'
          'kemarin;Jajan;Kopi;18000\n'
          '2026-11-20;Jajan;Kopi;abc\n'
          '2026-12-01;Jajan;Masa depan;1000\n'
          '20/11/2026;Tidak Ada;Lain-lain;5rb\n'
          '2026-11-20;Jajan;Kopi;18000\n';
      final r = await imporCsv(repo, teks, hariIni);
      expect(r.diimpor, 2);
      expect(r.duplikat, 1);
      expect(r.galat, [
        'Baris 3: tanggal tidak terbaca',
        'Baris 4: jumlah tidak terbaca',
        'Baris 5: tanggal tidak boleh melewati hari ini',
      ]);
      final lain = (await repo.semuaPengeluaran()).firstWhere((p) => p.keterangan == 'Lain-lain');
      expect((lain.kategoriNama, lain.jumlah), ('Lainnya', 5000));
    });

    test('header salah', () async {
      final r = await imporCsv(repo, 'a,b\n1,2', hariIni);
      expect(r.diimpor, 0);
      expect(r.galat.single, startsWith('Header wajib'));
    });

    test('ekspor CSV bisa diimpor ulang (round-trip)', () async {
      await imporCsv(repo, csvAsli, hariIni);
      final teks = tulisCsv(await repo.semuaPengeluaran());
      expect(teks.split('\n').first, 'tanggal,kategori,keterangan,jumlah');
      expect(teks.split('\n')[1], '2026-11-25,Makan,Makan siang ikan pecak,25000');
      final b = bacaCsv(teks, kategori: [for (final k in kategoriBawaan) k.nama], hariIni: hariIni);
      expect(b.galat, isEmpty);
      expect(b.baris.length, 7);
      expect(b.baris.map((x) => x.kategori).toSet(),
          {'Makan', 'Barang', 'Perawatan Diri', 'Layanan', 'Admin/Parkir'});
    });

    test('Excel bulanan: sheet Catatan + Ringkasan', () async {
      await imporCsv(repo, csvAsli, hariIni);
      final semua = await repo.semuaPengeluaran();
      final x = Excel.decodeBytes(tulisExcelBulanan(semua, hariIni));
      expect(x.tables.keys.toSet(), {'Catatan', 'Ringkasan'});
      expect(x.tables['Catatan']!.maxRows, 8);
      final ring = x.tables['Ringkasan']!.rows;
      final teks = [for (final r in ring) r.map((c) => c?.value?.toString() ?? '').toList()];
      expect(teks[0][0], 'Pengeluaran November 2026');
      final kepala = teks.indexWhere((r) => r.isNotEmpty && r[0] == 'kategori');
      expect(teks[kepala].take(4), ['kategori', 'catatan', 'jumlah', 'persen']);
      expect(teks[kepala + 1].take(3), ['Barang', '2', '544303'], reason: 'urut dari terbesar');
      expect(teks.last.take(3), ['Total', '7', '797180']);
    });
  });

  group('StrukAiService', () {
    final kategori = [for (final k in kategoriBawaan) k.nama];
    final jpeg = Uint8List.fromList([1, 2, 3]);

    http.Response balasan(Map<String, dynamic> isi, {int status = 200}) => http.Response.bytes(
          utf8.encode(jsonEncode({
            'choices': [
              {
                'message': {'content': '```json\n${jsonEncode(isi)}\n```'},
              },
            ],
          })),
          status,
        );

    test('OpenRouter: body memakai routing ZDR dan hasil divalidasi', () async {
      late Map<String, dynamic> body;
      late http.Request req;
      final svc = StrukAiService(client: MockClient((r) async {
        req = r;
        body = jsonDecode(r.body) as Map<String, dynamic>;
        return balasan({
          'toko': 'Toko Sumber Rejeki',
          'tanggal': '2026-11-26',
          'item': [
            {'nama': 'Sabun', 'jumlah': 15900, 'kategori': 'Perawatan Rumah'},
            {'nama': 'Air', 'jumlah': '6.000', 'kategori': 'Minuman'},
          ],
          'diskon': 1000,
          'pajak': 0,
          'total': 20900,
        });
      }));
      final h = await svc.baca(jalur: JalurAi.openrouter, apiKey: 'k', jpeg: jpeg, kategori: kategori);
      expect(req.url.host, 'openrouter.ai');
      expect(req.headers['Authorization'], 'Bearer k');
      expect(body['provider'], {
        'only': ['fireworks', 'together', 'deepinfra'],
        'data_collection': 'deny',
        'zdr': true,
      });
      expect(body['max_tokens'], 4000);
      final konten = (body['messages'] as List)[1]['content'] as List;
      expect(konten[1]['image_url']['url'], startsWith('data:image/jpeg;base64,'));
      expect(h.item[1].kategori, kategoriLainnya, reason: 'kategori asing → Lainnya');
      expect(h.item[1].jumlah, 6000);
      expect(h.tanggal, dariIso('2026-11-26'));
      expect(h.selisih, 0);
    });

    test('DeepSeek langsung: tanpa blok provider', () async {
      late http.Request req;
      final svc = StrukAiService(client: MockClient((r) async {
        req = r;
        return balasan({
          'toko': '',
          'item': [
            {'nama': 'A', 'jumlah': 1000, 'kategori': 'Jajan'},
          ],
          'total': 1500,
        });
      }));
      final h = await svc.baca(jalur: JalurAi.deepseek, apiKey: 'k', jpeg: jpeg, kategori: kategori);
      expect(req.url.toString(), 'https://api.deepseek.com/chat/completions');
      expect((jsonDecode(req.body) as Map).containsKey('provider'), isFalse);
      expect(h.toko, 'Struk belanja');
      expect(h.selisih, -500, reason: 'aturan 7: selisih tak terjelaskan');
    });

    test('teks kapital semua dirapikan', () {
      expect(rapikanTeks('TOKO SUMBER REJEKI'), 'Toko Sumber Rejeki');
      expect(rapikanTeks('AIR MINERAL 1,5L'), 'Air Mineral 1,5L');
      expect(rapikanTeks('Indomaret Point'), 'Indomaret Point');
      expect(rapikanTeks('123'), '123');
    });

    test('galat ramah pengguna', () async {
      Future<String> pesan(http.Response r) async {
        try {
          await StrukAiService(client: MockClient((_) async => r))
              .baca(jalur: JalurAi.openrouter, apiKey: 'k', jpeg: jpeg, kategori: kategori);
          return '';
        } on GalatStruk catch (e) {
          return e.pesan;
        }
      }

      expect(await pesan(http.Response('', 401)), contains('API key ditolak'));
      expect(await pesan(http.Response('', 402)), contains('Saldo'));
      expect(await pesan(http.Response('', 500)), contains('500'));
      expect(await pesan(balasan({'item': []})), contains('Tidak ada item'));
      expect(
        await pesan(balasan({
          'item': [
            {'nama': 'A', 'jumlah': 0},
          ],
          'total': 1,
        })),
        contains('Jumlah item tidak valid'),
      );
    });
  });
}

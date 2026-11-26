import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/kategori_bawaan.dart';
import '../core/tanggal.dart';

/// Jalur pemanggilan DeepSeek untuk fitur baca struk.
enum JalurAi {
  /// OpenRouter, dibatasi ke host zero data retention (ZDR) tanpa
  /// pengumpulan data untuk training. Default.
  openrouter,

  /// API DeepSeek langsung — mengikuti kebijakan data DeepSeek.
  deepseek,
}

class ItemStruk {
  const ItemStruk(this.nama, this.jumlah, this.kategori);
  final String nama;
  final int jumlah;
  final String kategori;
  ItemStruk denganKategori(String k) => ItemStruk(nama, jumlah, k);
}

class HasilStruk {
  const HasilStruk({
    required this.toko,
    required this.tanggal,
    required this.item,
    required this.diskon,
    required this.pajak,
    required this.total,
  });

  final String toko;
  final DateTime? tanggal;
  final List<ItemStruk> item;
  final int diskon;
  final int pajak;
  final int total;

  int get subtotal => item.fold(0, (a, i) => a + i.jumlah);

  /// Selisih yang tidak terjelaskan diskon/pajak (aturan bisnis 7).
  int get selisih => subtotal - diskon + pajak - total;

  HasilStruk denganItem(List<ItemStruk> baru) =>
      HasilStruk(toko: toko, tanggal: tanggal, item: baru, diskon: diskon, pajak: pajak, total: total);

  /// Validasi keluaran AI. Melempar [FormatException] bila tidak layak.
  factory HasilStruk.dariJson(Map<String, dynamic> j, List<String> kategori) {
    int angka(Object? v, String nama, {bool wajibPositif = false}) {
      final n = switch (v) {
        int x => x,
        double x => x.round(),
        String x => int.tryParse(x.replaceAll(RegExp(r'[^0-9]'), '')),
        null => 0,
        _ => null,
      };
      if (n == null || n < 0 || (wajibPositif && n == 0)) throw FormatException('$nama tidak valid');
      return n;
    }

    final daftar = j['item'];
    if (daftar is! List || daftar.isEmpty) throw const FormatException('Tidak ada item terbaca');
    final item = <ItemStruk>[];
    for (final raw in daftar) {
      if (raw is! Map) throw const FormatException('Item tidak valid');
      final nama = (raw['nama'] ?? '').toString().trim();
      if (nama.isEmpty) throw const FormatException('Nama item kosong');
      final k = (raw['kategori'] ?? '').toString();
      item.add(ItemStruk(
        rapikanTeks(nama.length > 100 ? nama.substring(0, 100) : nama),
        angka(raw['jumlah'], 'Jumlah item', wajibPositif: true),
        kategori.contains(k) ? k : kategoriLainnya,
      ));
    }
    DateTime? tgl;
    final t = j['tanggal'];
    if (t is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(t)) tgl = dariIso(t);
    final hasil = HasilStruk(
      toko: (j['toko'] ?? '').toString().trim().isEmpty ? 'Struk belanja' : rapikanTeks(j['toko'].toString().trim()),
      tanggal: tgl,
      item: item,
      diskon: angka(j['diskon'], 'Diskon'),
      pajak: angka(j['pajak'], 'Pajak'),
      total: angka(j['total'], 'Total', wajibPositif: true),
    );
    return hasil;
  }
}

/// Teks struk sering huruf kapital semua; ubah ke Huruf Awal Kapital agar
/// enak dibaca di daftar catatan. Teks campuran dibiarkan apa adanya.
String rapikanTeks(String s) {
  if (s != s.toUpperCase() || !RegExp(r'[A-Z]').hasMatch(s)) return s;
  // Kata berisi angka (800ML, 1,5L) dibiarkan agar satuan tetap terbaca.
  return s
      .split(' ')
      .map((k) => k.isEmpty || RegExp(r'\d').hasMatch(k) ? k : k[0] + k.substring(1).toLowerCase())
      .join(' ');
}

class GalatStruk implements Exception {
  const GalatStruk(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

String promptStruk(List<String> kategori) => '''
Kamu membaca foto struk belanja Indonesia. Balas HANYA dengan JSON:
{"toko": string, "tanggal": "YYYY-MM-DD" atau null,
 "item": [{"nama": string, "jumlah": integer rupiah total baris, "kategori": salah satu dari ${jsonEncode(kategori)}}],
 "diskon": integer (0 jika tidak ada), "pajak": integer (0 jika tidak ada), "total": integer TOTAL yang dibayar}
Aturan: angka tanpa titik/koma ribuan; "jumlah" adalah harga baris setelah dikali kuantitas;
jangan masukkan baris subtotal/total/tunai/kembalian sebagai item; pilih "$kategoriLainnya" bila ragu.''';

/// Membangun body permintaan chat completions (format OpenAI-compatible).
Map<String, dynamic> bodyPermintaan(JalurAi jalur, Uint8List jpeg, List<String> kategori) => {
      'model': jalur == JalurAi.openrouter ? 'deepseek/deepseek-v4.1-flash' : 'deepseek-flash',
      'temperature': 0,
      // Wajib: tanpa batas, OpenRouter memesan kuota 131k token dan bisa menolak (402).
      'max_tokens': 4000,
      'response_format': {'type': 'json_object'},
      'messages': [
        {'role': 'system', 'content': promptStruk(kategori)},
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': 'Baca struk ini.'},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,${base64Encode(jpeg)}'},
            },
          ],
        },
      ],
      if (jalur == JalurAi.openrouter)
        'provider': {
          'only': ['fireworks', 'together', 'deepinfra'],
          'data_collection': 'deny',
          'zdr': true,
        },
    };

Uri urlJalur(JalurAi j) => j == JalurAi.openrouter
    ? Uri.parse('https://openrouter.ai/api/v1/chat/completions')
    : Uri.parse('https://api.deepseek.com/chat/completions');

/// Mengambil objek JSON dari isi pesan model (toleran terhadap pagar ```json).
Map<String, dynamic> ambilJson(String isi) {
  final mulai = isi.indexOf('{');
  final akhir = isi.lastIndexOf('}');
  if (mulai < 0 || akhir <= mulai) throw const FormatException('Balasan AI bukan JSON');
  return jsonDecode(isi.substring(mulai, akhir + 1)) as Map<String, dynamic>;
}

class StrukAiService {
  StrukAiService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<HasilStruk> baca({
    required JalurAi jalur,
    required String apiKey,
    required Uint8List jpeg,
    required List<String> kategori,
  }) async {
    final http.Response res;
    try {
      res = await _client
          .post(
            urlJalur(jalur),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
              if (jalur == JalurAi.openrouter) 'X-Title': 'Catatan Pengeluaran',
            },
            body: jsonEncode(bodyPermintaan(jalur, jpeg, kategori)),
          )
          .timeout(const Duration(seconds: 60));
    } on Exception {
      throw const GalatStruk('Tidak bisa terhubung. Periksa koneksi internet.');
    }
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const GalatStruk('API key ditolak. Periksa di Lainnya → Baca struk.');
    }
    if (res.statusCode == 402) {
      throw const GalatStruk('Saldo/kredit API tidak cukup. Isi saldo di penyedia API.');
    }
    if (res.statusCode != 200) {
      throw GalatStruk('Layanan AI membalas ${res.statusCode}. Coba lagi nanti.');
    }
    try {
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final isi = j['choices'][0]['message']['content'] as String;
      return HasilStruk.dariJson(ambilJson(isi), kategori);
    } on FormatException catch (e) {
      throw GalatStruk('Struk tidak terbaca: ${e.message}. Coba foto ulang atau catat manual.');
    } catch (_) {
      throw const GalatStruk('Balasan AI tidak dikenali. Coba foto ulang atau catat manual.');
    }
  }

  /// Uji koneksi ringan (tanpa gambar) untuk memastikan API key valid.
  Future<void> uji({required JalurAi jalur, required String apiKey}) async {
    final res = await _client
        .post(
          urlJalur(jalur),
          headers: {'Authorization': 'Bearer $apiKey', 'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': jalur == JalurAi.openrouter ? 'deepseek/deepseek-v4.1-flash' : 'deepseek-flash',
            'max_tokens': 1,
            'messages': [
              {'role': 'user', 'content': 'ok'},
            ],
            if (jalur == JalurAi.openrouter)
              'provider': {
                'only': ['fireworks', 'together', 'deepinfra'],
                'data_collection': 'deny',
                'zdr': true,
              },
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode == 401 || res.statusCode == 403) throw const GalatStruk('API key ditolak');
    if (res.statusCode == 402) throw const GalatStruk('Saldo/kredit API tidak cukup');
    if (res.statusCode != 200) throw GalatStruk('Gagal (${res.statusCode})');
  }
}

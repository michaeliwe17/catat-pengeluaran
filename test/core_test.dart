import 'package:catatan_pengeluaran/core/input_cepat_parser.dart';
import 'package:catatan_pengeluaran/core/nominal_parser.dart';
import 'package:catatan_pengeluaran/core/pecahan.dart';
import 'package:catatan_pengeluaran/core/pembagian.dart';
import 'package:catatan_pengeluaran/core/rupiah.dart';
import 'package:catatan_pengeluaran/core/tanggal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hariIni = DateTime(2026, 11, 26);
  final kemarin = DateTime(2026, 11, 25);

  group('parseNominal', () {
    final kasus = {
      '88rb': 88000,
      '88k': 88000,
      '88 ribu': 88000,
      '60500': 60500,
      '77.377': 77377,
      '504044': 504044,
      '1,5jt': 1500000,
      '1.5jt': 1500000,
      '2jt': 2000000,
      'Rp25.000': 25000,
      'rp 25.000': 25000,
      '1.000.000': 1000000,
    };
    kasus.forEach((input, harapan) {
      test('$input → $harapan', () => expect(parseNominal(input), harapan));
    });
    test('tidak valid', () {
      for (final s in ['', 'abc', '0', '-5', '12x', '2000jt']) {
        expect(parseNominal(s), isNull, reason: s);
      }
    });
  });

  group('rupiah', () {
    test('format', () {
      expect(rupiah(88000), 'Rp88.000');
      expect(rupiah(504044), 'Rp504.044');
      expect(rupiah(0), 'Rp0');
      expect(rupiah(-1000), '−Rp1.000');
      expect(rupiah(1000000000), 'Rp1.000.000.000');
    });
    test('label pecahan', () {
      expect(labelPecahan(500), '500');
      expect(labelPecahan(100000), '100rb');
    });
  });

  group('PecahanState', () {
    test('50rb + 20rb + 5rb = 75.000, rincian dikelompokkan', () {
      var s = const PecahanState();
      for (final v in [50000, 20000, 5000, 50000]) {
        s = s.tambah(v)!;
      }
      expect(s.total, 125000);
      expect(s.rincian, {50000: 2, 20000: 1, 5000: 1});
      expect(s.rincian.keys.first, 50000);
    });
    test('urungkan menghapus pecahan terakhir; hapus kembali ke 0', () {
      final s = const PecahanState().tambah(100000)!.tambah(2000)!;
      expect(s.urungkan().total, 100000);
      expect(s.hapus().total, 0);
      expect(const PecahanState().urungkan().total, 0);
    });
    test('ketik manual lalu tambah pecahan', () {
      final s = PecahanState.ketik(77377).tambah(2000)!;
      expect(s.total, 79377);
      expect(s.diketik, 77377);
      expect(s.urungkan().total, 77377);
    });
    test('menolak melewati batas maksimal', () {
      expect(PecahanState.ketik(maxJumlah).tambah(500), isNull);
      expect(PecahanState.ketik(maxJumlah - 500).tambah(500)!.total, maxJumlah);
    });
  });

  group('bagiProporsional', () {
    test('diskon struk dibagi dan total tepat', () {
      final hasil = bagiProporsional([15900, 12500, 6000], 33400);
      expect(hasil.fold<int>(0, (a, b) => a + b), 33400);
      expect(hasil, [15439, 12136, 5825]);
    });
    test('kasus tepi', () {
      expect(bagiProporsional([], 100), isEmpty);
      expect(bagiProporsional([0, 0], 100), [100, 0]);
      expect(bagiProporsional([1, 1, 1], 100).fold<int>(0, (a, b) => a + b), 100);
    });
  });

  group('tanggal', () {
    test('label relatif', () {
      expect(labelRelatif(hariIni, hariIni), 'Hari ini');
      expect(labelRelatif(kemarin, hariIni), 'Kemarin');
      expect(labelRelatif(DateTime(2026, 11, 23), hariIni), 'Senin, 23 Nov');
    });
    test('iso bolak-balik', () {
      expect(keIso(hariIni), '2026-11-26');
      expect(dariIso('2026-11-26'), hariIni);
    });
    test('awal minggu = Senin', () => expect(awalMinggu(hariIni), DateTime(2026, 11, 23)));
  });

  group('parseInputCepat', () {
    test('format chat pengguna, termasuk konteks "kemarin"', () {
      const teks = 'kemarin\n'
          'makan siang ikan pecak 25rb\n'
          'makan malam kfc 60500\n'
          'barang beli mouse 504044\n'
          'barang racun semut 40259\n'
          'care 77377';
      final b = parseInputCepat(teks, hariIni);
      expect(b.length, 5);
      expect(b.every((x) => x.tanggal == kemarin), isTrue);
      expect(b[0].kategori, 'Makan');
      expect(b[0].keterangan, 'Makan siang ikan pecak');
      expect(b[0].jumlah, 25000);
      expect(b[2].kategori, 'Barang');
      expect(b[2].keterangan, 'Beli mouse');
      expect(b[3].keterangan, 'Racun semut');
      // "care 77377": kategori terbaca, keterangan kosong → wajib dilengkapi.
      expect(b[4].kategori, 'Perawatan Diri');
      expect(b[4].keterangan, '');
      expect(b[4].valid, isFalse);
      expect(b[4].salin(keterangan: 'Sunscreen').valid, isTrue);
    });

    test('tebakan kategori dari kata kunci', () {
      final b = parseInputCepat('service ac 88rb\nadmin bank 2rb\nparkir motor 2 rb\njajan es teh 5000', hariIni);
      expect(b.map((x) => x.kategori), ['Perawatan Rumah', 'Admin/Parkir', 'Admin/Parkir', 'Jajan']);
      expect(b.map((x) => x.keterangan), ['Service ac', 'Admin bank', 'Parkir motor', 'Es teh']);
      expect(b.map((x) => x.jumlah), [88000, 2000, 2000, 5000]);
      expect(b.every((x) => x.tanggal == hariIni), isTrue);
    });

    test('kata tanggal di awal baris hanya berlaku untuk baris itu', () {
      final b = parseInputCepat('kemarin parkir 2rb\nparkir 3rb', hariIni);
      expect(b[0].tanggal, kemarin);
      expect(b[1].tanggal, hariIni);
    });

    test('baris "hari ini" mengembalikan konteks', () {
      final b = parseInputCepat('kemarin\nparkir 2rb\nhari ini\nparkir 3rb', hariIni);
      expect(b.map((x) => x.tanggal), [kemarin, hariIni]);
    });

    test('nominal tidak terbaca → galat; kategori tak dikenal → null', () {
      final b = parseInputCepat('beli sesuatu\nkondangan 100rb\nRp 25.000 ongkir? Rp 25.000', hariIni);
      expect(b[0].galat, isNotNull);
      expect(b[0].valid, isFalse);
      expect(b[1].kategori, isNull);
      expect(b[1].jumlah, 100000);
      expect(b[2].jumlah, 25000);
    });

    test('teks kosong', () => expect(parseInputCepat('  \n ', hariIni), isEmpty));
  });
}

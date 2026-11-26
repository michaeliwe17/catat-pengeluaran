import 'package:catatan_pengeluaran/core/kategori_bawaan.dart';
import 'package:catatan_pengeluaran/core/tanggal.dart';
import 'package:catatan_pengeluaran/core/tema.dart';
import 'package:catatan_pengeluaran/data/models.dart';
import 'package:catatan_pengeluaran/data/repository.dart';
import 'package:catatan_pengeluaran/services/struk_ai.dart';
import 'package:catatan_pengeluaran/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart' show Database;

final hariIniUji = DateTime(2026, 11, 26);

/// Repository di memori untuk widget test (tanpa SQLite).
class RepoPalsu implements Repository {
  RepoPalsu({List<Pengeluaran> awal = const []}) {
    for (final p in awal) {
      _tambahSinkron(p);
    }
  }

  final kategori = <Kategori>[
    for (var i = 0; i < kategoriBawaan.length; i++)
      Kategori(
        id: i + 1,
        nama: kategoriBawaan[i].nama,
        ikon: kategoriBawaan[i].ikon,
        warna: kategoriBawaan[i].warna,
        urutan: i,
        bawaan: kategoriBawaan[i].nama == kategoriLainnya,
      ),
  ];
  final data = <Pengeluaran>[];
  final pengaturan = <String, String>{};
  var _id = 0;

  String _nama(int id) => kategori.firstWhere((k) => k.id == id).nama;

  int _tambahSinkron(Pengeluaran p) {
    _id++;
    data.add(Pengeluaran(
      id: _id,
      tanggal: p.tanggal,
      kategoriId: p.kategoriId,
      keterangan: p.keterangan.trim(),
      jumlah: p.jumlah,
      sumber: p.sumber,
      fotoStruk: p.fotoStruk,
      kategoriNama: _nama(p.kategoriId),
    ));
    return _id;
  }

  @override
  Database get db => throw UnimplementedError();

  @override
  Future<List<Kategori>> semuaKategori() async => List.of(kategori);

  @override
  Future<List<Pengeluaran>> semuaPengeluaran() async =>
      List.of(data)..sort((a, b) => b.tanggal.compareTo(a.tanggal));

  @override
  Future<int> tambah(Pengeluaran p) async => _tambahSinkron(p);

  @override
  Future<void> tambahBanyak(List<Pengeluaran> d) async => d.forEach(_tambahSinkron);

  @override
  Future<void> ubah(Pengeluaran p) async {
    final i = data.indexWhere((x) => x.id == p.id);
    data[i] = Pengeluaran(
      id: p.id,
      tanggal: p.tanggal,
      kategoriId: p.kategoriId,
      keterangan: p.keterangan,
      jumlah: p.jumlah,
      sumber: p.sumber,
      kategoriNama: _nama(p.kategoriId),
    );
  }

  @override
  Future<void> hapus(int id) async => data.removeWhere((x) => x.id == id);

  @override
  Future<int> idKategori(String nama) async => kategori.firstWhere((k) => k.nama == nama).id;

  @override
  Future<bool> sudahAda(DateTime t, String k, int j) async =>
      data.any((x) => samaHari(x.tanggal, t) && x.keterangan.toLowerCase() == k.toLowerCase() && x.jumlah == j);

  @override
  Future<String?> bacaPengaturan(String kunci) async => pengaturan[kunci];

  @override
  Future<void> simpanPengaturan(String kunci, String nilai) async => pengaturan[kunci] = nilai;

  @override
  Future<void> ubahKategori(int id, {String? nama, int? warna, String? ikon}) async {}

  @override
  Future<void> setArsip(int id, bool arsip) async {}

  @override
  Future<void> pindahUrutan(List<int> idUrut) async {}
}

class KunciPalsu implements PenyimpanKunci {
  final m = <JalurAi, String>{};
  @override
  Future<String?> baca(JalurAi jalur) async => m[jalur];
  @override
  Future<void> simpan(JalurAi jalur, String kunci) async => m[jalur] = kunci;
}

Pengeluaran catatan(String tgl, String kategori, String ket, int jumlah) => Pengeluaran(
      tanggal: dariIso(tgl),
      kategoriId: kategoriBawaan.indexWhere((k) => k.nama == kategori) + 1,
      keterangan: ket,
      jumlah: jumlah,
    );

/// Tujuh catatan dari `pengeluaran.csv`.
List<Pengeluaran> dataAwal() => [
      catatan('2026-11-25', 'Makan', 'Makan siang ikan pecak', 25000),
      catatan('2026-11-25', 'Makan', 'Makan malam KFC', 60500),
      catatan('2026-11-25', 'Barang', 'Mouse', 504044),
      catatan('2026-11-25', 'Perawatan Rumah', 'Racun semut', 40259),
      catatan('2026-11-25', 'Perawatan Diri', 'Sunscreen', 77377),
      catatan('2026-11-26', 'Perawatan Rumah', 'Service AC', 88000),
      catatan('2026-11-26', 'Admin/Parkir', 'Admin bank', 2000),
    ];

Widget bungkus(Widget anak, {required RepoPalsu repo, KunciPalsu? kunci, List overrides = const []}) =>
    ProviderScope(
      overrides: [
        repoProvider.overrideWithValue(repo),
        hariIniProvider.overrideWithValue(hariIniUji),
        penyimpanKunciProvider.overrideWithValue(kunci ?? KunciPalsu()),
        ...overrides.cast(),
      ],
      child: MaterialApp(theme: buatTema(Brightness.light), home: Scaffold(body: anak)),
    );

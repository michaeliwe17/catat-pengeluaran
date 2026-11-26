import 'package:sqflite/sqflite.dart';

import '../core/kategori_bawaan.dart';
import '../core/tanggal.dart';
import 'models.dart';

/// Akses SQLite lokal. Semua data tersimpan di HP (keputusan 1).
class Repository {
  Repository(this.db);

  final Database db;

  static const versi = 1;

  static Future<void> buatSkema(Database db, int _) async {
    await db.execute('''
      CREATE TABLE kategori(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL UNIQUE COLLATE NOCASE,
        ikon TEXT NOT NULL,
        warna INTEGER NOT NULL,
        urutan INTEGER NOT NULL,
        diarsipkan INTEGER NOT NULL DEFAULT 0,
        bawaan INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE pengeluaran(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        kategori_id INTEGER NOT NULL REFERENCES kategori(id),
        keterangan TEXT NOT NULL,
        jumlah INTEGER NOT NULL CHECK (jumlah > 0 AND jumlah <= 1000000000),
        sumber TEXT NOT NULL DEFAULT 'manual',
        foto_struk TEXT,
        dibuat_pada TEXT NOT NULL,
        diubah_pada TEXT NOT NULL
      )''');
    await db.execute('CREATE INDEX idx_pengeluaran_tanggal ON pengeluaran(tanggal)');
    await db.execute('CREATE TABLE pengaturan(kunci TEXT PRIMARY KEY, nilai TEXT NOT NULL)');
    final batch = db.batch();
    for (var i = 0; i < kategoriBawaan.length; i++) {
      final k = kategoriBawaan[i];
      batch.insert('kategori', {
        'nama': k.nama,
        'ikon': k.ikon,
        'warna': k.warna,
        'urutan': i,
        'bawaan': k.nama == kategoriLainnya ? 1 : 0,
      });
    }
    await batch.commit(noResult: true);
  }

  static Future<void> konfigurasi(Database db) => db.execute('PRAGMA foreign_keys = ON');

  // ---------------- Kategori ----------------

  Future<List<Kategori>> semuaKategori() async {
    final rows = await db.query('kategori', orderBy: 'urutan, id');
    return rows.map(Kategori.dariMap).toList();
  }

  Future<void> ubahKategori(int id, {String? nama, int? warna, String? ikon}) async {
    await db.update(
      'kategori',
      {'nama': ?nama, 'warna': ?warna, 'ikon': ?ikon},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Aturan bisnis 4: kategori yang masih dipakai hanya bisa diarsipkan.
  /// Kategori bawaan (Lainnya) tidak bisa diarsipkan.
  Future<void> setArsip(int id, bool arsip) async {
    final k = (await db.query('kategori', where: 'id = ?', whereArgs: [id])).single;
    if (arsip && k['bawaan'] == 1) throw StateError('Kategori bawaan tidak bisa diarsipkan');
    await db.update('kategori', {'diarsipkan': arsip ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> pindahUrutan(List<int> idUrut) async {
    final batch = db.batch();
    for (var i = 0; i < idUrut.length; i++) {
      batch.update('kategori', {'urutan': i}, where: 'id = ?', whereArgs: [idUrut[i]]);
    }
    await batch.commit(noResult: true);
  }

  Future<int> idKategori(String nama) async {
    final r = await db.query('kategori', columns: ['id'], where: 'nama = ?', whereArgs: [nama]);
    if (r.isNotEmpty) return r.first['id'] as int;
    final lain = await db.query('kategori', columns: ['id'], where: 'nama = ?', whereArgs: [kategoriLainnya]);
    return lain.first['id'] as int;
  }

  // ---------------- Pengeluaran ----------------

  Future<List<Pengeluaran>> semuaPengeluaran() async {
    final rows = await db.rawQuery('''
      SELECT p.*, k.nama AS kategori_nama FROM pengeluaran p
      JOIN kategori k ON k.id = p.kategori_id
      ORDER BY p.tanggal DESC, p.id ASC''');
    return rows.map(Pengeluaran.dariMap).toList();
  }

  Map<String, Object?> _keMap(Pengeluaran p, {required bool baru}) {
    final now = DateTime.now().toIso8601String();
    return {
      'tanggal': keIso(p.tanggal),
      'kategori_id': p.kategoriId,
      'keterangan': p.keterangan.trim(),
      'jumlah': p.jumlah,
      'sumber': p.sumber.name,
      'foto_struk': p.fotoStruk,
      if (baru) 'dibuat_pada': now,
      'diubah_pada': now,
    };
  }

  Future<int> tambah(Pengeluaran p) => db.insert('pengeluaran', _keMap(p, baru: true));

  Future<void> tambahBanyak(List<Pengeluaran> daftar) async {
    await db.transaction((txn) async {
      for (final p in daftar) {
        await txn.insert('pengeluaran', _keMap(p, baru: true));
      }
    });
  }

  Future<void> ubah(Pengeluaran p) async {
    await db.update('pengeluaran', _keMap(p, baru: false), where: 'id = ?', whereArgs: [p.id]);
  }

  Future<void> hapus(int id) => db.delete('pengeluaran', where: 'id = ?', whereArgs: [id]);

  /// Aturan bisnis 9: duplikat = tanggal + keterangan + jumlah sama.
  Future<bool> sudahAda(DateTime tanggal, String keterangan, int jumlah) async {
    final r = await db.query(
      'pengeluaran',
      columns: ['id'],
      where: 'tanggal = ? AND keterangan = ? COLLATE NOCASE AND jumlah = ?',
      whereArgs: [keIso(tanggal), keterangan.trim(), jumlah],
      limit: 1,
    );
    return r.isNotEmpty;
  }

  // ---------------- Pengaturan ----------------

  Future<String?> bacaPengaturan(String kunci) async {
    final r = await db.query('pengaturan', where: 'kunci = ?', whereArgs: [kunci]);
    return r.isEmpty ? null : r.first['nilai'] as String;
  }

  Future<void> simpanPengaturan(String kunci, String nilai) =>
      db.insert('pengaturan', {'kunci': kunci, 'nilai': nilai}, conflictAlgorithm: ConflictAlgorithm.replace);
}

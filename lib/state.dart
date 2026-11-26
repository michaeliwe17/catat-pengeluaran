import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'core/tanggal.dart';
import 'data/models.dart';
import 'data/repository.dart';
import 'services/struk_ai.dart';

/// Diganti di `main.dart` setelah database dibuka.
final repoProvider = Provider<Repository>((ref) => throw UnimplementedError('repoProvider belum di-override'));

/// Tanggal hari ini (tanpa jam). Di-override pada test; di-invalidate saat app
/// kembali aktif agar tetap benar setelah lewat tengah malam.
final hariIniProvider = Provider<DateTime>((ref) => tanggalSaja(DateTime.now()));

/// Dinaikkan setiap kali data berubah supaya provider data dibaca ulang.
class Revisi extends Notifier<int> {
  @override
  int build() => 0;
  void naik() => state++;
}

final revisiProvider = NotifierProvider<Revisi, int>(Revisi.new);

final kategoriProvider = FutureProvider<List<Kategori>>((ref) {
  ref.watch(revisiProvider);
  return ref.watch(repoProvider).semuaKategori();
});

final pengeluaranProvider = FutureProvider<List<Pengeluaran>>((ref) {
  ref.watch(revisiProvider);
  return ref.watch(repoProvider).semuaPengeluaran();
});

/// Peta nama kategori → data kategori (untuk warna/ikon).
final petaKategoriProvider = Provider<Map<String, Kategori>>((ref) {
  final daftar = ref.watch(kategoriProvider).value ?? const [];
  return {for (final k in daftar) k.nama: k};
});

class Pengaturan {
  const Pengaturan({this.tema = ThemeMode.system, this.jalur = JalurAi.openrouter});
  final ThemeMode tema;
  final JalurAi jalur;
}

class PengaturanNotifier extends AsyncNotifier<Pengaturan> {
  @override
  Future<Pengaturan> build() async {
    final repo = ref.watch(repoProvider);
    final tema = await repo.bacaPengaturan('tema');
    final jalur = await repo.bacaPengaturan('jalur_ai');
    return Pengaturan(
      tema: ThemeMode.values.asNameMap()[tema] ?? ThemeMode.system,
      jalur: JalurAi.values.asNameMap()[jalur] ?? JalurAi.openrouter,
    );
  }

  Future<void> setTema(ThemeMode t) async {
    await ref.read(repoProvider).simpanPengaturan('tema', t.name);
    state = AsyncData(Pengaturan(tema: t, jalur: state.value?.jalur ?? JalurAi.openrouter));
  }

  Future<void> setJalur(JalurAi j) async {
    await ref.read(repoProvider).simpanPengaturan('jalur_ai', j.name);
    state = AsyncData(Pengaturan(tema: state.value?.tema ?? ThemeMode.system, jalur: j));
  }
}

final pengaturanProvider = AsyncNotifierProvider<PengaturanNotifier, Pengaturan>(PengaturanNotifier.new);

/// Penyimpanan API key. Android: Keystore lewat flutter_secure_storage.
abstract class PenyimpanKunci {
  Future<String?> baca(JalurAi jalur);
  Future<void> simpan(JalurAi jalur, String kunci);
}

class PenyimpanKunciAman implements PenyimpanKunci {
  final _s = const FlutterSecureStorage();
  @override
  Future<String?> baca(JalurAi jalur) => _s.read(key: 'api_key_${jalur.name}');
  @override
  Future<void> simpan(JalurAi jalur, String kunci) => kunci.isEmpty
      ? _s.delete(key: 'api_key_${jalur.name}')
      : _s.write(key: 'api_key_${jalur.name}', value: kunci);
}

final penyimpanKunciProvider = Provider<PenyimpanKunci>((ref) => PenyimpanKunciAman());

final strukAiProvider = Provider<StrukAiService>((ref) => StrukAiService());

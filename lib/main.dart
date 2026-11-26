import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'app.dart';
import 'data/repository.dart';
import 'state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final db = await openDatabase(
    p.join(await getDatabasesPath(), 'catatan_pengeluaran.db'),
    version: Repository.versi,
    onConfigure: Repository.konfigurasi,
    onCreate: Repository.buatSkema,
  );
  runApp(ProviderScope(
    overrides: [repoProvider.overrideWithValue(Repository(db))],
    child: const AplikasiCatatan(),
  ));
}

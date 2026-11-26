import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/tema.dart';
import 'features/catatan/catatan_tab.dart';
import 'features/laporan/laporan_tab.dart';
import 'features/lainnya/lainnya_tab.dart';
import 'state.dart';

class AplikasiCatatan extends ConsumerStatefulWidget {
  const AplikasiCatatan({super.key});

  @override
  ConsumerState<AplikasiCatatan> createState() => _AplikasiCatatanState();
}

class _AplikasiCatatanState extends ConsumerState<AplikasiCatatan> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Tetap benar setelah lewat tengah malam.
    if (s == AppLifecycleState.resumed) ref.invalidate(hariIniProvider);
  }

  @override
  Widget build(BuildContext context) {
    final tema = ref.watch(pengaturanProvider).value?.tema ?? ThemeMode.system;
    return MaterialApp(
      title: 'Catatan Pengeluaran',
      debugShowCheckedModeBanner: false,
      theme: buatTema(Brightness.light),
      darkTheme: buatTema(Brightness.dark),
      themeMode: tema,
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Kerangka(),
    );
  }
}

/// Navigasi bawah 3 tab: Catatan · Laporan · Lainnya.
class Kerangka extends StatefulWidget {
  const Kerangka({super.key});

  @override
  State<Kerangka> createState() => _KerangkaState();
}

class _KerangkaState extends State<Kerangka> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _tab, children: const [CatatanTab(), LaporanTab(), LainnyaTab()]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        height: 68,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.format_list_bulleted_rounded), label: 'Catatan'),
          NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.tune_rounded), label: 'Lainnya'),
        ],
      ),
    );
  }
}

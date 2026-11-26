import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../data/models.dart';

const Map<String, IconData> ikonKategori = {
  'makan': Icons.ramen_dining_outlined,
  'jajan': Icons.local_cafe_outlined,
  'layanan': Icons.room_service_outlined,
  'barang': Icons.shopping_bag_outlined,
  'parkir': Icons.local_parking_outlined,
  'transportasi': Icons.two_wheeler_outlined,
  'diri': Icons.spa_outlined,
  'rumah': Icons.cottage_outlined,
  'hadiah': Icons.card_giftcard_outlined,
  'lainnya': Icons.more_horiz,
};

/// Ikon kategori dalam kotak bersudut dengan latar warna lembut.
class KategoriIkon extends StatelessWidget {
  const KategoriIkon({super.key, required this.kategori, this.ukuran = 38, this.terpilih = false});

  final Kategori? kategori;
  final double ukuran;
  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final gelap = Theme.of(context).brightness == Brightness.dark;
    final c = kategori == null ? w.warn : Color(kategori!.warna);
    final latar = terpilih ? c : Color.lerp(w.surface, c, gelap ? .22 : .15)!;
    final ikon = terpilih ? Colors.white : (gelap ? Color.lerp(c, Colors.white, .3)! : c);
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(ukuran * .32)),
      child: Icon(
        kategori == null ? Icons.help_outline : (ikonKategori[kategori!.ikon] ?? Icons.label_outline),
        size: ukuran * .53,
        color: ikon,
      ),
    );
  }
}

/// Grid kategori 5 kolom (desain: 10 kategori tampil tanpa scroll).
class KategoriGrid extends StatelessWidget {
  const KategoriGrid({super.key, required this.daftar, required this.terpilih, required this.onPilih});

  final List<Kategori> daftar;
  final String? terpilih;
  final ValueChanged<Kategori> onPilih;

  @override
  Widget build(BuildContext context) {
    final w = context.w;
    final aktif = daftar.where((k) => !k.diarsipkan || k.nama == terpilih).toList();
    return LayoutBuilder(builder: (context, c) {
      final lebar = (c.maxWidth - 4 * 4) / 5;
      return Wrap(
        spacing: 4,
        runSpacing: 6,
        children: [
          for (final k in aktif)
            SizedBox(
              width: lebar,
              child: Semantics(
                button: true,
                selected: k.nama == terpilih,
                label: k.nama,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onPilih(k),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: k.nama == terpilih ? Color(k.warna) : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: KategoriIkon(kategori: k, ukuran: 40, terpilih: k.nama == terpilih),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        k.nama.replaceAll('/', '/\u200b'),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.15,
                          fontWeight: FontWeight.w600,
                          color: k.nama == terpilih ? w.ink : w.ink2,
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

/// Lembar bawah untuk memilih kategori. Mengembalikan kategori terpilih.
Future<Kategori?> pilihKategori(BuildContext context, List<Kategori> daftar, String? terpilih, {String? judul}) {
  return showModalBottomSheet<Kategori>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(judul ?? 'Kategori', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          KategoriGrid(daftar: daftar, terpilih: terpilih, onPilih: (k) => Navigator.pop(c, k)),
        ]),
      ),
    ),
  );
}

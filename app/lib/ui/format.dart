import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

/// Kimlikleri ekranda okunabilir adlara çevirir. Yalnızca gösterim içindir.
class Bicim {
  const Bicim(this.bas);

  final Baslangic bas;

  String kullanici(String? id) => bas.kullanicilar[id]?.ad ?? id ?? '—';
  String ekipman(String? id) => bas.ekipmanlar[id]?.ad ?? id ?? '—';
  String malzeme(String? id) => bas.malzemeler[id]?.ad ?? id ?? '—';

  String rol(String rol) => switch (rol) {
        'OGRENCI' => 'Öğrenci',
        'ARASTIRMACI' => 'Araştırmacı',
        _ => rol,
      };

  /// "E1 STM32 kartı → Ayşe Kaya" gibi tek satırlık özet.
  String islemOzeti(Islem i) => switch (i.tur) {
        Tur.odunc => '${ekipman(i.ekipman)} → ${kullanici(i.kullanici)}',
        Tur.iade => '${ekipman(i.ekipman)} iade alındı',
        Tur.tuket => '${malzeme(i.malzeme)}  −${i.adet}',
        Tur.stokEkle => '${malzeme(i.malzeme)}  +${i.adet}',
        _ => i.tur,
      };

  static IconData turIkonu(String tur) => switch (tur) {
        Tur.odunc => Icons.north_east,
        Tur.iade => Icons.south_west,
        Tur.tuket => Icons.remove_circle_outline,
        Tur.stokEkle => Icons.add_circle_outline,
        _ => Icons.circle_outlined,
      };

  static String turAdi(String tur) => switch (tur) {
        Tur.odunc => 'Ödünç',
        Tur.iade => 'İade',
        Tur.tuket => 'Tüketim',
        Tur.stokEkle => 'Stok ekleme',
        _ => tur,
      };
}

String basHarfler(String ad) {
  final p = ad.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
}

String gecenSure(DateTime t) {
  final f = DateTime.now().difference(t);
  if (f.inSeconds < 45) return 'az önce';
  if (f.inMinutes < 60) return '${f.inMinutes} dk önce';
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

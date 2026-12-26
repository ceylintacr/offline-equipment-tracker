import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'theme.dart';

/// Bir işlemin yolculuğundaki yeri. Mesajlaşma uygulamalarındaki tikler gibi:
/// ✓ cihazda kaydedildi, ✓✓ sunucuda kabul edildi, ✕ sunucuda reddedildi.
enum Konum { cihazda, gonderiliyor, sunucuda, reddedildi }

/// İşlemin nerede olduğunu denetleyicinin durumundan okur. Sunucu kaydında görünüyorsa
/// sunucunun sonucu esas alınır; yoksa işlem cihazdadır (senkron sürüyorsa yoldadır).
(Konum, String?) islemKonumu(TabletDenetleyici d, String islemId) {
  final c = d.cihaz!;
  for (final k in c.bilinenKayit) {
    if (k.islem.islemId == islemId) {
      return k.sonuc.kabulMu ? (Konum.sunucuda, null) : (Konum.reddedildi, k.sonuc.kod);
    }
  }
  final bekliyor = c.bekleyen.any((i) => i.islemId == islemId);
  return (bekliyor && d.senkronSurerken ? Konum.gonderiliyor : Konum.cihazda, null);
}

Konum durumdanKonum(String durum) => switch (durum) {
      IslemDurumu.yerel => Konum.cihazda,
      IslemDurumu.kabul => Konum.sunucuda,
      _ => Konum.reddedildi,
    };

extension KonumRengi on Konum {
  Color renk(BuildContext context) {
    final r = Renkler.of(context);
    return switch (this) {
      Konum.cihazda || Konum.gonderiliyor => r.yerel,
      Konum.sunucuda => r.kabul,
      Konum.reddedildi => r.red,
    };
  }

  Color zemin(BuildContext context) {
    final r = Renkler.of(context);
    return switch (this) {
      Konum.cihazda || Konum.gonderiliyor => r.yerelZemin,
      Konum.sunucuda => r.kabulZemin,
      Konum.reddedildi => r.redZemin,
    };
  }

  IconData get ikon => switch (this) {
        Konum.cihazda => Icons.done,
        Konum.gonderiliyor => Icons.done,
        Konum.sunucuda => Icons.done_all,
        Konum.reddedildi => Icons.close,
      };

  String get ad => switch (this) {
        Konum.cihazda => 'Cihazda',
        Konum.gonderiliyor => 'Gönderiliyor',
        Konum.sunucuda => 'Sunucuda',
        Konum.reddedildi => 'Reddedildi',
      };
}

/// Tek ikonluk durum işareti: ✓ / ✓✓ / ✕. Uzun basınca anlamı görünür.
class DurumTiki extends StatelessWidget {
  const DurumTiki(this.konum, {super.key, this.boyut = 20});

  final Konum konum;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    final renk = konum.renk(context);
    return Tooltip(
      message: switch (konum) {
        Konum.cihazda => 'Cihazda kaydedildi, gönderilmeyi bekliyor',
        Konum.gonderiliyor => 'Sunucuya gönderiliyor',
        Konum.sunucuda => 'Sunucuda kabul edildi',
        Konum.reddedildi => 'Sunucuda reddedildi',
      },
      child: Icon(konum.ikon, size: boyut, color: renk),
    );
  }
}

/// Tiklerin anlamı: "✓ cihazda  ✓✓ sunucuda  ✕ reddedildi".
class TikAciklamasi extends StatelessWidget {
  const TikAciklamasi({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final stil = t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant);
    Widget parca(Konum k, String metin) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(k.ikon, size: 14, color: k.renk(context)),
          const SizedBox(width: 3),
          Text(metin, style: stil),
        ]);
    return Wrap(spacing: 10, runSpacing: 2, children: [
      parca(Konum.cihazda, 'cihazda'),
      parca(Konum.sunucuda, 'sunucuda'),
      parca(Konum.reddedildi, 'reddedildi'),
    ]);
  }
}

/// Kargo takibindeki gibi üç adımlı iz: Cihazda → Gönderiliyor → Sunucuda (ya da Reddedildi).
class IzCubugu extends StatelessWidget {
  const IzCubugu(this.konum, {super.key, this.kod});

  final Konum konum;
  final String? kod;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final soluk = t.colorScheme.outlineVariant;
    final renk = konum.renk(context);
    final adim = switch (konum) {
      Konum.cihazda => 0,
      Konum.gonderiliyor => 1,
      Konum.sunucuda || Konum.reddedildi => 2,
    };
    final sonAd = konum == Konum.reddedildi ? 'Reddedildi' : 'Sunucuda';
    final etiketler = ['Cihazda', 'Gönderildi', sonAd];
    final ikonlar = [Icons.tablet_android, Icons.swap_vert, konum == Konum.reddedildi ? Icons.close : Icons.cloud_done_outlined];

    Widget nokta(int i) {
      final dolu = i <= adim;
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: dolu ? renk : Colors.transparent,
          border: Border.all(color: dolu ? renk : soluk, width: 1.5),
        ),
        child: Icon(ikonlar[i], size: 13, color: dolu ? konum.zemin(context) : soluk),
      );
    }

    Widget cizgi(int i) => Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            color: i < adim ? renk : soluk,
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(children: [nokta(0), cizgi(0), nokta(1), cizgi(1), nokta(2)]),
      const SizedBox(height: 3),
      Row(children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Text(
              i == 2 && kod != null ? '$sonAd · $kod' : etiketler[i],
              textAlign: [TextAlign.left, TextAlign.center, TextAlign.right][i],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.labelSmall?.copyWith(
                color: i <= adim ? renk : t.colorScheme.onSurfaceVariant,
                fontWeight: i == adim ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
      ]),
    ]);
  }
}

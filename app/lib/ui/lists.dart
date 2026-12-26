import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'format.dart';
import 'visuals.dart';
import 'symbols.dart';
import 'supply_sheet.dart';
import 'theme.dart';

enum _Suzgec { tumu, bosta, oduncte, bekleyen }

/// Ekipmanlar: büyük görselli kartlar ve üstte süzgeç şeridi. Kimde olduğu yerel görünüme
/// göre gösterilir. Ekipman burada seçilmez; ödünç ve iade yalnızca QR ile yapılır.
class EkipmanListesi extends StatefulWidget {
  const EkipmanListesi(this.d, {super.key});

  final TabletDenetleyici d;

  @override
  State<EkipmanListesi> createState() => _EkipmanListesiState();
}

class _EkipmanListesiState extends State<EkipmanListesi> {
  _Suzgec _suzgec = _Suzgec.tumu;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final gorunum = d.cihaz!.yerelGorunum().envanter.ekipmanlar;
    final bekleyen = {for (final i in d.cihaz!.bekleyen) i.ekipman};
    final ogeler = gorunum.entries.where((e) {
      return switch (_suzgec) {
        _Suzgec.tumu => true,
        _Suzgec.bosta => e.value == null,
        _Suzgec.oduncte => e.value != null,
        _Suzgec.bekleyen => bekleyen.contains(e.key),
      };
    }).toList();

    final sayilar = {
      _Suzgec.tumu: gorunum.length,
      _Suzgec.bosta: gorunum.values.where((v) => v == null).length,
      _Suzgec.oduncte: gorunum.values.where((v) => v != null).length,
      _Suzgec.bekleyen: gorunum.keys.where(bekleyen.contains).length,
    };

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SuzgecSeridi(
        secili: _suzgec,
        sayilar: sayilar,
        secildi: (s) => setState(() => _suzgec = s),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: ogeler.isEmpty
            ? Center(
                child: Text('Bu süzgece uyan ekipman yok.',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              )
            : GridView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.8,
                ),
                itemCount: ogeler.length,
                itemBuilder: (_, i) => _EkipmanKarti(
                  d,
                  ogeler[i].key,
                  sahip: ogeler[i].value,
                  bekliyor: bekleyen.contains(ogeler[i].key),
                ),
              ),
      ),
    ]);
  }
}

/// Kategori şeridi gibi: ikon, ad ve seçilinin altında siyah çizgi.
class _SuzgecSeridi extends StatelessWidget {
  const _SuzgecSeridi({required this.secili, required this.sayilar, required this.secildi});

  final _Suzgec secili;
  final Map<_Suzgec, int> sayilar;
  final ValueChanged<_Suzgec> secildi;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final ogeler = [
      (_Suzgec.tumu, Icons.grid_view_rounded, 'Tümü'),
      (_Suzgec.bosta, Icons.check_circle_outline, 'Rafta'),
      (_Suzgec.oduncte, Icons.person_outline, 'Ödünçte'),
      (_Suzgec.bekleyen, Icons.cloud_upload_outlined, 'Bekleyen'),
    ];
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.colorScheme.outlineVariant))),
      child: Row(children: [
        for (final (s, ikon, ad) in ogeler)
          Expanded(
            child: InkWell(
              onTap: () => secildi(s),
              child: Container(
                padding: const EdgeInsets.only(top: 6, bottom: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: s == secili ? t.colorScheme.onSurface : Colors.transparent, width: 2),
                  ),
                ),
                child: Column(children: [
                  Icon(ikon, size: 22, color: s == secili ? t.colorScheme.onSurface : t.colorScheme.onSurfaceVariant),
                  const SizedBox(height: 4),
                  Text(
                    '$ad ${sayilar[s]}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.labelMedium?.copyWith(
                      fontWeight: s == secili ? FontWeight.w700 : FontWeight.w500,
                      color: s == secili ? t.colorScheme.onSurface : t.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

class _EkipmanKarti extends StatelessWidget {
  const _EkipmanKarti(this.d, this.id, {required this.sahip, required this.bekliyor});

  final TabletDenetleyici d;
  final String id;
  final String? sahip;
  final bool bekliyor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    final b = Bicim(d.bas!);
    final ad = b.ekipman(id);
    final kullanici = d.bas!.kullanicilar[sahip];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: Stack(children: [
          Positioned.fill(child: Gorsel(ikon: ekipmanIkonu(id, ad), ton: tonSec(id))),
          // Sol üstte durum etiketi
          Positioned(
            left: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: t.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: golge(context),
              ),
              child: Text(
                sahip == null ? 'Rafta' : 'Ödünçte',
                style: t.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          // Sağ üstte, gönderilmeyi bekleyen işlemi varsa tek tik
          if (bekliyor)
            Positioned(
              right: 10,
              top: 10,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: t.colorScheme.surface, shape: BoxShape.circle, boxShadow: golge(context)),
                child: const Center(child: DurumTiki(Konum.cihazda, boyut: 18)),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: Text(ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.titleSmall),
        ),
        const SizedBox(width: 6),
        Text(id, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
      ]),
      const SizedBox(height: 1),
      Text(
        kullanici == null ? (sahip == null ? 'Ödünç verilebilir' : sahip!) : '${kullanici.ad} · ${b.rol(kullanici.rol)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
      ),
      if (bekliyor)
        Text('gönderilmeyi bekliyor',
            style: t.textTheme.bodySmall?.copyWith(color: r.yerel, fontWeight: FontWeight.w600))
      else
        Text(
          sahip == null ? 'Hemen alınabilir' : 'İade bekleniyor',
          style: t.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
    ]);
  }
}

/// Sarf malzemeleri: görselli satırlar, sağda yerel stok; dokununca tüket / stok ekle.
class MalzemeListesi extends StatelessWidget {
  const MalzemeListesi(this.d, {super.key, this.kaydirilabilir = true});

  final TabletDenetleyici d;
  final bool kaydirilabilir;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    final b = Bicim(d.bas!);
    final stok = d.cihaz!.yerelGorunum().envanter.stok;
    final bekleyen = {for (final i in d.cihaz!.bekleyen) i.malzeme};
    final ogeler = stok.entries.toList();

    Widget satir(MapEntry<String, int> e) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => malzemeSayfasiniAc(context, d, e.key),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
            child: Row(children: [
              Gorsel(ikon: malzemeIkonu(e.key, b.malzeme(e.key)), ton: tonSec(e.key), boyut: 60, yaricap: 12),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.malzeme(e.key), maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    bekleyen.contains(e.key) ? '${e.key} · gönderilmeyi bekliyor' : '${e.key} · sarf malzemesi',
                    style: t.textTheme.bodySmall?.copyWith(
                      color: bekleyen.contains(e.key) ? r.yerel : t.colorScheme.onSurfaceVariant,
                      fontWeight: bekleyen.contains(e.key) ? FontWeight.w600 : null,
                    ),
                  ),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(
                  '${e.value}',
                  style: t.textTheme.titleLarge?.copyWith(fontFeatures: rakamlar, color: e.value == 0 ? r.red : null),
                ),
                Text('stokta', style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
              ]),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: t.colorScheme.onSurfaceVariant),
            ]),
          ),
        );

    final cizgi = Divider(height: 1, indent: 76, color: t.colorScheme.outlineVariant);
    return kaydirilabilir
        ? ListView.separated(
            itemCount: ogeler.length,
            separatorBuilder: (_, _) => cizgi,
            itemBuilder: (_, i) => satir(ogeler[i]),
          )
        : Column(children: [
            for (var i = 0; i < ogeler.length; i++) ...[if (i > 0) cizgi, satir(ogeler[i])],
          ]);
  }
}

/// Hareketler: önce cihazda bekleyenler (en yenisi üstte), sonra sunucu kaydı (toplam
/// sıranın sonundan başa). Sağdaki tik işlemin nerede olduğunu gösterir.
class HareketListesi extends StatelessWidget {
  const HareketListesi(this.d, {super.key});

  final TabletDenetleyici d;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final b = Bicim(d.bas!);
    final c = d.cihaz!;
    final bilinenIdler = {for (final k in c.bilinenKayit) k.islem.islemId};
    final satirlar = <(Islem, String, String?)>[
      for (final i in c.bekleyen.reversed)
        if (!bilinenIdler.contains(i.islemId)) (i, IslemDurumu.yerel, null),
      for (final k in c.bilinenKayit.reversed) (k.islem, k.sonuc.durum, k.sonuc.kod),
    ];

    if (satirlar.isEmpty) {
      return Center(
        child: Text('Henüz işlem yok.', style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
      );
    }

    return ListView.separated(
      itemCount: satirlar.length,
      separatorBuilder: (_, _) => Divider(height: 1, indent: 62, color: t.colorScheme.outlineVariant),
      itemBuilder: (context, n) {
        final (i, durum, kod) = satirlar[n];
        final zaman = d.kayitZamanlari[i.islemId];
        final baskaCihaz = i.cihaz != c.id;
        final konum = durum == IslemDurumu.yerel && d.senkronSurerken ? Konum.gonderiliyor : durumdanKonum(durum);
        final anahtar = i.ekipman ?? i.malzeme ?? i.islemId;
        final ikon = i.ekipman != null
            ? ekipmanIkonu(i.ekipman!, b.ekipman(i.ekipman))
            : malzemeIkonu(anahtar, b.malzeme(i.malzeme));
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
          child: Row(children: [
            Gorsel(ikon: ikon, ton: tonSec(anahtar), boyut: 48, yaricap: 12),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.islemOzeti(i), maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.titleSmall),
                const SizedBox(height: 1),
                Text(
                  [
                    i.islemId,
                    'saat ${i.saat}',
                    if (baskaCihaz) '${i.cihaz} tableti',
                    if (zaman != null) gecenSure(zaman),
                    ?kod,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.textTheme.bodySmall?.copyWith(
                    color: kod != null ? Renkler.of(context).red : t.colorScheme.onSurfaceVariant,
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 8),
            DurumTiki(konum),
          ]),
        );
      },
    );
  }
}

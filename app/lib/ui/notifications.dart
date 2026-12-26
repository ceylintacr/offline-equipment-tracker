import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'format.dart';
import 'ticket.dart';
import 'symbols.dart';
import 'theme.dart';

/// Hata kodu ve Türkçe açıklaması.
class HataKutusu extends StatelessWidget {
  const HataKutusu(this.kod, {super.key, this.ek});

  final String kod;
  final String? ek;

  @override
  Widget build(BuildContext context) {
    final r = Renkler.of(context);
    final t = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: r.redZemin, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.error_outline, color: r.red),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Kod.aciklama(kod), style: t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: r.red)),
            const SizedBox(height: 2),
            Text(ek == null ? kod : '$kod · $ek', style: t.textTheme.labelSmall?.copyWith(color: r.red, letterSpacing: 0.4)),
          ]),
        ),
      ]),
    );
  }
}

/// Ana ekrandaki bildirim alanı: son işlem, son senkron ve geri alınan işlemler.
class Bildirimler extends StatelessWidget {
  const Bildirimler(this.d, {super.key, this.kompakt = false});

  final TabletDenetleyici d;

  /// Dar ekranda geri alma uyarısının yanında yalnızca en yeni bildirim gösterilir.
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    final b = Bicim(d.bas!);
    final s = d.sonSenkron;
    final islem = d.sonIslem;
    final geriAlinan = s?.rapor?.geriAlinanlar ?? const [];
    final islemDahaYeni = islem != null && (s == null || d.sonIslemZamani!.isAfter(s.zaman));
    final kartlar = <Widget>[
      if (d.kapanmaSimule) const _KapanmaUyarisi(),
      if (geriAlinan.isNotEmpty) _GeriAlinanKarti(d, b, geriAlinan),
      if (s != null && !(kompakt && islemDahaYeni)) _SenkronKarti(d, b, s),
      if (islem != null && !(kompakt && !islemDahaYeni)) _SonIslemKarti(d, b, islem),
    ];
    if (kartlar.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final k in kartlar) Padding(padding: const EdgeInsets.only(bottom: 8), child: k),
    ]);
  }
}

class _Kart extends StatelessWidget {
  const _Kart({
    required this.ikon,
    required this.renk,
    required this.zemin,
    required this.baslik,
    this.alt,
    this.govde,
    this.kapat,
  });

  final IconData ikon;
  final Color renk, zemin;
  final String baslik;
  final String? alt;
  final Widget? govde;
  final VoidCallback? kapat;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: t.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.colorScheme.outlineVariant),
        boxShadow: golge(context),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: zemin, shape: BoxShape.circle),
          child: Icon(ikon, color: renk, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(baslik, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            if (alt != null) ...[
              const SizedBox(height: 2),
              Text(alt!, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            ],
            if (govde != null) ...[const SizedBox(height: 4), govde!],
          ]),
        ),
        if (kapat != null)
          IconButton(
            onPressed: kapat,
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
            tooltip: 'Kapat',
          ),
      ]),
    );
  }
}

class _SonIslemKarti extends StatelessWidget {
  const _SonIslemKarti(this.d, this.b, this.g);

  final TabletDenetleyici d;
  final Bicim b;
  final IslemGeriBildirimi g;

  @override
  Widget build(BuildContext context) {
    final r = Renkler.of(context);
    void kapat() => d.bildirimleriKapat(islem: true);
    if (!g.basarili) {
      return _Kart(
        ikon: Icons.error_outline,
        renk: r.red,
        zemin: r.redZemin,
        baslik: 'Kaydedilmedi: ${Kod.aciklama(g.kod!)}',
        alt: g.kod,
        kapat: kapat,
      );
    }
    final i = g.islem!;
    // Kartın rengi ve izi işlemin nerede olduğunu gösterir: cihazda, yolda, sunucuda, reddedildi.
    final (konum, kod) = islemKonumu(d, i.islemId);
    if (i.tur == Tur.odunc || i.tur == Tur.iade) {
      return Bilet(islem: i, bicim: b, konum: konum, kod: kod, kapat: kapat);
    }
    return _Kart(
      ikon: konum.ikon,
      renk: konum.renk(context),
      zemin: konum.zemin(context),
      baslik: b.islemOzeti(i),
      alt: '${i.islemId} · saat ${i.saat}',
      govde: Padding(padding: const EdgeInsets.only(top: 4, right: 8), child: IzCubugu(konum, kod: kod)),
      kapat: kapat,
    );
  }
}

class _SenkronKarti extends StatelessWidget {
  const _SenkronKarti(this.d, this.b, this.s);

  final TabletDenetleyici d;
  final Bicim b;
  final SenkronGeriBildirimi s;

  @override
  Widget build(BuildContext context) {
    final r = Renkler.of(context);
    final t = Theme.of(context);
    void kapat() => d.bildirimleriKapat(senkron: true);
    final onEk = s.otomatik ? 'Otomatik senkron' : 'Senkron';

    final rapor = s.rapor;
    if (rapor == null) {
      final agHatasi = s.kod == Kod.baglantiYok || s.kod == Kod.yanitKaybi;
      final kalan = s.sonrakiDeneme == 0 ? 0 : s.sonrakiDeneme - TabletDenetleyici.simZaman;
      return _Kart(
        ikon: agHatasi ? Icons.cloud_off_outlined : Icons.pause_circle_outline,
        renk: r.yerel,
        zemin: r.yerelZemin,
        baslik: '$onEk yapılamadı: ${Kod.aciklama(s.kod!)}',
        alt: [
          s.kod!,
          if (agHatasi) 'hata ${d.cihaz!.hataSayisi}',
          if (kalan > 0) 'otomatik yeniden denenecek',
          'işlemler cihazda güvende',
        ].join(' · '),
        kapat: kapat,
      );
    }

    final reddedilen = rapor.reddedilenler;
    return _Kart(
      ikon: Icons.cloud_done_outlined,
      renk: r.kabul,
      zemin: r.kabulZemin,
      baslik: '$onEk tamamlandı · ${gecenSure(s.zaman)}',
      kapat: kapat,
      govde: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 16, runSpacing: 4, children: [
          _Sayi('Gönderilen', rapor.gonderilen),
          if (rapor.tekrar > 0) _Sayi('Tekrar', rapor.tekrar),
          _Sayi('Alınan', rapor.alinan),
          _Sayi('Bekleyen', rapor.kalan),
        ]),
        for (final k in reddedilen) ...[
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: 'Sunucuda reddedildi: ', style: TextStyle(color: r.red, fontWeight: FontWeight.w600)),
              TextSpan(text: '${b.islemOzeti(k.islem)} · ${k.sonuc.kod}'),
            ]),
            style: t.textTheme.bodySmall,
          ),
        ],
      ]),
    );
  }
}

class _Sayi extends StatelessWidget {
  const _Sayi(this.ad, this.deger);

  final String ad;
  final int deger;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: '$deger ',
          style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontFeatures: rakamlar),
        ),
        TextSpan(text: ad, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

class _GeriAlinanKarti extends StatelessWidget {
  const _GeriAlinanKarti(this.d, this.b, this.liste);

  final TabletDenetleyici d;
  final Bicim b;
  final List<KayitliIslem> liste;

  @override
  Widget build(BuildContext context) {
    final r = Renkler.of(context);
    final t = Theme.of(context);
    return _Kart(
      ikon: Icons.undo,
      renk: r.red,
      zemin: r.redZemin,
      baslik: liste.length == 1 ? 'Bir işlem geri alındı' : '${liste.length} işlem geri alındı',
      alt: 'Sırada önce gelen bir işlem yüzünden reddedildi.',
      kapat: () => d.bildirimleriKapat(senkron: true),
      govde: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final k in liste)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '${k.islem.islemId}  ', style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: '${b.islemOzeti(k.islem)}\n'),
                TextSpan(
                  text: '${k.sonuc.kod}: ${Kod.aciklama(k.sonuc.kod!)}',
                  style: TextStyle(color: r.red, fontWeight: FontWeight.w600),
                ),
              ]),
              style: t.textTheme.bodySmall,
            ),
          ),
      ]),
    );
  }
}

class _KapanmaUyarisi extends StatelessWidget {
  const _KapanmaUyarisi();

  @override
  Widget build(BuildContext context) {
    final r = Renkler.of(context);
    return _Kart(
      ikon: Icons.power_settings_new,
      renk: r.demo,
      zemin: r.demoZemin,
      baslik: 'Kapanma testi açık',
      alt: 'Sonraki işlem kaydedilirken uygulama kapanacak.',
    );
  }
}

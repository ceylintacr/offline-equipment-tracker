import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'format.dart';
import 'symbols.dart';
import 'lists.dart';
import 'theme.dart';

/// Hareketler bölümü: düz liste ya da cihaz şeritli zaman çizgisi.
class HareketPaneli extends StatefulWidget {
  const HareketPaneli(this.d, {super.key, this.ilkGorunum = 0});

  final TabletDenetleyici d;

  /// 0: liste, 1: zaman çizgisi.
  final int ilkGorunum;

  @override
  State<HareketPaneli> createState() => _HareketPaneliState();
}

class _HareketPaneliState extends State<HareketPaneli> {
  late int _gorunum = widget.ilkGorunum;

  @override
  Widget build(BuildContext context) {
    final secici = SegmentedButton<int>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: const [
        ButtonSegment(value: 0, icon: Icon(Icons.view_list_outlined, size: 18), label: Text('Liste')),
        ButtonSegment(value: 1, icon: Icon(Icons.timeline, size: 18), label: Text('Zaman çizgisi')),
      ],
      selected: {_gorunum},
      onSelectionChanged: (s) => setState(() => _gorunum = s.first),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (_, k) => k.maxWidth >= 640
              ? Row(
                  children: [
                    secici,
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Align(alignment: Alignment.centerRight, child: TikAciklamasi()),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    secici,
                    const SizedBox(height: 6),
                    const Center(child: TikAciklamasi()),
                  ],
                ),
        ),
        const SizedBox(height: 8),
        Expanded(child: _gorunum == 0 ? HareketListesi(widget.d) : ZamanCizgisi(widget.d)),
      ],
    );
  }
}

/// Toplam sıranın görsel hali. Her cihaz bir şerit, her işlem bir nokta; noktalar
/// soldan sağa (saat, cihaz no) sırasıyla dizilir. Başka bir cihazın daha küçük saatli
/// işlemi geldiğinde noktalar sağa kayar ve geri alınan işlem kırmızıya döner.
///
/// Veri yalnızca modülden okunur: yerel görünüm = bilinen kayıt ∪ bekleyen.
class ZamanCizgisi extends StatefulWidget {
  const ZamanCizgisi(this.d, {super.key});

  final TabletDenetleyici d;

  @override
  State<ZamanCizgisi> createState() => _ZamanCizgisiState();
}

class _ZamanCizgisiState extends State<ZamanCizgisi> {
  static const _sutun = 46.0;
  static const _serit = 56.0;
  static const _nokta = 28.0;
  static const _ust = 22.0;
  static const _etiket = 70.0;
  static const _bosluk = 14.0;

  String? _secili;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    final d = widget.d;
    final c = d.cihaz!;
    final bas = d.bas!;
    final b = Bicim(bas);

    final gorunum = c.yerelGorunum();
    final sira = gorunum.sirali;
    final sunucu = {for (final k in c.bilinenKayit) k.islem.islemId: k.sonuc};
    final geriAlinan = {for (final k in d.sonSenkron?.rapor?.geriAlinanlar ?? const <KayitliIslem>[]) k.islem.islemId};

    // Şeritler: başlangıç dosyasındaki cihazlar numara sırasıyla; dosyada olmayan bir
    // cihazın işlemi gelirse sona eklenir.
    final seritler = bas.cihazlar.values.toList()..sort((x, y) => x.no.compareTo(y.no));
    final adlar = [for (final s in seritler) s.id];
    for (final i in sira) {
      if (!adlar.contains(i.cihaz)) adlar.add(i.cihaz);
    }

    if (sira.isEmpty) {
      return Card(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Henüz işlem yok. İlk işlem burada bir nokta olarak görünecek.',
              textAlign: TextAlign.center,
              style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      );
    }

    final genislik = _bosluk * 2 + sira.length * _sutun;
    final yukseklik = _ust + adlar.length * _serit;
    final secili = sira.where((i) => i.islemId == _secili).firstOrNull;

    Konum konumu(Islem i) {
      final s = sunucu[i.islemId];
      if (s == null) return d.senkronSurerken ? Konum.gonderiliyor : Konum.cihazda;
      return s.kabulMu ? Konum.sunucuda : Konum.reddedildi;
    }

    Widget tuval(double enAz) => SizedBox(
      width: genislik < enAz ? enAz : genislik,
      height: yukseklik,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Sıra numaraları ve dikey kılavuz çizgileri
          for (var n = 0; n < sira.length; n++) ...[
            Positioned(
              left: _bosluk + n * _sutun,
              width: _sutun,
              top: 0,
              child: Text(
                '${n + 1}',
                textAlign: TextAlign.center,
                style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.outline, fontFeatures: rakamlar),
              ),
            ),
            Positioned(
              left: _bosluk + n * _sutun + _sutun / 2,
              top: _ust - 4,
              bottom: 0,
              width: 1,
              child: ColoredBox(color: t.colorScheme.outlineVariant.withValues(alpha: 0.4)),
            ),
          ],
          // Şerit çizgileri
          for (var s = 0; s < adlar.length; s++)
            Positioned(
              left: 0,
              right: 0,
              top: _ust + s * _serit + _serit / 2,
              height: 1.5,
              child: ColoredBox(
                color: adlar[s] == c.id ? t.colorScheme.primary.withValues(alpha: 0.35) : t.colorScheme.outlineVariant,
              ),
            ),
          // İşlemler: anahtar işlem kimliği olduğu için sıra değişince nokta kayarak yer değiştirir.
          for (var n = 0; n < sira.length; n++)
            AnimatedPositioned(
              key: ValueKey(sira[n].islemId),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutBack,
              left: _bosluk + n * _sutun + (_sutun - _nokta) / 2,
              top: _ust + adlar.indexOf(sira[n].cihaz) * _serit + (_serit - _nokta) / 2,
              child: _Nokta(
                islem: sira[n],
                konum: konumu(sira[n]),
                geriAlindi: geriAlinan.contains(sira[n].islemId),
                secili: sira[n].islemId == _secili,
                boyut: _nokta,
                dokunuldu: () => setState(() => _secili = _secili == sira[n].islemId ? null : sira[n].islemId),
              ),
            ),
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sabit şerit adları
              SizedBox(
                width: _etiket,
                height: yukseklik,
                child: Stack(
                  children: [
                    for (var s = 0; s < adlar.length; s++)
                      Positioned(
                        left: 10,
                        right: 4,
                        top: _ust + s * _serit,
                        height: _serit,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _SeritAdi(adlar[s], no: bas.cihazNo(adlar[s]), buCihaz: adlar[s] == c.id),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, k) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true, // en yeni işlemler görünür başlasın
                    child: tuval(k.maxWidth),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: Row(
              children: [
                Icon(Icons.east, size: 14, color: t.colorScheme.outline),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Toplam sıra: önce saat, eşitse cihaz no. Noktadaki sayı işlemin saatidir.',
                    style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (simdiki, onceki) => Stack(alignment: Alignment.topLeft, children: [...onceki, ?simdiki]),
              child: secili == null
                  ? Text(
                      geriAlinan.isEmpty
                          ? 'Ayrıntı için bir noktaya dokunun.'
                          : 'Kırmızı damgalı noktalar son senkronda geri alındı.',
                      key: const ValueKey('ipucu'),
                      style: t.textTheme.bodySmall?.copyWith(
                        color: geriAlinan.isEmpty ? t.colorScheme.onSurfaceVariant : r.red,
                      ),
                    )
                  : _Ayrinti(
                      key: ValueKey(secili.islemId),
                      islem: secili,
                      bicim: b,
                      sira: sira.indexOf(secili) + 1,
                      konum: konumu(secili),
                      kod: sunucu[secili.islemId]?.kod,
                      yerelKod: sunucu.containsKey(secili.islemId) ? null : gorunum.sonuclar[secili.islemId]?.kod,
                      geriAlindi: geriAlinan.contains(secili.islemId),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeritAdi extends StatelessWidget {
  const _SeritAdi(this.ad, {required this.no, required this.buCihaz});

  final String ad;
  final int no;
  final bool buCihaz;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: buCihaz ? t.colorScheme.primary : t.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            ad,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: buCihaz ? t.colorScheme.onPrimary : t.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Text('no $no', style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant, fontSize: 10)),
      ],
    );
  }
}

/// Bir işlem noktası. Dolu: sunucuda (yeşil) ya da reddedildi (kırmızı). Boş halka: cihazda
/// bekliyor. İçindeki sayı Lamport saatidir.
class _Nokta extends StatelessWidget {
  const _Nokta({
    required this.islem,
    required this.konum,
    required this.geriAlindi,
    required this.secili,
    required this.boyut,
    required this.dokunuldu,
  });

  final Islem islem;
  final Konum konum;
  final bool geriAlindi, secili;
  final double boyut;
  final VoidCallback dokunuldu;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final renk = konum.renk(context);
    final dolu = konum == Konum.sunucuda || konum == Konum.reddedildi;
    return Tooltip(
      message: '${islem.islemId} · ${Bicim.turAdi(islem.tur)} · saat ${islem.saat} · ${konum.ad}',
      child: GestureDetector(
        onTap: dokunuldu,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: boyut,
              height: boyut,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dolu ? renk : t.colorScheme.surface,
                border: Border.all(
                  color: secili ? t.colorScheme.onSurface : renk,
                  width: secili ? 3 : (dolu ? 0 : 2),
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
              ),
              child: Text(
                '${islem.saat}',
                style: t.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: rakamlar,
                  color: dolu ? konum.zemin(context) : renk,
                ),
              ),
            ),
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                decoration: BoxDecoration(color: t.colorScheme.surface, shape: BoxShape.circle),
                child: Icon(Bicim.turIkonu(islem.tur), size: 12, color: t.colorScheme.onSurfaceVariant),
              ),
            ),
            if (geriAlindi)
              Positioned(
                bottom: -13,
                child: Transform.rotate(
                  angle: -0.12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: t.colorScheme.surface,
                      border: Border.all(color: renk, width: 1.2),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      'GERİ ALINDI',
                      style: TextStyle(color: renk, fontSize: 7.5, fontWeight: FontWeight.w900, letterSpacing: 0.4),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Seçilen noktanın ayrıntısı: ne olduğu, toplam sıradaki yeri ve sonucu.
class _Ayrinti extends StatelessWidget {
  const _Ayrinti({
    super.key,
    required this.islem,
    required this.bicim,
    required this.sira,
    required this.konum,
    required this.kod,
    required this.yerelKod,
    required this.geriAlindi,
  });

  final Islem islem;
  final Bicim bicim;
  final int sira;
  final Konum konum;
  final String? kod;
  final String? yerelKod;
  final bool geriAlindi;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final renk = konum.renk(context);
    final aciklama = switch (konum) {
      Konum.reddedildi => '${geriAlindi ? 'Geri alındı' : 'Reddedildi'}: ${Kod.aciklama(kod!)} ($kod)',
      Konum.sunucuda => 'Sunucuda kabul edildi.',
      _ when yerelKod != null =>
        'Cihazda bekliyor. Yeni bilgiye göre sunucuda reddedilecek: ${Kod.aciklama(yerelKod!)} ($yerelKod)',
      _ => 'Cihazda bekliyor; senkronda sunucuya gidecek.',
    };
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: konum.zemin(context), borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Bicim.turIkonu(islem.tur), color: renk, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bicim.islemOzeti(islem), style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  '${islem.islemId} · ${islem.cihaz} tableti · saat ${islem.saat} · sırada $sira.',
                  style: t.textTheme.bodySmall?.copyWith(fontFeatures: rakamlar),
                ),
                const SizedBox(height: 2),
                Text(
                  aciklama,
                  style: t.textTheme.bodySmall?.copyWith(color: renk, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          DurumTiki(konum),
        ],
      ),
    );
  }
}

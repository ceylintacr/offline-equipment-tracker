import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'format.dart';
import 'notifications.dart';
import 'visuals.dart';
import 'qr_scanner.dart';
import 'theme.dart';

/// Ödünç ve iade akışı: QR okut → ekipman tanınır → boştaysa kişiyi seç (ödünç),
/// birindeyse "İade al". Ödünç 2, iade 2 dokunuştur.
Future<void> qrAkisiniAc(BuildContext context, TabletDenetleyici d) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => FractionallySizedBox(heightFactor: 0.92, child: QrAkisi(d)),
    );

class QrAkisi extends StatefulWidget {
  const QrAkisi(this.d, {super.key});

  final TabletDenetleyici d;

  @override
  State<QrAkisi> createState() => _QrAkisiState();
}

class _QrAkisiState extends State<QrAkisi> {
  final _elle = TextEditingController();

  // Okuma aşaması
  String? _okumaHatasi;
  String? _hataliMetin;

  // Eylem aşaması
  String? _qr;
  String? _ekipman;
  String _tur = Tur.odunc;
  String? _islemHatasi;
  bool _bekliyor = false;

  TabletDenetleyici get d => widget.d;

  /// QR metnini modüldeki kuralla çözer.
  void _oku(String metin) {
    metin = metin.trim();
    if (metin.isEmpty) return;
    final e = qrCoz(metin);
    final kod = e == null ? Kod.qrGecersiz : (d.bas!.ekipmanlar.containsKey(e) ? null : Kod.bulunamadi);
    if (kod != null) {
      setState(() {
        _okumaHatasi = kod;
        _hataliMetin = metin;
      });
      return;
    }
    final sahip = d.cihaz!.yerelGorunum().envanter.ekipmanlar[e];
    setState(() {
      _qr = metin;
      _ekipman = e;
      // Anlamlı varsayılan: boştaysa ödünç, birindeyse iade.
      _tur = sahip == null ? Tur.odunc : Tur.iade;
      _islemHatasi = null;
      _okumaHatasi = null;
      _elle.clear();
    });
  }

  Future<void> _gonder({String? kullanici}) async {
    setState(() {
      _bekliyor = true;
      _islemHatasi = null;
    });
    final g = await d.islemYap({'tur': _tur, 'qr': _qr, 'kullanici': ?kullanici});
    if (!mounted) return;
    if (g.basarili) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _islemHatasi = g.kod;
        _bekliyor = false;
      });
    }
  }

  void _geri() => setState(() {
        _qr = null;
        _ekipman = null;
        _islemHatasi = null;
      });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: _ekipman == null ? _okuma(context) : _eylem(context),
      ),
    );
  }

  // ------------------------------------------------------------------ Okuma

  Widget _okuma(BuildContext context) {
    final t = Theme.of(context);
    final demoKodlari = [
      for (final id in d.bas!.ekipmanlar.keys) qrUret(id),
      if (d.bas!.ekipmanlar.isNotEmpty) hataliQr(d.bas!.ekipmanlar.keys.first),
    ];
    return Padding(
      key: const ValueKey('okuma'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Ekipmanın QR kodunu okutun', style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        if (kameraVar)
          Expanded(child: KameraGorunumu(okundu: _oku))
        else
          Container(
            decoration: BoxDecoration(
              color: t.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(Icons.no_photography_outlined, color: t.colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(child: Text('Bu cihazda kamera yok. QR metnini girin ya da bir demo kodu seçin.',
                  style: t.textTheme.bodyMedium)),
            ]),
          ),
        const SizedBox(height: 12),
        if (_okumaHatasi != null) ...[
          HataKutusu(_okumaHatasi!, ek: _hataliMetin),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _elle,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: 'QR metnini elle girin',
            hintText: 'EKP-E1-18',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => _oku(_elle.text)),
          ),
          onSubmitted: _oku,
        ),
        const SizedBox(height: 10),
        Text('Demo kodları', style: t.textTheme.labelMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final k in demoKodlari)
            ActionChip(
              label: Text(k, style: const TextStyle(fontFeatures: rakamlar)),
              visualDensity: VisualDensity.compact,
              onPressed: () => _oku(k),
            ),
        ]),
        if (!kameraVar) const Spacer(),
      ]),
    );
  }

  // ------------------------------------------------------------------ Eylem

  Widget _eylem(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    final b = Bicim(d.bas!);
    final envanter = d.cihaz!.yerelGorunum().envanter;
    final sahip = envanter.ekipmanlar[_ekipman];
    final bekliyor = d.cihaz!.bekleyen.any((i) => i.ekipman == _ekipman);

    return Padding(
      key: const ValueKey('eylem'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Ekipman kartı
        Row(children: [
          Gorsel(ikon: ekipmanIkonu(_ekipman!, b.ekipman(_ekipman)), ton: tonSec(_ekipman!), boyut: 72),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b.ekipman(_ekipman), style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Row(children: [
                Text('$_ekipman · ', style: t.textTheme.bodySmall),
                Flexible(
                  child: Text(
                    sahip == null ? 'Boşta' : '${b.kullanici(sahip)} elinde',
                    style: t.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: sahip == null ? r.kabul : t.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (bekliyor) ...[
                  const SizedBox(width: 6),
                  Tooltip(
                    message: 'Bu ekipmanın gönderilmeyi bekleyen işlemi var',
                    child: Icon(Icons.cloud_upload_outlined, size: 15, color: r.yerel),
                  ),
                ],
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: Tur.odunc, label: Text('Ödünç ver'), icon: Icon(Icons.north_east)),
            ButtonSegment(value: Tur.iade, label: Text('İade al'), icon: Icon(Icons.south_west)),
          ],
          selected: {_tur},
          onSelectionChanged: (s) => setState(() {
            _tur = s.first;
            _islemHatasi = null;
          }),
        ),
        const SizedBox(height: 12),
        if (_islemHatasi != null) ...[HataKutusu(_islemHatasi!), const SizedBox(height: 12)],
        Expanded(child: _tur == Tur.odunc ? _kisiListesi(context, b, envanter) : _iade(context, b, sahip)),
        TextButton.icon(
          onPressed: _bekliyor ? null : _geri,
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Başka kod okut'),
        ),
      ]),
    );
  }

  Widget _kisiListesi(BuildContext context, Bicim b, Envanter envanter) {
    final t = Theme.of(context);
    final kullanicilar = d.bas!.kullanicilar.values.toList()
      ..sort((x, y) {
        // En son seçilenler başta, diğerleri dosyadaki sırayla.
        int sira(Kullanici k) {
          final i = d.sonKullanicilar.indexOf(k.id);
          return i < 0 ? 1 << 20 : i;
        }

        return sira(x).compareTo(sira(y));
      });
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Kime ödünç veriliyor?', style: t.textTheme.titleSmall),
      const SizedBox(height: 8),
      Expanded(
        child: GridView(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 112,
            mainAxisExtent: 132,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          children: [
            for (final k in kullanicilar)
              _KisiKutusu(
                kullanici: k,
                rol: b.rol(k.rol),
                elinde: envanter.elindekiSayisi(k.id),
                sinir: d.bas!.rolLimiti(k.rol),
                sonSecilen: d.sonKullanicilar.isNotEmpty && d.sonKullanicilar.first == k.id,
                etkin: !_bekliyor,
                secildi: () => _gonder(kullanici: k.id),
              ),
          ],
        ),
      ),
    ]);
  }

  Widget _iade(BuildContext context, Bicim b, String? sahip) {
    final t = Theme.of(context);
    return Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        sahip == null ? 'Ekipman cihazın bildiği kadarıyla boşta.' : '${b.kullanici(sahip)} teslim ediyor.',
        textAlign: TextAlign.center,
        style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
        onPressed: _bekliyor ? null : () => _gonder(),
        icon: const Icon(Icons.south_west),
        label: const Text('İade al'),
      ),
      const SizedBox(height: 8),
    ]);
  }
}

/// Paylaşım ekranlarındaki kişi ızgarası gibi: baş harfli avatar, ad, rol ve elindeki/sınır.
/// Sınırı dolmuş kişi soluk ve kırmızı halkalı görünür; seçilirse modül LIMIT_ASIMI verir.
class _KisiKutusu extends StatelessWidget {
  const _KisiKutusu({
    required this.kullanici,
    required this.rol,
    required this.elinde,
    required this.sinir,
    required this.sonSecilen,
    required this.etkin,
    required this.secildi,
  });

  final Kullanici kullanici;
  final String rol;
  final int elinde, sinir;
  final bool sonSecilen, etkin;
  final VoidCallback secildi;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    final s = t.colorScheme;
    final dolu = elinde >= sinir;
    final renkler = [
      (s.primaryContainer, s.onPrimaryContainer),
      (s.secondaryContainer, s.onSecondaryContainer),
      (s.tertiaryContainer, s.onTertiaryContainer),
    ];
    final (zemin, on) = renkler[kullanici.id.codeUnits.fold(0, (a, c) => a + c) % renkler.length];

    return Opacity(
      opacity: dolu ? 0.55 : 1,
      child: Material(
        color: s.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: sonSecilen ? s.primary : s.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: etkin ? secildi : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
            child: Column(children: [
              Stack(clipBehavior: Clip.none, children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: dolu ? r.red : Colors.transparent, width: 2),
                  ),
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: zemin,
                    child: Text(basHarfler(kullanici.ad),
                        style: TextStyle(color: on, fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
                Positioned(
                  right: -6,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: dolu ? r.red : s.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: dolu ? r.red : s.outlineVariant),
                    ),
                    child: Text(
                      '$elinde/$sinir',
                      style: t.textTheme.labelSmall?.copyWith(
                        fontFeatures: rakamlar,
                        fontWeight: FontWeight.w700,
                        color: dolu ? r.redZemin : s.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                kullanici.ad,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: t.textTheme.labelLarge?.copyWith(height: 1.15),
              ),
              const Spacer(),
              Text(
                dolu ? 'sınırda' : rol,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textTheme.labelSmall?.copyWith(color: dolu ? r.red : s.onSurfaceVariant),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Demo için kontrol hanesi bilerek yanlış yazılmış QR metni.
String hataliQr(String ekipmanId) {
  final dogru = int.parse(kontrolHanesi(ekipmanId));
  final yanlis = (dogru + 73) % 100;
  return 'EKP-$ekipmanId-${yanlis.toString().padLeft(2, '0')}';
}

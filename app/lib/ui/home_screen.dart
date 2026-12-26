import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'notifications.dart';
import 'test_panel.dart';
import 'status_bar.dart';
import 'lists.dart';
import 'qr_flow.dart';
import 'qr_cards.dart';
import 'theme.dart';
import 'timeline.dart';

/// Tek ana ekran. Telefonda: üstte QR arama hapı, ortada seçili bölüm, altta gezinme
/// çubuğu. Tablette: solda ekipman kartları ve malzemeler, sağda bildirimler ve hareketler.
class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key, required this.denetleyici});

  final TabletDenetleyici denetleyici;

  static const genisEsik = 720.0;

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  int _bolum = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.denetleyici;
    return LayoutBuilder(
      builder: (context, k) => k.maxWidth >= AnaEkran.genisEsik
          ? _Genis(d)
          : _Dar(d, bolum: _bolum, bolumSec: (i) => setState(() => _bolum = i)),
    );
  }
}

/// Arama çubuğu biçiminde QR düğmesi: en sık yapılan iş (ödünç/iade) tek dokunuşla başlar.
class _AramaHapi extends StatelessWidget {
  const _AramaHapi(this.d);

  final TabletDenetleyici d;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = d.cihaz!;
    return Container(
      decoration: BoxDecoration(
        color: t.colorScheme.surface,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: t.colorScheme.outlineVariant),
        boxShadow: golge(context),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(40),
          onTap: () => qrAkisiniAc(context, d),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: vurgu, shape: BoxShape.circle),
                child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('QR okut', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text(
                    'Ödünç ver veya iade al · ${c.id}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Arama hapının yanındaki yuvarlak düğmeler: QR kodları ve deneme paneli.
class _YuvarlakDugmeler extends StatelessWidget {
  const _YuvarlakDugmeler(this.d);

  final TabletDenetleyici d;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    final demoAcik = d.agElle != null || d.pilElle != null || d.yanitKaybiSimule || d.kapanmaSimule;
    Widget dugme({required String ipucu, required Widget ikon, required VoidCallback basildi, Color? kenar}) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            tooltip: ipucu,
            onPressed: basildi,
            style: IconButton.styleFrom(
              fixedSize: const Size(48, 48),
              side: BorderSide(color: kenar ?? t.colorScheme.outlineVariant),
              backgroundColor: t.colorScheme.surface,
            ),
            icon: ikon,
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      dugme(
        ipucu: 'QR kodları',
        ikon: const Icon(Icons.qr_code_2),
        basildi: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => QrKartlariEkrani(d))),
      ),
      dugme(
        ipucu: 'Deneme paneli',
        kenar: demoAcik ? r.demo : null,
        ikon: Badge(
          isLabelVisible: demoAcik,
          backgroundColor: r.demo,
          smallSize: 8,
          child: Icon(Icons.science_outlined, color: demoAcik ? r.demo : null),
        ),
        basildi: () => denemePaneliniAc(context, d),
      ),
    ]);
  }
}

/// Bildirimler çok uzarsa ekranı itmesin diye yüksekliği sınırlanır.
class _BildirimAlani extends StatelessWidget {
  const _BildirimAlani(this.d, this.oran, {this.kompakt = false});

  final TabletDenetleyici d;
  final double oran;
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * oran),
      child: ClipRect(
        clipper: const _AltKenar(),
        child: SingleChildScrollView(
          clipBehavior: Clip.none,
          child: Bildirimler(d, kompakt: kompakt),
        ),
      ),
    );
  }
}

/// Kartların gölgesi yanlara taşabilir, ama kaydırılan kartlar alttaki başlığın üstüne binmez.
class _AltKenar extends CustomClipper<Rect> {
  const _AltKenar();

  @override
  Rect getClip(Size s) => Rect.fromLTRB(-24, -24, s.width + 24, s.height);

  @override
  bool shouldReclip(_AltKenar eski) => false;
}

class _Dar extends StatelessWidget {
  const _Dar(this.d, {required this.bolum, required this.bolumSec});

  final TabletDenetleyici d;
  final int bolum;
  final ValueChanged<int> bolumSec;

  @override
  Widget build(BuildContext context) {
    final bekleyen = d.cihaz!.bekleyen.length;
    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [Expanded(child: _AramaHapi(d)), _YuvarlakDugmeler(d)]),
          ),
          DurumCubugu(d),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _BildirimAlani(d, 0.3, kompakt: true),
                Expanded(
                  child: switch (bolum) {
                    0 => EkipmanListesi(d),
                    1 => MalzemeListesi(d),
                    _ => Padding(padding: const EdgeInsets.only(bottom: 12), child: HareketPaneli(d)),
                  },
                ),
              ]),
            ),
          ),
        ]),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: bolum,
          onDestinationSelected: bolumSec,
          destinations: [
            const NavigationDestination(icon: Icon(Icons.devices_other_outlined), label: 'Ekipman'),
            const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Malzeme'),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: bekleyen > 0,
                label: Text('$bekleyen'),
                backgroundColor: Renkler.of(context).yerel,
                child: const Icon(Icons.receipt_long_outlined),
              ),
              label: 'Hareketler',
            ),
          ],
        ),
      ),
    );
  }
}

class _Genis extends StatelessWidget {
  const _Genis(this.d);

  final TabletDenetleyici d;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = d.cihaz!;
    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.id, style: t.textTheme.labelLarge?.copyWith(color: vurgu, fontWeight: FontWeight.w800)),
                  Text(c.tanim.ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.titleLarge),
                ]),
              ),
              const SizedBox(width: 16),
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: _AramaHapi(d)),
              _YuvarlakDugmeler(d),
            ]),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: DurumCubugu(d)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  flex: 11,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Baslik('Ekipmanlar'),
                    Expanded(child: EkipmanListesi(d)),
                    const Baslik('Sarf malzemeleri'),
                    MalzemeListesi(d, kaydirilabilir: false),
                  ]),
                ),
                const SizedBox(width: 28),
                Expanded(
                  flex: 9,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _BildirimAlani(d, 0.4),
                    const Baslik('Hareketler'),
                    Expanded(child: HareketPaneli(d)),
                  ]),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'theme.dart';

/// Demo için deneme paneli. Girilen değerler işletim sisteminden okunanların yerine geçer.
Future<void> denemePaneliniAc(BuildContext context, TabletDenetleyici d) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => DenemePaneli(d),
    );

class DenemePaneli extends StatelessWidget {
  const DenemePaneli(this.d, {super.key});

  final TabletDenetleyici d;

  static const _sistem = 'SISTEM';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final t = Theme.of(context);
        final r = Renkler.of(context);
        final c = d.cihaz!;
        final a = d.bas!.ayarlar;
        final kalan = c.sonrakiDeneme == 0 ? 0 : c.sonrakiDeneme - TabletDenetleyici.simZaman;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.science_outlined, color: r.demo),
              const SizedBox(width: 8),
              Text('Deneme paneli', style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 4),
            Text(
              'Buradaki değerler işletim sisteminden okunanların yerine kullanılır.',
              style: t.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),

            _Bolum('Ağ türü', 'Sistem: ${d.algilananAg}'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: _sistem, label: Text('Sistem')),
                ButtonSegment(value: Ag.wifi, label: Text('Wi-Fi')),
                ButtonSegment(value: Ag.mobil, label: Text('Mobil')),
                ButtonSegment(value: Ag.yok, label: Text('Yok')),
              ],
              selected: {d.agElle ?? _sistem},
              showSelectedIcon: false,
              onSelectionChanged: (s) => d.agAyarla(s.first == _sistem ? null : s.first),
            ),
            const SizedBox(height: 20),

            _Bolum('Pil düzeyi', 'Sistem: %${d.algilananPil} · eşik %${a.pilEsigi}'),
            Row(children: [
              Switch(value: d.pilElle != null, onChanged: (v) => d.pilAyarla(v ? d.pil : null)),
              const SizedBox(width: 8),
              Expanded(
                child: Slider(
                  value: d.pil.toDouble(),
                  max: 100,
                  divisions: 100,
                  label: '%${d.pil}',
                  onChanged: d.pilElle == null ? null : (v) => d.pilAyarla(v.round()),
                ),
              ),
              SizedBox(
                width: 48,
                child: Text('%${d.pil}', textAlign: TextAlign.end, style: const TextStyle(fontFeatures: rakamlar)),
              ),
            ]),
            const SizedBox(height: 12),

            _Bolum('Hata senaryoları', null),
            Card(
              child: Column(children: [
                SwitchListTile(
                  title: const Text('Yanıt kaybı'),
                  subtitle: const Text('Senkron isteği sunucuya gider, gelen yanıt işlenmeden atılır.'),
                  value: d.yanitKaybiSimule,
                  onChanged: d.yanitKaybiAyarla,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Yazım sırasında kapanma'),
                  subtitle: const Text('Sonraki işlem veri tabanına yazılırken uygulama kendi sürecini sonlandırır.'),
                  value: d.kapanmaSimule,
                  onChanged: d.kapanmaAyarla,
                ),
              ]),
            ),
            const SizedBox(height: 20),

            _Bolum('Cihaz durumu', null),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(spacing: 24, runSpacing: 12, children: [
                  _Deger('Mantıksal saat', '${c.saat}'),
                  _Deger('İşlem sayacı', '${c.sayac}'),
                  _Deger('Hata sayısı', '${c.hataSayisi}'),
                  _Deger('Sonraki deneme', kalan > 0 ? '$kalan sn' : 'şimdi'),
                  _Deger('Mobil paket', '${a.mobilPaket} işlem'),
                  _Deger('Bekleme', '${a.ilkBeklemeSn}–${a.enFazlaBeklemeSn} sn'),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await d.baslangicYenile();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok ? 'Başlangıç verisi sunucudan yenilendi.' : 'Sunucuya ulaşılamadı.'),
                      ));
                    }
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Ayarları yenile'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    d.kurulumaDon();
                  },
                  icon: const Icon(Icons.tablet_android),
                  label: const Text('Cihazı değiştir'),
                ),
              ),
            ]),
          ]),
        );
      },
    );
  }
}

class _Bolum extends StatelessWidget {
  const _Bolum(this.baslik, this.alt);

  final String baslik;
  final String? alt;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Text(baslik, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const Spacer(),
        if (alt != null) Text(alt!, style: t.textTheme.bodySmall),
      ]),
    );
  }
}

class _Deger extends StatelessWidget {
  const _Deger(this.ad, this.deger);

  final String ad;
  final String deger;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return SizedBox(
      width: 120,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(ad, style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
        Text(deger, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, fontFeatures: rakamlar)),
      ]),
    );
  }
}

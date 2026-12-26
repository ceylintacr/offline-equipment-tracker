import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../controller/tablet_controller.dart';
import 'status_bar.dart';
import 'qr_flow.dart';
import 'theme.dart';

/// Demo için QR kodları: her ekipmanın kodu ve kontrol hanesi hatalı bir kod.
/// Başka bir cihazın ekranında gösterilebilir ya da yazdırılabilir.
class QrKartlariEkrani extends StatelessWidget {
  const QrKartlariEkrani(this.d, {super.key});

  final TabletDenetleyici d;

  @override
  Widget build(BuildContext context) {
    final bas = d.bas!;
    final kartlar = [
      for (final e in bas.ekipmanlar.values) (qrUret(e.id), e.ad, false),
      if (bas.ekipmanlar.isNotEmpty) (hataliQr(bas.ekipmanlar.keys.first), 'Kontrol hanesi hatalı', true),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('QR kodları')),
      body: Column(children: [
        DurumCubugu(d),
        Expanded(
          child: GridView.extent(
            maxCrossAxisExtent: 240,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.8,
            children: [for (final (metin, ad, hatali) in kartlar) _QrKarti(metin, ad, hatali)],
          ),
        ),
      ]),
    );
  }
}

class _QrKarti extends StatelessWidget {
  const _QrKarti(this.metin, this.ad, this.hatali);

  final String metin;
  final String ad;
  final bool hatali;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    return Card(
      color: hatali ? r.redZemin : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Expanded(
            child: Container(
              color: Colors.white, // QR her temada beyaz zemin üzerinde okunmalı
              padding: const EdgeInsets.all(8),
              child: QrImageView(data: metin, backgroundColor: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(metin, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, fontFeatures: rakamlar)),
          Text(
            ad,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.textTheme.bodySmall?.copyWith(color: hatali ? r.red : null),
          ),
        ]),
      ),
    );
  }
}

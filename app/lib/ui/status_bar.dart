import 'dart:async';

import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'theme.dart';

/// Her ekranın üstündeki durum satırı: ağ türü, pil, bekleyen işlem sayısı ve senkron düğmesi.
class DurumCubugu extends StatelessWidget {
  const DurumCubugu(this.d, {super.key});

  final TabletDenetleyici d;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final r = Renkler.of(context);
        final c = d.cihaz!;
        final bekleyen = c.bekleyen.length;
        final dar = MediaQuery.sizeOf(context).width < 480;

        final (agIkon, agAd) = switch (d.ag) {
          Ag.wifi => (Icons.wifi, 'Wi-Fi'),
          Ag.mobil => (Icons.signal_cellular_alt, 'Mobil'),
          _ => (Icons.wifi_off, 'Bağlantı yok'),
        };
        final pilDusuk = d.pil < d.bas!.ayarlar.pilEsigi;
        final pilIkon = d.pil >= 90
            ? Icons.battery_full
            : d.pil >= 50
                ? Icons.battery_5_bar
                : d.pil >= 20
                    ? Icons.battery_3_bar
                    : Icons.battery_alert;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Row(children: [
            // Sığmazsa göstergeler küçülür, senkron düğmesi her zaman tam görünür.
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(children: [
                  _Gosterge(
                    ikon: agIkon,
                    metin: dar && d.ag == Ag.yok ? 'Yok' : agAd,
                    renk: d.ag == Ag.yok ? r.red : null,
                    elle: d.agElle != null,
                  ),
                  const SizedBox(width: 6),
                  _Gosterge(ikon: pilIkon, metin: '%${d.pil}', renk: pilDusuk ? r.red : null, elle: d.pilElle != null),
                  const SizedBox(width: 6),
                  _Gosterge(
                    ikon: bekleyen > 0 ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
                    metin: bekleyen == 0 ? (dar ? '0' : 'Hepsi gönderildi') : '$bekleyen bekliyor',
                    renk: bekleyen > 0 ? r.yerel : r.kabul,
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            SenkronDugmesi(d),
          ]),
        );
      },
    );
  }
}

class _Gosterge extends StatelessWidget {
  const _Gosterge({required this.ikon, required this.metin, this.renk, this.elle = false});

  final IconData ikon;
  final String metin;
  final Color? renk;
  final bool elle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = Renkler.of(context);
    final on = renk ?? t.colorScheme.onSurfaceVariant;
    return Tooltip(
      message: elle ? 'Deneme panelinden elle ayarlandı' : '',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: elle ? r.demoZemin : t.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: elle ? r.demo.withValues(alpha: 0.6) : t.colorScheme.outlineVariant),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ikon, size: 17, color: elle ? r.demo : on),
          const SizedBox(width: 4),
          Text(
            metin,
            style: t.textTheme.labelLarge?.copyWith(
              color: elle ? r.demo : on,
              fontFeatures: rakamlar,
              fontWeight: FontWeight.w600,
            ),
          ),
        ]),
      ),
    );
  }
}

/// Senkron düğmesi. Ağ hatasından sonra modülün belirlediği yeniden deneme zamanına
/// kalan süreyi gösterir.
class SenkronDugmesi extends StatefulWidget {
  const SenkronDugmesi(this.d, {super.key});

  final TabletDenetleyici d;

  @override
  State<SenkronDugmesi> createState() => _SenkronDugmesiState();
}

class _SenkronDugmesiState extends State<SenkronDugmesi> {
  Timer? _saniye;

  @override
  void initState() {
    super.initState();
    _saniye = Timer.periodic(const Duration(seconds: 1), (_) {
      // Yalnızca geri sayım varken yeniden çiz.
      if (mounted && (widget.d.cihaz?.sonrakiDeneme ?? 0) != 0) setState(() {});
    });
  }

  int _kalan() {
    final s = widget.d.cihaz?.sonrakiDeneme ?? 0;
    return s == 0 ? 0 : s - TabletDenetleyici.simZaman;
  }

  @override
  void dispose() {
    _saniye?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final kalan = _kalan();
    final Widget icerik;
    if (d.senkronSurerken) {
      icerik = const Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        SizedBox(width: 8),
        Text('Gönderiliyor'),
      ]);
    } else if (kalan > 0) {
      icerik = Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.schedule, size: 18),
        const SizedBox(width: 6),
        Text('$kalan sn', style: const TextStyle(fontFeatures: rakamlar)),
      ]);
    } else {
      icerik = Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.sync, size: 18),
        const SizedBox(width: 6),
        Text(MediaQuery.sizeOf(context).width < 480 ? 'Senkron' : 'Senkronize et'),
      ]);
    }
    return Tooltip(
      message: kalan > 0
          ? 'Ağ hatası sonrası bekleme süresi. Süre dolunca otomatik denenir; '
              'önce dokunulursa istek gönderilmez (ERKEN_DENEME).'
          : 'Sunucuyla eşitle',
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          backgroundColor: Theme.of(context).colorScheme.onSurface,
          foregroundColor: Theme.of(context).colorScheme.surface,
          shape: const StadiumBorder(),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        onPressed: d.senkronSurerken ? null : () => d.senkronEt(),
        child: icerik,
      ),
    );
  }
}

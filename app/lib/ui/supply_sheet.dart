import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';
import 'notifications.dart';
import 'theme.dart';

/// Sarf malzemesi: adet seç, "Tüket" ya da "Stok ekle". Varsayılan adet 1, yani 2 dokunuş.
Future<void> malzemeSayfasiniAc(BuildContext context, TabletDenetleyici d, String malzeme) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => MalzemeSayfasi(d, malzeme),
    );

class MalzemeSayfasi extends StatefulWidget {
  const MalzemeSayfasi(this.d, this.malzeme, {super.key});

  final TabletDenetleyici d;
  final String malzeme;

  @override
  State<MalzemeSayfasi> createState() => _MalzemeSayfasiState();
}

class _MalzemeSayfasiState extends State<MalzemeSayfasi> {
  int _adet = 1;
  String? _hata;
  bool _bekliyor = false;

  static const _hizli = [1, 2, 3, 5, 10];

  Future<void> _gonder(String tur) async {
    setState(() {
      _bekliyor = true;
      _hata = null;
    });
    final g = await widget.d.islemYap({'tur': tur, 'malzeme': widget.malzeme, 'adet': _adet});
    if (!mounted) return;
    if (g.basarili) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _hata = g.kod;
        _bekliyor = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final d = widget.d;
    final m = d.bas!.malzemeler[widget.malzeme]!;
    final stok = d.cihaz!.yerelGorunum().envanter.stok[m.id] ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.ad, style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
              Text('${m.id} · sarf malzemesi', style: t.textTheme.bodySmall),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$stok', style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, fontFeatures: rakamlar)),
            Text('stokta', style: t.textTheme.bodySmall),
          ]),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          IconButton.outlined(
            onPressed: _adet > 1 ? () => setState(() => _adet--) : null,
            icon: const Icon(Icons.remove),
          ),
          Expanded(
            child: Text(
              '$_adet adet',
              textAlign: TextAlign.center,
              style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600, fontFeatures: rakamlar),
            ),
          ),
          IconButton.outlined(onPressed: () => setState(() => _adet++), icon: const Icon(Icons.add)),
        ]),
        const SizedBox(height: 10),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          for (final n in _hizli)
            ChoiceChip(label: Text('$n'), selected: _adet == n, onSelected: (_) => setState(() => _adet = n)),
        ]),
        const SizedBox(height: 16),
        if (_hata != null) ...[HataKutusu(_hata!), const SizedBox(height: 12)],
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _bekliyor ? null : () => _gonder(Tur.stokEkle),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Stok ekle'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: _bekliyor ? null : () => _gonder(Tur.tuket),
              icon: const Icon(Icons.remove_circle_outline),
              label: const Text('Tüket'),
            ),
          ),
        ]),
      ]),
    );
  }
}

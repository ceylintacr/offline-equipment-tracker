import 'dart:io';

import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';

import '../controller/tablet_controller.dart';

/// İlk açılış: sunucuya bağlanıp başlangıç verisini alır ve bu tabletin hangi
/// cihaz olduğunu seçtirir.
class KurulumEkrani extends StatefulWidget {
  const KurulumEkrani({super.key, required this.denetleyici});

  final TabletDenetleyici denetleyici;

  @override
  State<KurulumEkrani> createState() => _KurulumEkraniState();
}

class _KurulumEkraniState extends State<KurulumEkrani> {
  late final _adres = TextEditingController(
    text: Platform.isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080',
  );
  Baslangic? _bas;
  String? _hata;
  bool _bekliyor = false;

  Future<void> _baglan() async {
    setState(() {
      _bekliyor = true;
      _hata = null;
    });
    try {
      final b = await widget.denetleyici.baslangicGetir(_adres.text);
      setState(() => _bas = b);
    } catch (e) {
      setState(() => _hata = 'Sunucuya bağlanılamadı. Adresi ve ağı kontrol edin.\n($e)');
    } finally {
      setState(() => _bekliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bas = _bas;
    return Scaffold(
      appBar: AppBar(title: const Text('Tablet kurulumu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('İlk açılışta başlangıç verisi sunucudan alınır, bu yüzden bağlantı gerekir.'),
          const SizedBox(height: 16),
          TextField(
            controller: _adres,
            decoration: const InputDecoration(labelText: 'Sunucu adresi', border: OutlineInputBorder()),
            keyboardType: TextInputType.url,
            onSubmitted: (_) => _baglan(),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _bekliyor ? null : _baglan,
            child: Text(_bekliyor ? 'Bağlanıyor…' : 'Bağlan'),
          ),
          if (_hata != null) ...[
            const SizedBox(height: 12),
            Text(_hata!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          if (bas != null) ...[
            const SizedBox(height: 24),
            Text('Bu tablet hangisi?', style: Theme.of(context).textTheme.titleMedium),
            for (final c in bas.cihazlar.values)
              ListTile(
                leading: CircleAvatar(child: Text(c.id)),
                title: Text(c.ad),
                onTap: () => widget.denetleyici.cihazSec(_adres.text, bas, c.id),
              ),
          ],
        ],
      ),
    );
  }
}

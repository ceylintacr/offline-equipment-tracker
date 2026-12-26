/// Komut satırı simülasyonu: sunucu ve tüm cihazlar aynı programda birer nesnedir.
library;

import 'device.dart';
import 'model.dart';
import 'server.dart';

class Simulasyon {
  Simulasyon(this.bas)
      : sunucu = Sunucu(bas),
        cihazlar = {for (final t in bas.cihazlar.values) t.id: Cihaz(t, bas)};

  final Baslangic bas;
  final Sunucu sunucu;
  final Map<String, Cihaz> cihazlar;

  /// Ortak simülasyon zamanı (saniye).
  int zaman = 0;

  /// Bir komutu çalıştırır ve sonuç satırını döner.
  Map<String, dynamic> calistir(Map<String, dynamic> k, int no) {
    final komut = k['komut'];
    final (kod, ek) = switch (komut) {
      'zaman' => _zaman(k),
      'cihaz_durumu' => _cihazDurumu(k),
      'islem' => _islem(k),
      'senkron' => _senkron(k),
      'kapat' => _yasam(k, ac: false),
      'ac' => _yasam(k, ac: true),
      'sorgu' => _sorgu(k),
      _ => (null, const <String, dynamic>{}),
    };
    return {
      'no': no,
      'komut': komut,
      'durum': kod == null ? 'TAMAM' : 'RED',
      if (kod != null) 'kod': kod,
      ...ek,
    };
  }

  static const _bos = <String, dynamic>{};

  (String?, Map<String, dynamic>) _zaman(Map<String, dynamic> k) {
    final yeni = (k['saniye'] as num).toInt();
    if (yeni < zaman) return (Kod.zamanGeri, _bos);
    zaman = yeni;
    return (null, _bos);
  }

  (String?, Map<String, dynamic>) _cihazDurumu(Map<String, dynamic> k) {
    final c = cihazlar[k['cihaz']];
    if (c == null) return (Kod.bulunamadi, _bos);
    if (k.containsKey('ag')) c.ag = k['ag'] as String;
    if (k.containsKey('pil')) c.pil = (k['pil'] as num).toInt();
    return (null, _bos);
  }

  (String?, Map<String, dynamic>) _islem(Map<String, dynamic> k) {
    final c = cihazlar[k['cihaz']];
    if (c == null) return (Kod.bulunamadi, _bos);
    final h = c.islemHazirla(k);
    if (h.kod != null) return (h.kod, _bos);
    if (k['kapanma'] == true) {
      // Atomik yazım tamamlanmadan uygulama kapandı: hiçbir şey kaydedilmez.
      c.kapat();
      return (Kod.uygulamaKapandi, _bos);
    }
    final islem = h.islem!;
    c.islemKaydet(islem);
    return (null, {'islem_id': islem.islemId, 'saat': islem.saat});
  }

  (String?, Map<String, dynamic>) _senkron(Map<String, dynamic> k) {
    final c = cihazlar[k['cihaz']];
    if (c == null) return (Kod.bulunamadi, _bos);
    final engel = c.senkronDenetle(zaman);
    if (engel != null) return (engel, _bos);
    final gonderilecek = c.gonderilecekler();
    final yanit = sunucu.senkron(gonderilecek);
    if (k['yanit_kayip'] == true) {
      c.agHatasi(zaman);
      return (Kod.yanitKaybi, _bos);
    }
    return (null, c.yanitiIsle(gonderilecek, yanit).toJson());
  }

  (String?, Map<String, dynamic>) _yasam(Map<String, dynamic> k, {required bool ac}) {
    final c = cihazlar[k['cihaz']];
    if (c == null) return (Kod.bulunamadi, _bos);
    ac ? c.ac() : c.kapat();
    return (null, _bos);
  }

  (String?, Map<String, dynamic>) _sorgu(Map<String, dynamic> k) {
    final yer = k['yer'];
    if (yer == 'SUNUCU') return (null, sunucu.sorgu());
    final c = cihazlar[yer];
    if (c == null) return (Kod.bulunamadi, _bos);
    return (null, c.sorgu());
  }
}

/// Sunucu tarafı. HTTP sunucusu ve komut satırı bu sınıfı kullanır.
library;

import 'rules.dart';
import 'model.dart';

/// Sunucunun bir senkronizasyon isteğine verdiği yanıt.
class SenkronYaniti {
  const SenkronYaniti({
    required this.gonderilen,
    required this.tekrar,
    required this.kayit,
    required this.degisenler,
  });

  factory SenkronYaniti.fromJson(Map<String, dynamic> j) => SenkronYaniti(
        gonderilen: (j['gonderilen'] as num).toInt(),
        tekrar: (j['tekrar'] as num).toInt(),
        kayit: [for (final k in j['kayit'] as List) KayitliIslem.fromJson((k as Map).cast<String, dynamic>())],
        degisenler: [
          for (final k in j['degisenler'] as List) KayitliIslem.fromJson((k as Map).cast<String, dynamic>())
        ],
      );

  /// Kayda yeni eklenen işlem sayısı.
  final int gonderilen;

  /// Kayıtta zaten bulunduğu için eklenmeyen işlem sayısı.
  final int tekrar;

  /// Sunucu kaydının tamamı, toplam sırayla ve güncel sonuçlarıyla.
  final List<KayitliIslem> kayit;

  /// Bu istekten önce kayıtta olan ve sonucu değişen işlemler, toplam sırayla.
  final List<KayitliIslem> degisenler;

  Map<String, dynamic> toJson() => {
        'gonderilen': gonderilen,
        'tekrar': tekrar,
        'kayit': [for (final k in kayit) k.toJson()],
        'degisenler': [for (final k in degisenler) k.toJson()],
      };
}

class Sunucu {
  Sunucu(this.bas) : _son = yenidenOynat(const [], bas);

  final Baslangic bas;
  final List<Islem> _kayit = [];
  final Set<String> _idler = {};
  Oynatma _son;

  List<KayitliIslem> get kayit => _son.kayitli;
  Envanter get envanter => _son.envanter;

  SenkronYaniti senkron(List<Islem> gelen) {
    final onceki = _son.sonuclar;
    var gonderilen = 0, tekrar = 0;
    for (final i in gelen) {
      if (_idler.add(i.islemId)) {
        _kayit.add(i);
        gonderilen++;
      } else {
        tekrar++;
      }
    }
    _son = yenidenOynat(_kayit, bas);
    final kayitli = _son.kayitli;
    return SenkronYaniti(
      gonderilen: gonderilen,
      tekrar: tekrar,
      kayit: kayitli,
      degisenler: [
        for (final k in kayitli)
          if (onceki.containsKey(k.islem.islemId) && onceki[k.islem.islemId] != k.sonuc) k
      ],
    );
  }

  /// `sorgu` komutunun SUNUCU için ek alanları.
  Map<String, dynamic> sorgu() => {
        'ekipmanlar': Map.of(_son.envanter.ekipmanlar),
        'stok': Map.of(_son.envanter.stok),
        'islemler': [
          for (final k in _son.kayitli)
            {
              'islem_id': k.islem.islemId,
              'saat': k.islem.saat,
              'durum': k.sonuc.durum,
              if (k.sonuc.kod != null) 'kod': k.sonuc.kod,
            }
        ],
      };
}

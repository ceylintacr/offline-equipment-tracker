/// QR metni, toplam sıra, işlem kuralları ve yeniden oynatma.
library;

import 'model.dart';

// ---------------------------------------------------------------- QR metni

final _qrDeseni = RegExp(r'^EKP-([A-Za-z0-9]+)-([0-9]{2})$');

/// Ekipman numarasındaki karakterlerin ASCII toplamının 100'e bölümünden kalan, iki hane.
String kontrolHanesi(String ekipmanId) {
  var toplam = 0;
  for (final c in ekipmanId.codeUnits) {
    toplam += c;
  }
  return (toplam % 100).toString().padLeft(2, '0');
}

String qrUret(String ekipmanId) => 'EKP-$ekipmanId-${kontrolHanesi(ekipmanId)}';

/// QR metninden ekipman numarasını çözer. Biçim veya kontrol hanesi yanlışsa null.
/// Başlangıç dosyasında olup olmadığına bakmaz (o denetimde BULUNAMADI olur).
String? qrCoz(Object? metin) {
  if (metin is! String) return null;
  final m = _qrDeseni.firstMatch(metin);
  if (m == null) return null;
  final id = m.group(1)!;
  return kontrolHanesi(id) == m.group(2) ? id : null;
}

// ------------------------------------------------------------- Toplam sıra

/// Önce saat, eşitse cihaz numarası. Aynı cihazın iki işleminin saati eşit olamaz.
int toplamSira(Islem a, Islem b, Baslangic bas) {
  final s = a.saat.compareTo(b.saat);
  if (s != 0) return s;
  final n = bas.cihazNo(a.cihaz).compareTo(bas.cihazNo(b.cihaz));
  if (n != 0) return n;
  return a.islemId.compareTo(b.islemId); // yalnızca güvenlik için, normalde buraya gelinmez
}

// --------------------------------------------------------- İşlem kuralları

/// Ekipmanların kimde olduğu ve malzeme stokları.
class Envanter {
  Envanter.baslangic(this.bas)
      : ekipmanlar = {for (final id in bas.ekipmanlar.keys) id: null},
        stok = {for (final m in bas.malzemeler.values) m.id: m.stok};

  final Baslangic bas;

  /// ekipman id -> elinde tutan kullanıcı id (boştaysa null). Başlangıç dosyasındaki sırayla.
  final Map<String, String?> ekipmanlar;

  /// malzeme id -> kalan adet.
  final Map<String, int> stok;

  int elindekiSayisi(String kullanici) => ekipmanlar.values.where((k) => k == kullanici).length;

  /// İşlemi durumu değiştirmeden denetler. İlk başarısız adımın kodunu, geçerliyse null döner.
  String? denetle(Islem i) {
    switch (i.tur) {
      case Tur.odunc:
        if (!ekipmanlar.containsKey(i.ekipman) || !bas.kullanicilar.containsKey(i.kullanici)) {
          return Kod.bulunamadi;
        }
        if (ekipmanlar[i.ekipman] != null) return Kod.zatenOduncte;
        final rol = bas.kullanicilar[i.kullanici]!.rol;
        if (elindekiSayisi(i.kullanici!) >= bas.rolLimiti(rol)) return Kod.limitAsimi;
        return null;
      case Tur.iade:
        if (!ekipmanlar.containsKey(i.ekipman)) return Kod.bulunamadi;
        if (ekipmanlar[i.ekipman] == null) return Kod.oduncteDegil;
        return null;
      case Tur.tuket:
        if (!stok.containsKey(i.malzeme)) return Kod.bulunamadi;
        if (stok[i.malzeme]! < i.adet!) return Kod.stokYetersiz;
        return null;
      case Tur.stokEkle:
        if (!stok.containsKey(i.malzeme)) return Kod.bulunamadi;
        return null;
    }
    return null; // tanımsız tür denetlenmez
  }

  /// Denetimden geçmiş işlemi uygular.
  void _uygula(Islem i) {
    switch (i.tur) {
      case Tur.odunc:
        ekipmanlar[i.ekipman!] = i.kullanici;
      case Tur.iade:
        ekipmanlar[i.ekipman!] = null;
      case Tur.tuket:
        stok[i.malzeme!] = stok[i.malzeme!]! - i.adet!;
      case Tur.stokEkle:
        stok[i.malzeme!] = stok[i.malzeme!]! + i.adet!;
    }
  }

  /// Denetler, geçerliyse uygular. Reddedilen işlem durumu değiştirmez.
  String? dene(Islem i) {
    final kod = denetle(i);
    if (kod == null) _uygula(i);
    return kod;
  }
}

// --------------------------------------------------------- Yeniden oynatma

class Oynatma {
  Oynatma(this.sirali, this.sonuclar, this.envanter);

  /// İşlemler toplam sırayla.
  final List<Islem> sirali;

  /// islem id -> sonuç.
  final Map<String, IslemSonucu> sonuclar;

  /// Tüm işlemler uygulandıktan sonraki durum.
  final Envanter envanter;

  List<KayitliIslem> get kayitli => [for (final i in sirali) KayitliIslem(i, sonuclar[i.islemId]!)];
}

/// Durumu başlangıçtan başlayıp işlemleri toplam sırayla tek tek uygulayarak hesaplar.
Oynatma yenidenOynat(Iterable<Islem> islemler, Baslangic bas) {
  final sirali = islemler.toList()..sort((a, b) => toplamSira(a, b, bas));
  final envanter = Envanter.baslangic(bas);
  final sonuclar = <String, IslemSonucu>{};
  for (final i in sirali) {
    final kod = envanter.dene(i);
    sonuclar[i.islemId] = kod == null ? IslemSonucu.kabul : IslemSonucu(IslemDurumu.red, kod);
  }
  return Oynatma(sirali, sonuclar, envanter);
}

/// Cihaz (tablet) tarafı: mantıksal saat, yerel görünüm, senkronizasyon,
/// yeniden deneme ve yaşam döngüsü.
///
/// İşlem ve senkronizasyon iki adımlıdır, böylece mobil uygulama kalıcı yazımı araya
/// koyabilir: `islemHazirla` → (veri tabanına atomik yazım) → `islemKaydet`.
library;

import 'dart:math' as math;

import 'rules.dart';
import 'model.dart';
import 'server.dart';

class IslemHazirlik {
  const IslemHazirlik.red(String this.kod) : islem = null;
  const IslemHazirlik.hazir(Islem this.islem) : kod = null;

  final String? kod;
  final Islem? islem;
}

class SenkronRaporu {
  const SenkronRaporu({
    required this.gonderilen,
    required this.tekrar,
    required this.alinan,
    required this.saat,
    required this.kalan,
    required this.sonuclar,
    required this.degisenler,
    required this.geriAlinanlar,
  });

  final int gonderilen;
  final int tekrar;
  final int alinan;
  final int saat;
  final int kalan;

  /// Gönderilen ve tekrar sayılan işlemler, bekleyen listesindeki sırayla.
  final List<KayitliIslem> sonuclar;

  /// Daha önce kayıtta olup sonucu değişen işlemler, toplam sırayla.
  final List<KayitliIslem> degisenler;

  /// Geri alınan işlemler, toplam sırayla: sunucunun `degisenler` listesinde RED'e
  /// dönenler ile bu cihazın önceki bilinen kaydında KABUL olup şimdi RED olanlar.
  /// İkincisi gereklidir: değişiklik başka bir cihazın senkronizasyonunda olmuşsa
  /// `degisenler` boş gelir, ama bu cihaz onu ilk kez burada görür. Sonuç dosyasına yazılmaz.
  final List<KayitliIslem> geriAlinanlar;

  /// Bu senkronizasyonda gönderilip sunucuda reddedilen (yerelde kabul edilmiş) işlemler.
  List<KayitliIslem> get reddedilenler => [for (final k in sonuclar) if (!k.sonuc.kabulMu) k];

  Map<String, dynamic> toJson() => {
        'gonderilen': gonderilen,
        'tekrar': tekrar,
        'alinan': alinan,
        'saat': saat,
        'kalan': kalan,
        'sonuclar': [for (final k in sonuclar) k.kisaJson()],
        'degisenler': [for (final k in degisenler) k.kisaJson()],
      };
}

class Cihaz {
  Cihaz(this.tanim, this.bas);

  final CihazTanimi tanim;
  final Baslangic bas;

  String get id => tanim.id;

  // Cihaza ait, uygulama kapanınca değişmeyen değerler.
  bool acik = true;
  String ag = Ag.wifi;
  int pil = 100;

  // Yerel veri tabanında tutulanlar: kapanınca korunur.
  int saat = 0;
  int sayac = 0;
  final List<Islem> bekleyen = [];
  List<KayitliIslem> bilinenKayit = [];

  // Bellekte tutulanlar: kapanınca sıfırlanır.
  int hataSayisi = 0;
  int sonrakiDeneme = 0;

  // ------------------------------------------------------------ Yerel görünüm

  /// Bilinen kayıt ile bekleyen işlemlerin birlikte oynatılması. Yanıt kaybı sonrası
  /// bilinen kayda girmiş bir bekleyen işlem iki kez sayılmaz.
  Oynatma yerelGorunum() {
    final bilinenIdler = {for (final k in bilinenKayit) k.islem.islemId};
    return yenidenOynat([
      for (final k in bilinenKayit) k.islem,
      for (final i in bekleyen)
        if (!bilinenIdler.contains(i.islemId)) i,
    ], bas);
  }

  // ------------------------------------------------------------------ İşlem

  /// Şu sırayla denetler: CIHAZ_KAPALI, GECERSIZ_DEGER, QR_GECERSIZ, işlem kuralları (yerel görünüme göre).
  /// Geçerliyse kaydedilecek işlemi döner; durumu değiştirmez.
  ///
  /// [talep] komut dosyasındaki biçimdedir: tur, qr, kullanici, malzeme, adet.
  IslemHazirlik islemHazirla(Map<String, dynamic> talep) {
    if (!acik) return const IslemHazirlik.red(Kod.cihazKapali);
    final tur = talep['tur'];

    int? adet;
    if (Tur.malzemeli(tur)) {
      final a = talep['adet'];
      if (a is! int || a < 1) return const IslemHazirlik.red(Kod.gecersizDeger);
      adet = a;
    }

    String? ekipman;
    if (Tur.ekipmanli(tur)) {
      ekipman = qrCoz(talep['qr']);
      if (ekipman == null) return const IslemHazirlik.red(Kod.qrGecersiz);
    }

    final islem = Islem(
      islemId: '$id-${sayac + 1}',
      cihaz: id,
      saat: saat + 1,
      tur: tur as String,
      ekipman: ekipman,
      kullanici: tur == Tur.odunc ? talep['kullanici'] as String? : null,
      malzeme: Tur.malzemeli(tur) ? talep['malzeme'] as String? : null,
      adet: adet,
    );

    // Yeni işlemin saati bilinen tüm işlemlerden büyüktür, yani toplam sıranın sonuna
    // girer. Bu yüzden yerel görünümün son durumuna göre denetlemek yeterlidir.
    final kod = yerelGorunum().envanter.denetle(islem);
    if (kod != null) return IslemHazirlik.red(kod);
    return IslemHazirlik.hazir(islem);
  }

  /// Hazırlanan işlemi bekleyenlere ekler; saat ve sayaç birlikte ilerler.
  /// Mobil uygulama bunu veri tabanına atomik yazım başarılı olduktan sonra çağırır.
  void islemKaydet(Islem islem) {
    bekleyen.add(islem);
    saat = islem.saat;
    sayac++;
  }

  // ------------------------------------------------------------ Yaşam döngüsü

  void kapat() {
    if (!acik) return;
    acik = false;
    hataSayisi = 0;
    sonrakiDeneme = 0;
  }

  void ac() {
    acik = true;
  }

  // ------------------------------------------------------ Senkronizasyon

  /// Denetim sırası: CIHAZ_KAPALI, ERKEN_DENEME, BAGLANTI_YOK, PIL_DUSUK.
  /// BAGLANTI_YOK ağ hatası olarak işlenir. Engel yoksa null döner.
  String? senkronDenetle(int simZaman) {
    if (!acik) return Kod.cihazKapali;
    if (simZaman < sonrakiDeneme) return Kod.erkenDeneme;
    if (ag == Ag.yok) {
      agHatasi(simZaman);
      return Kod.baglantiYok;
    }
    if (pil < bas.ayarlar.pilEsigi) return Kod.pilDusuk;
    return null;
  }

  /// WIFI'da tüm bekleyenler, MOBIL'de baştan en fazla mobil_paket işlem.
  List<Islem> gonderilecekler() => ag == Ag.mobil
      ? bekleyen.take(math.max(0, bas.ayarlar.mobilPaket)).toList()
      : List.of(bekleyen);

  /// bekleme = min(ilk_bekleme_sn × 2^(hata−1), en_fazla_bekleme_sn)
  int beklemeSuresi(int hata) {
    final ust = bas.ayarlar.enFazlaBeklemeSn;
    var b = bas.ayarlar.ilkBeklemeSn;
    for (var k = 1; k < hata && b < ust; k++) {
      b *= 2;
    }
    return math.min(b, ust);
  }

  /// BAGLANTI_YOK ve YANIT_KAYBI ağ hatasıdır.
  void agHatasi(int simZaman) {
    hataSayisi++;
    sonrakiDeneme = simZaman + beklemeSuresi(hataSayisi);
  }

  /// Sunucu yanıtını cihaza işler.
  SenkronRaporu yanitiIsle(List<Islem> gonderilen, SenkronYaniti yanit) {
    final oncekiSonuclar = {for (final k in bilinenKayit) k.islem.islemId: k.sonuc};
    final oncekiIdler = oncekiSonuclar.keys.toSet();
    final degisenIdler = {for (final k in yanit.degisenler) k.islem.islemId};
    final gonderilenIdler = {for (final i in gonderilen) i.islemId};
    final yeniSonuclar = {for (final k in yanit.kayit) k.islem.islemId: k};

    bekleyen.removeWhere((i) => gonderilenIdler.contains(i.islemId));
    bilinenKayit = List.of(yanit.kayit);

    final alinan = yanit.kayit.where((k) => k.islem.cihaz != id && !oncekiIdler.contains(k.islem.islemId)).length;
    final enBuyukSaat = yanit.kayit.fold<int>(0, (m, k) => math.max(m, k.islem.saat));
    saat = math.max(saat, enBuyukSaat);
    hataSayisi = 0;
    sonrakiDeneme = 0;

    return SenkronRaporu(
      gonderilen: yanit.gonderilen,
      tekrar: yanit.tekrar,
      alinan: alinan,
      saat: saat,
      kalan: bekleyen.length,
      sonuclar: [
        for (final i in gonderilen)
          if (yeniSonuclar[i.islemId] != null) yeniSonuclar[i.islemId]!
      ],
      degisenler: yanit.degisenler,
      geriAlinanlar: [
        for (final k in yanit.kayit)
          if (!k.sonuc.kabulMu &&
              ((oncekiSonuclar[k.islem.islemId]?.kabulMu ?? false) || degisenIdler.contains(k.islem.islemId)))
            k
      ],
    );
  }

  // ------------------------------------------------------------------ Sorgu

  Map<String, dynamic> sorgu() {
    final gorunum = yerelGorunum().envanter;
    return {
      'acik': acik,
      'saat': saat,
      'ekipmanlar': Map.of(gorunum.ekipmanlar),
      'stok': Map.of(gorunum.stok),
      'bekleyen': [for (final i in bekleyen) i.islemId],
      'sonraki_deneme': sonrakiDeneme,
    };
  }
}

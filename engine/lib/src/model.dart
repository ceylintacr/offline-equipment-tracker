/// Alan modeli: başlangıç verisi, işlemler, durumlar ve sonuç kodları.
library;

/// Sonuç kodları.
class Kod {
  Kod._();

  static const bulunamadi = 'BULUNAMADI';
  static const gecersizDeger = 'GECERSIZ_DEGER';
  static const zamanGeri = 'ZAMAN_GERI';
  static const zatenOduncte = 'ZATEN_ODUNCTE';
  static const limitAsimi = 'LIMIT_ASIMI';
  static const oduncteDegil = 'ODUNCTE_DEGIL';
  static const stokYetersiz = 'STOK_YETERSIZ';
  static const qrGecersiz = 'QR_GECERSIZ';
  static const cihazKapali = 'CIHAZ_KAPALI';
  static const uygulamaKapandi = 'UYGULAMA_KAPANDI';
  static const erkenDeneme = 'ERKEN_DENEME';
  static const baglantiYok = 'BAGLANTI_YOK';
  static const pilDusuk = 'PIL_DUSUK';
  static const yanitKaybi = 'YANIT_KAYBI';

  /// Arayüzde gösterilecek Türkçe açıklamalar.
  static const aciklamalar = <String, String>{
    bulunamadi: 'Kayıt bulunamadı.',
    gecersizDeger: 'Adet 1 veya daha büyük bir tam sayı olmalıdır.',
    zamanGeri: 'Zaman geri alınamaz.',
    zatenOduncte: 'Ekipman zaten başka birine ödünç verilmiş.',
    limitAsimi: 'Kullanıcı ödünç sınırına ulaşmış.',
    oduncteDegil: 'Ekipman zaten boşta, iade edilecek bir ödünç yok.',
    stokYetersiz: 'Stok bu adet için yetersiz.',
    qrGecersiz: 'QR kodu geçersiz ya da kontrol hanesi tutmuyor.',
    cihazKapali: 'Uygulama kapalı.',
    uygulamaKapandi: 'Uygulama kayıt sırasında kapandı, işlem kaydedilmedi.',
    erkenDeneme: 'Yeniden deneme zamanı henüz gelmedi.',
    baglantiYok: 'Ağ bağlantısı yok.',
    pilDusuk: 'Pil düşük, senkronizasyon ertelendi.',
    yanitKaybi: 'Sunucu yanıtı alınamadı.',
  };

  static String aciklama(String kod) => aciklamalar[kod] ?? kod;
}

/// İşlem türleri.
class Tur {
  Tur._();
  static const odunc = 'ODUNC';
  static const iade = 'IADE';
  static const tuket = 'TUKET';
  static const stokEkle = 'STOK_EKLE';

  static bool ekipmanli(Object? tur) => tur == odunc || tur == iade;
  static bool malzemeli(Object? tur) => tur == tuket || tur == stokEkle;
}

/// Ağ türleri.
class Ag {
  Ag._();
  static const wifi = 'WIFI';
  static const mobil = 'MOBIL';
  static const yok = 'YOK';
}

/// İşlem durumları.
class IslemDurumu {
  IslemDurumu._();
  static const yerel = 'YEREL';
  static const kabul = 'KABUL';
  static const red = 'RED';
}

int _int(Object? v) => (v as num).toInt();

class Ayarlar {
  const Ayarlar({
    required this.pilEsigi,
    required this.mobilPaket,
    required this.ilkBeklemeSn,
    required this.enFazlaBeklemeSn,
  });

  factory Ayarlar.fromJson(Map<String, dynamic> j) => Ayarlar(
        pilEsigi: _int(j['pil_esigi']),
        mobilPaket: _int(j['mobil_paket']),
        ilkBeklemeSn: _int(j['ilk_bekleme_sn']),
        enFazlaBeklemeSn: _int(j['en_fazla_bekleme_sn']),
      );

  final int pilEsigi;
  final int mobilPaket;
  final int ilkBeklemeSn;
  final int enFazlaBeklemeSn;
}

class Kullanici {
  const Kullanici(this.id, this.ad, this.rol);
  final String id;
  final String ad;
  final String rol;
}

class Ekipman {
  const Ekipman(this.id, this.ad);
  final String id;
  final String ad;
}

class Malzeme {
  const Malzeme(this.id, this.ad, this.stok);
  final String id;
  final String ad;
  final int stok;
}

class CihazTanimi {
  const CihazTanimi(this.id, this.no, this.ad);
  final String id;
  final int no;
  final String ad;
}

/// Başlangıç dosyası. Hiçbir değer koda sabit yazılmaz, hepsi buradan okunur.
class Baslangic {
  Baslangic._({
    required this.ham,
    required this.ayarlar,
    required this.rolLimitleri,
    required this.kullanicilar,
    required this.ekipmanlar,
    required this.malzemeler,
    required this.cihazlar,
  });

  factory Baslangic.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> liste(String ad) =>
        [for (final e in (j[ad] as List? ?? const [])) (e as Map).cast<String, dynamic>()];
    final roller = (j['roller'] as Map? ?? const {});
    return Baslangic._(
      ham: j,
      ayarlar: Ayarlar.fromJson((j['ayarlar'] as Map).cast<String, dynamic>()),
      rolLimitleri: {
        for (final e in roller.entries) e.key as String: _int((e.value as Map)['en_fazla_ekipman']),
      },
      kullanicilar: {
        for (final k in liste('kullanicilar'))
          k['id'] as String: Kullanici(k['id'] as String, k['ad'] as String? ?? '', k['rol'] as String? ?? ''),
      },
      ekipmanlar: {
        for (final e in liste('ekipmanlar')) e['id'] as String: Ekipman(e['id'] as String, e['ad'] as String? ?? ''),
      },
      malzemeler: {
        for (final m in liste('malzemeler'))
          m['id'] as String: Malzeme(m['id'] as String, m['ad'] as String? ?? '', _int(m['stok'])),
      },
      cihazlar: {
        for (final c in liste('cihazlar'))
          c['id'] as String: CihazTanimi(c['id'] as String, _int(c['no']), c['ad'] as String? ?? ''),
      },
    );
  }

  /// Dosyadan okunan ham JSON (sunucunun başlangıç uç noktası bunu verir).
  final Map<String, dynamic> ham;
  final Ayarlar ayarlar;
  final Map<String, int> rolLimitleri;
  final Map<String, Kullanici> kullanicilar;
  final Map<String, Ekipman> ekipmanlar;
  final Map<String, Malzeme> malzemeler;
  final Map<String, CihazTanimi> cihazlar;

  /// Toplam sırada kullanılan cihaz numarası.
  int cihazNo(String cihazId) => cihazlar[cihazId]?.no ?? 0x7fffffff;

  int rolLimiti(String rol) => rolLimitleri[rol] ?? 0;
}

/// İşlem kaydı.
class Islem {
  const Islem({
    required this.islemId,
    required this.cihaz,
    required this.saat,
    required this.tur,
    this.ekipman,
    this.kullanici,
    this.malzeme,
    this.adet,
  });

  factory Islem.fromJson(Map<String, dynamic> j) => Islem(
        islemId: j['islem_id'] as String,
        cihaz: j['cihaz'] as String,
        saat: _int(j['saat']),
        tur: j['tur'] as String,
        ekipman: j['ekipman'] as String?,
        kullanici: j['kullanici'] as String?,
        malzeme: j['malzeme'] as String?,
        adet: j['adet'] == null ? null : _int(j['adet']),
      );

  final String islemId;
  final String cihaz;
  final int saat;
  final String tur;
  final String? ekipman;
  final String? kullanici;
  final String? malzeme;
  final int? adet;

  Map<String, dynamic> toJson() => {
        'islem_id': islemId,
        'cihaz': cihaz,
        'saat': saat,
        'tur': tur,
        if (ekipman != null) 'ekipman': ekipman,
        if (kullanici != null) 'kullanici': kullanici,
        if (malzeme != null) 'malzeme': malzeme,
        if (adet != null) 'adet': adet,
      };
}

/// Bir işlemin toplam sırada uygulanma sonucu: KABUL ya da RED + kod.
class IslemSonucu {
  const IslemSonucu(this.durum, [this.kod]);

  static const kabul = IslemSonucu(IslemDurumu.kabul);

  final String durum;
  final String? kod;

  bool get kabulMu => durum == IslemDurumu.kabul;

  Map<String, dynamic> toJson(String islemId) => {
        'islem_id': islemId,
        'durum': durum,
        if (kod != null) 'kod': kod,
      };

  @override
  bool operator ==(Object other) => other is IslemSonucu && other.durum == durum && other.kod == kod;

  @override
  int get hashCode => Object.hash(durum, kod);
}

/// Sunucu kaydındaki bir işlem ve o anki sonucu.
class KayitliIslem {
  const KayitliIslem(this.islem, this.sonuc);

  factory KayitliIslem.fromJson(Map<String, dynamic> j) => KayitliIslem(
        Islem.fromJson(j),
        IslemSonucu(j['durum'] as String, j['kod'] as String?),
      );

  final Islem islem;
  final IslemSonucu sonuc;

  Map<String, dynamic> toJson() => {
        ...islem.toJson(),
        'durum': sonuc.durum,
        if (sonuc.kod != null) 'kod': sonuc.kod,
      };

  /// Sonuç dosyasındaki kısa biçim: {islem_id, durum, varsa kod}.
  Map<String, dynamic> kisaJson() => sonuc.toJson(islem.islemId);
}

/// Uygulamanın durumu. Modülü, yerel veri tabanını, sunucu istemcisini ve işletim
/// sistemi algılayıcısını birbirine bağlar. Hiçbir iş kuralı içermez: doğrulama,
/// yerel görünüm ve yeniden deneme kararlarının hepsi modüldeki `Cihaz` nesnesine
/// sorulur.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/foundation.dart';

import '../data/device_sensors.dart';
import '../data/server_client.dart';
import '../data/local_store.dart';

enum Asama { yukleniyor, kurulum, hazir }

class IslemGeriBildirimi {
  const IslemGeriBildirimi.red(String this.kod) : islem = null;
  const IslemGeriBildirimi.tamam(Islem this.islem) : kod = null;

  final String? kod;
  final Islem? islem;
  bool get basarili => kod == null;
}

class SenkronGeriBildirimi {
  SenkronGeriBildirimi({this.kod, this.rapor, required this.otomatik, this.sonrakiDeneme = 0})
      : zaman = DateTime.now();

  final String? kod;
  final SenkronRaporu? rapor;
  final bool otomatik;
  final DateTime zaman;

  /// Ağ hatasından sonra modülün belirlediği yeniden deneme zamanı (epoch saniye).
  final int sonrakiDeneme;

  bool get basarili => kod == null;
}

class TabletDenetleyici extends ChangeNotifier {
  TabletDenetleyici({
    required this.depo,
    CihazAlgilayici? algilayici,
    Future<void> Function()? surecSonlandir,
    SunucuIstemcisi Function(String adres)? istemciUret,
  })  : algilayici = algilayici ?? SistemAlgilayici(),
        _surecSonlandir = surecSonlandir ?? (() async => exit(0)),
        _istemciUret = istemciUret ?? SunucuIstemcisi.new;

  final YerelDepo depo;
  final CihazAlgilayici algilayici;
  final Future<void> Function() _surecSonlandir;
  final SunucuIstemcisi Function(String adres) _istemciUret;

  Asama asama = Asama.yukleniyor;
  Baslangic? bas;
  Cihaz? cihaz;
  SunucuIstemcisi? istemci;

  // İşletim sisteminden okunan değerler ve deneme panelinden girilenler.
  String algilananAg = Ag.wifi;
  int algilananPil = 100;
  String? agElle;
  int? pilElle;
  bool yanitKaybiSimule = false;
  bool kapanmaSimule = false;

  bool senkronSurerken = false;
  SenkronGeriBildirimi? sonSenkron;

  /// Ekranda gösterilen son işlem sonucu ve zamanı.
  IslemGeriBildirimi? sonIslem;
  DateTime? sonIslemZamani;

  /// Ödünç verirken listenin başında gösterilecek, en son seçilen kullanıcılar.
  final List<String> sonKullanicilar = [];

  /// Bekleyen işlemlerin kaydedildiği gerçek zaman (yalnızca gösterim için).
  Map<String, DateTime> kayitZamanlari = {};

  StreamSubscription<String>? _agAboneligi;
  Timer? _pilZamanlayici;
  Timer? _yenidenDeneme;

  String get ag => agElle ?? algilananAg;
  int get pil => pilElle ?? algilananPil;

  /// Mobil uygulamada simülasyon zamanı gerçek zamandır (saniye).
  static int get simZaman => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  // ------------------------------------------------------------------ Başlangıç

  Future<void> baslat() async {
    final adres = await depo.ayarOku('sunucu_adresi');
    final basJson = await depo.ayarOku('baslangic');
    final durum = await depo.durumOku();
    if (adres == null || basJson == null || durum == null) {
      asama = Asama.kurulum;
      notifyListeners();
      return;
    }
    final b = Baslangic.fromJson((jsonDecode(basJson) as Map).cast<String, dynamic>());
    if (!b.cihazlar.containsKey(durum.cihazId)) {
      asama = Asama.kurulum;
      notifyListeners();
      return;
    }
    await _kur(adres, b, durum);
    acilisIslemleri = (() async {
      // Başlangıç dosyası sunucuda değişmiş olabilir; uygulama yeni değerlere uymalı.
      await baslangicYenile();
      // Yeniden açılan uygulama senkronizasyonu hemen deneyebilir.
      await otomatikSenkron(bekleyenYoksaDa: true);
    })();
  }

  /// Açılışta arka planda yapılan işler (başlangıç verisini yenileme, ilk senkron).
  Future<void> acilisIslemleri = Future.value();

  Future<void> _kur(String adres, Baslangic b, KaliciDurum d) async {
    istemci = _istemciUret(adres);
    bas = b;
    cihaz = Cihaz(b.cihazlar[d.cihazId]!, b)
      ..saat = d.saat
      ..sayac = d.sayac
      ..bilinenKayit = d.bilinenKayit;
    cihaz!.bekleyen.addAll(d.bekleyen);
    kayitZamanlari = await depo.kayitZamanlari();
    asama = Asama.hazir;
    await _algilayiciBaslat();
    notifyListeners();
  }

  /// Kurulum: sunucudan başlangıç verisini alır (ilk açılışta bağlantı gerekir).
  Future<Baslangic> baslangicGetir(String adres) async =>
      Baslangic.fromJson(await _istemciUret(adres).baslangicAl());

  Future<void> cihazSec(String adres, Baslangic b, String cihazId) async {
    await depo.cihazSec(cihazId: cihazId, baslangicJson: jsonEncode(b.ham), sunucuAdresi: adres);
    await _kur(adres, b, KaliciDurum(cihazId: cihazId, saat: 0, sayac: 0, bekleyen: const [], bilinenKayit: const []));
  }

  /// Sunucudaki başlangıç verisini yeniden alır; cihazın tüm durumu korunur.
  Future<bool> baslangicYenile() async {
    final c = cihaz;
    if (c == null || istemci == null || senkronSurerken) return false;
    try {
      final ham = await istemci!.baslangicAl();
      final yeni = Baslangic.fromJson(ham);
      final tanim = yeni.cihazlar[c.id];
      if (tanim == null) return false;
      await depo.ayarYaz('baslangic', jsonEncode(ham));
      bas = yeni;
      cihaz = Cihaz(tanim, yeni)
        ..acik = c.acik
        ..ag = c.ag
        ..pil = c.pil
        ..saat = c.saat
        ..sayac = c.sayac
        ..bilinenKayit = c.bilinenKayit
        ..hataSayisi = c.hataSayisi
        ..sonrakiDeneme = c.sonrakiDeneme;
      cihaz!.bekleyen.addAll(c.bekleyen);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------------------------ Ağ ve pil

  Future<void> _algilayiciBaslat() async {
    if (_agAboneligi != null) return;
    algilananAg = await algilayici.ag();
    algilananPil = await algilayici.pil();
    _cihazaYansit();
    _agAboneligi = algilayici.agDegisimleri.listen((yeni) {
      final onceki = ag;
      algilananAg = yeni;
      _agDegisti(onceki);
    });
    _pilZamanlayici = Timer.periodic(const Duration(seconds: 20), (_) async {
      final onceki = pil;
      algilananPil = await algilayici.pil();
      if (onceki != pil) _pilDegisti();
    });
  }

  void _cihazaYansit() {
    cihaz?.ag = ag;
    cihaz?.pil = pil;
  }

  void _agDegisti(String onceki) {
    _cihazaYansit();
    notifyListeners();
    // Bağlantı geri geldiğinde senkronizasyon kendiliğinden denenir.
    if (onceki == Ag.yok && ag != Ag.yok) unawaited(otomatikSenkron(bekleyenYoksaDa: true));
  }

  void _pilDegisti() {
    _cihazaYansit();
    notifyListeners();
    // Pil yüzünden ertelenmiş bir senkronizasyon varsa yeniden denenir; kararı modül verir.
    if (sonSenkron?.kod == Kod.pilDusuk) unawaited(otomatikSenkron());
  }

  /// Deneme paneli: null verilirse işletim sisteminden okunan değere dönülür.
  void agAyarla(String? deger) {
    final onceki = ag;
    agElle = deger;
    _agDegisti(onceki);
  }

  void pilAyarla(int? deger) {
    pilElle = deger;
    _pilDegisti();
  }

  void yanitKaybiAyarla(bool acik) {
    yanitKaybiSimule = acik;
    notifyListeners();
  }

  void kapanmaAyarla(bool acik) {
    kapanmaSimule = acik;
    notifyListeners();
  }

  // ------------------------------------------------------------------ İşlem

  /// [talep] komut dosyasındaki biçimdedir: tur, qr, kullanici, malzeme, adet.
  Future<IslemGeriBildirimi> islemYap(Map<String, dynamic> talep) async {
    final c = cihaz!;
    _cihazaYansit();
    final h = c.islemHazirla(talep);
    if (h.kod != null) return _islemBitti(IslemGeriBildirimi.red(h.kod!));
    final islem = h.islem!;
    await depo.islemYaz(
      islem,
      yeniSayac: c.sayac + 1,
      yazimSirasinda: kapanmaSimule ? _surecSonlandir : null,
    );
    c.islemKaydet(islem);
    kayitZamanlari[islem.islemId] = DateTime.now();
    final k = islem.kullanici;
    if (k != null) {
      sonKullanicilar
        ..remove(k)
        ..insert(0, k);
    }
    return _islemBitti(IslemGeriBildirimi.tamam(islem));
  }

  IslemGeriBildirimi _islemBitti(IslemGeriBildirimi g) {
    sonIslem = g;
    sonIslemZamani = DateTime.now();
    notifyListeners();
    return g;
  }

  /// Ekrandaki son işlem/senkron bildirimlerini kapatır.
  void bildirimleriKapat({bool islem = false, bool senkron = false}) {
    if (islem) sonIslem = null;
    if (senkron) sonSenkron = null;
    notifyListeners();
  }

  /// Bu tableti başka bir cihaz olarak kurmak için kurulum ekranına döner.
  /// Veriler ancak yeni cihaz seçilince silinir.
  void kurulumaDon() {
    asama = Asama.kurulum;
    notifyListeners();
  }

  // ------------------------------------------------------------------ Senkronizasyon

  Future<void> otomatikSenkron({bool bekleyenYoksaDa = false}) async {
    final c = cihaz;
    if (c == null || senkronSurerken) return;
    if (!bekleyenYoksaDa && c.bekleyen.isEmpty) return;
    await senkronEt(otomatik: true);
  }

  Future<SenkronGeriBildirimi?> senkronEt({bool otomatik = false}) async {
    final c = cihaz;
    if (c == null || senkronSurerken) return null;
    _yenidenDeneme?.cancel();
    _cihazaYansit();

    final engel = c.senkronDenetle(simZaman);
    if (engel != null) return _bitir(c, kod: engel, otomatik: otomatik);

    final gonderilecek = c.gonderilecekler();
    senkronSurerken = true;
    notifyListeners();
    try {
      final SenkronYaniti yanit;
      try {
        yanit = await istemci!.senkron(c.id, gonderilecek);
      } catch (_) {
        // Sunucuya ulaşılamadı: bağlantı yok sayılır ve ağ hatası olarak işlenir.
        c.agHatasi(simZaman);
        return _bitir(c, kod: Kod.baglantiYok, otomatik: otomatik);
      }
      if (yanitKaybiSimule) {
        // İstek sunucuya ulaştı ve işlendi, ama yanıt işlenmeden atılır.
        c.agHatasi(simZaman);
        return _bitir(c, kod: Kod.yanitKaybi, otomatik: otomatik);
      }
      final rapor = c.yanitiIsle(gonderilecek, yanit);
      try {
        await depo.senkronYaz(
          gonderilenIdler: gonderilecek.map((i) => i.islemId),
          bilinenKayit: c.bilinenKayit,
          saat: c.saat,
        );
      } catch (_) {
        // Yazılamadıysa bellekteki durumu veri tabanındakiyle eşitle.
        final d = await depo.durumOku();
        if (d != null) await _kur(istemci!.adres, bas!, d);
        rethrow;
      }
      for (final i in gonderilecek) {
        kayitZamanlari.remove(i.islemId);
      }
      return _bitir(c, rapor: rapor, otomatik: otomatik);
    } finally {
      senkronSurerken = false;
      notifyListeners();
    }
  }

  SenkronGeriBildirimi _bitir(Cihaz c, {String? kod, SenkronRaporu? rapor, required bool otomatik}) {
    final sonuc = SenkronGeriBildirimi(kod: kod, rapor: rapor, otomatik: otomatik, sonrakiDeneme: c.sonrakiDeneme);
    // Otomatik denemenin "henüz erken" cevabı ekrandaki son sonucu ezmesin.
    if (!(otomatik && kod == Kod.erkenDeneme)) sonSenkron = sonuc;
    _yenidenDenemeyiZamanla(c);
    notifyListeners();
    return sonuc;
  }

  /// Modülün belirlediği sonraki deneme zamanında, bekleyen işlem varsa yeniden dener.
  void _yenidenDenemeyiZamanla(Cihaz c) {
    _yenidenDeneme?.cancel();
    if (c.bekleyen.isEmpty || c.sonrakiDeneme == 0) return;
    final kalan = c.sonrakiDeneme - simZaman;
    _yenidenDeneme = Timer(Duration(seconds: kalan < 0 ? 0 : kalan), () => otomatikSenkron());
  }

  @override
  void dispose() {
    _agAboneligi?.cancel();
    _pilZamanlayici?.cancel();
    _yenidenDeneme?.cancel();
    super.dispose();
  }
}

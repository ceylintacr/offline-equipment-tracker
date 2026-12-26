// Yerel veri tabanı (atomik yazım, kalıcılık) ve uçtan uca senkronizasyon testleri.
// Sunucu, modüldeki gerçek `Sunucu` nesnesidir; HTTP katmanı MockClient ile taklit edilir.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equipment_app/controller/tablet_controller.dart';
import 'package:equipment_app/data/device_sensors.dart';
import 'package:equipment_app/data/server_client.dart';
import 'package:equipment_app/data/local_store.dart';
import 'package:sync_engine/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class SahteAlgilayici implements CihazAlgilayici {
  SahteAlgilayici([this.baslangicAgi = Ag.wifi]);
  final String baslangicAgi;
  @override
  Future<String> ag() async => baslangicAgi;
  @override
  Stream<String> get agDegisimleri => const Stream.empty();
  @override
  Future<int> pil() async => 100;
}

class SurecOldu implements Exception {}

late Directory gecici;
late Baslangic bas;
late Sunucu sunucu;

const adres = 'http://test';

MockClient sahteHttp() => MockClient((istek) async {
      if (istek.url.path == '/baslangic') return http.Response(jsonEncode(bas.ham), 200);
      final govde = jsonDecode(istek.body) as Map<String, dynamic>;
      final islemler = [for (final i in govde['islemler'] as List) Islem.fromJson(i as Map<String, dynamic>)];
      return http.Response(jsonEncode(sunucu.senkron(islemler).toJson()), 200);
    });

Future<YerelDepo> depoAc(String ad) => YerelDepo.ac(fabrika: databaseFactoryFfi, yol: '${gecici.path}/$ad.db');

/// Bir tablet uygulamasını "açar". [surecSonlandir] yazım sırasında kapanmayı taklit eder.
Future<TabletDenetleyici> uygulamaAc(String ad, {Future<void> Function()? surecSonlandir, String ag = Ag.wifi}) async {
  final d = TabletDenetleyici(
    depo: await depoAc(ad),
    algilayici: SahteAlgilayici(ag),
    surecSonlandir: surecSonlandir,
    istemciUret: (a) => SunucuIstemcisi(a, istemci: sahteHttp()),
  );
  await d.baslat();
  await d.acilisIslemleri;
  return d;
}

Future<void> uygulamaKapat(TabletDenetleyici d) async {
  d.dispose();
  await d.depo.kapat();
}

void main() {
  sqfliteFfiInit();

  setUp(() {
    gecici = Directory.systemTemp.createTempSync('ekipman_test');
    bas = Baslangic.fromJson(
      jsonDecode(File('../scenarios/00_example/start.json').readAsStringSync()) as Map<String, dynamic>,
    );
    sunucu = Sunucu(bas);
  });

  tearDown(() => gecici.deleteSync(recursive: true));

  Future<TabletDenetleyici> kur(String cihazId) async {
    final d = await uygulamaAc(cihazId);
    await d.cihazSec(adres, bas, cihazId);
    return d;
  }

  test('işlem, saat ve sayaç kapanıp açılınca korunur; hata sayısı sıfırlanır', () async {
    var d = await kur('T1');
    d.agAyarla(Ag.yok);
    expect((await d.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E1-18', 'kullanici': 'u1'})).basarili, isTrue);
    expect((await d.islemYap({'tur': Tur.tuket, 'malzeme': 'M1', 'adet': 1})).basarili, isTrue);
    expect((await d.senkronEt())!.kod, Kod.baglantiYok);
    expect(d.cihaz!.hataSayisi, 1);
    await uygulamaKapat(d);

    // Ağ yokken yeniden aç: açılıştaki otomatik deneme BAGLANTI_YOK alır.
    d = await uygulamaAc('T1', ag: Ag.yok);
    final c = d.cihaz!;
    expect(c.hataSayisi, 1, reason: 'kapanmadan önceki hata sayısı (1) sıfırlanmış, yeni deneme 1 yapmış olmalı');
    expect(c.id, 'T1');
    expect(c.saat, 2);
    expect(c.sayac, 2);
    expect(c.bekleyen.map((i) => i.islemId), ['T1-1', 'T1-2']);
    expect(c.yerelGorunum().envanter.ekipmanlar['E1'], 'u1');
    await uygulamaKapat(d);
  });

  test('yazım sırasında kapanma: işlem, saat ve sayaç hiç yazılmaz', () async {
    var d = await kur('T1');
    await d.islemYap({'tur': Tur.tuket, 'malzeme': 'M1', 'adet': 1});
    await uygulamaKapat(d);

    d = await uygulamaAc('T1', surecSonlandir: () async => throw SurecOldu());
    d.kapanmaAyarla(true);
    await expectLater(d.islemYap({'tur': Tur.tuket, 'malzeme': 'M1', 'adet': 1}), throwsA(isA<SurecOldu>()));
    await uygulamaKapat(d);

    d = await uygulamaAc('T1');
    expect(d.cihaz!.bekleyen, isEmpty, reason: 'açılıştaki otomatik senkron T1-1\'i göndermiş olmalı');
    expect(d.cihaz!.saat, 1);
    expect(d.cihaz!.sayac, 1);
    final g = await d.islemYap({'tur': Tur.tuket, 'malzeme': 'M1', 'adet': 1});
    expect(g.islem!.islemId, 'T1-2', reason: 'yarım kalan işlem sayacı artırmamalı');
    expect(g.islem!.saat, 2);
    await uygulamaKapat(d);
  });

  test('yanıt kaybı: sunucu işler, cihaz değişmez; tekrar gönderimde tekrar sayılır', () async {
    final d = await kur('T2');
    await d.islemYap({'tur': Tur.tuket, 'malzeme': 'M1', 'adet': 1});
    d.yanitKaybiAyarla(true);
    expect((await d.senkronEt())!.kod, Kod.yanitKaybi);
    expect(sunucu.kayit.map((k) => k.islem.islemId), ['T2-1']);
    expect(d.cihaz!.bekleyen.length, 1);
    expect((await d.senkronEt())!.kod, Kod.erkenDeneme);

    d.yanitKaybiAyarla(false);
    d.cihaz!.sonrakiDeneme = 0; // 5 sn beklemek yerine
    final r = (await d.senkronEt())!.rapor!;
    expect([r.gonderilen, r.tekrar, r.kalan], [0, 1, 0]);
    await uygulamaKapat(d);
  });

  test('geri alma: T1-2 başka cihazın senkronunda reddedilince T1 bunu kendi senkronunda görür', () async {
    final t1 = await kur('T1');
    final t3 = await kur('T3');
    t3.agAyarla(Ag.yok);
    await t3.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E2-19', 'kullanici': 'u3'});
    await t1.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E1-18', 'kullanici': 'u1'});
    expect((await t1.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E2-91', 'kullanici': 'u2'})).kod, Kod.qrGecersiz);
    await t1.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E2-19', 'kullanici': 'u2'});
    expect((await t1.senkronEt())!.rapor!.gonderilen, 2);

    // T3'ün bağlantısı gelince otomatik senkron olur.
    t3.agAyarla(Ag.wifi);
    await pumpEventQueue();
    while (t3.senkronSurerken) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final r3 = t3.sonSenkron!.rapor!;
    expect(t3.sonSenkron!.otomatik, isTrue);
    expect(r3.degisenler.map((k) => '${k.islem.islemId} ${k.sonuc.kod}'), ['T1-2 ZATEN_ODUNCTE']);

    final r1 = (await t1.senkronEt())!.rapor!;
    expect(r1.degisenler, isEmpty, reason: 'sunucuya göre değişiklik T3\'ün senkronunda oldu');
    expect(r1.geriAlinanlar.map((k) => '${k.islem.islemId} ${k.sonuc.kod}'), ['T1-2 ZATEN_ODUNCTE']);
    expect(t1.cihaz!.yerelGorunum().envanter.ekipmanlar['E2'], 'u3');

    await uygulamaKapat(t1);
    await uygulamaKapat(t3);
  });
}

// Ekran görüntüleri: gerçek modül, gerçek SQLite ve örnek senaryodaki geri alma durumuyla
// telefon ve tablet boyutlarında ana ekranları üretir (README için).
//
//   flutter test tool/screenshots_test.dart --update-goldens
//
// Çıktılar: tool/out/*.png
import 'dart:convert';
import 'dart:io';

import 'package:equipment_app/main.dart';
import 'package:equipment_app/controller/tablet_controller.dart';
import 'package:equipment_app/data/device_sensors.dart';
import 'package:equipment_app/data/server_client.dart';
import 'package:equipment_app/data/local_store.dart';
import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Algilayici implements CihazAlgilayici {
  @override
  Future<String> ag() async => Ag.mobil;
  @override
  Stream<String> get agDegisimleri => const Stream.empty();
  @override
  Future<int> pil() async => 64;
}

Future<void> _fontYukle(String aile, List<String> dosyalar) async {
  final y = FontLoader(aile);
  for (final f in dosyalar) {
    if (File(f).existsSync()) y.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await y.load();
}

void main() {
  sqfliteFfiInit();

  late Directory gecici;
  late TabletDenetleyici d;

  setUpAll(() async {
    const w = r'C:\Windows\Fonts';
    await _fontYukle('Roboto', ['$w\\segoeui.ttf', '$w\\seguisb.ttf', '$w\\segoeuib.ttf']);
    await _fontYukle('MaterialIcons', [
      '${Platform.environment['FLUTTER_ROOT'] ?? r'C:\src\flutter'}\\bin\\cache\\artifacts\\material_fonts\\MaterialIcons-Regular.otf',
    ]);
  });

  /// T1 tableti: örnek senaryonun geri alma anını ve bekleyen işlemleri içeren durum.
  Future<void> hazirla(WidgetTester tester) async {
    // Testlerde gölgeler bulanıksız çizilir; ekran görüntüsü gerçeğe benzesin diye açılır.
    debugDisableShadows = false;
    await tester.runAsync(() async {
      gecici = Directory.systemTemp.createTempSync('ekipman_goruntu');
      final bas = Baslangic.fromJson(
        jsonDecode(File('../scenarios/00_example/start.json').readAsStringSync()) as Map<String, dynamic>,
      );
      final sunucu = Sunucu(bas);
      final istemci = MockClient((istek) async {
        if (istek.url.path == '/baslangic') return http.Response(jsonEncode(bas.ham), 200);
        final g = jsonDecode(istek.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(sunucu.senkron([for (final i in g['islemler'] as List) Islem.fromJson(i)]).toJson()),
          200,
        );
      });
      d = TabletDenetleyici(
        depo: await YerelDepo.ac(fabrika: databaseFactoryFfi, yol: '${gecici.path}/t1.db'),
        algilayici: _Algilayici(),
        istemciUret: (a) => SunucuIstemcisi(a, istemci: istemci),
      );
      await d.baslat();
      await d.cihazSec('http://sunucu', bas, 'T1');
      await d.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E1-18', 'kullanici': 'u1'});
      await d.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E2-19', 'kullanici': 'u2'});
      d.agAyarla(Ag.wifi);
      await d.senkronEt();
      // Çevrimdışı T3'ün daha küçük saatli işlemi sunucuya ulaşır.
      sunucu.senkron([
        const Islem(islemId: 'T3-1', cihaz: 'T3', saat: 1, tur: Tur.odunc, ekipman: 'E2', kullanici: 'u3'),
      ]);
      await d.islemYap({'tur': Tur.stokEkle, 'malzeme': 'M2', 'adet': 5});
      d.cihaz!.sonrakiDeneme = 0;
      await d.senkronEt(); // T1-2 geri alınır
      await d.islemYap({'tur': Tur.tuket, 'malzeme': 'M1', 'adet': 1});
      d.agAyarla(null);
    });
  }

  Future<void> boyut(WidgetTester tester, Size s) async {
    tester.view.physicalSize = s * 2;
    tester.view.devicePixelRatio = 2;
  }

  Future<void> temizle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    d.dispose();
    await tester.runAsync(() async {
      await d.depo.kapat();
      gecici.deleteSync(recursive: true);
    });
    tester.view.reset();
    debugDisableShadows = true;
  }

  testWidgets('telefon', (tester) async {
    await hazirla(tester);
    await boyut(tester, const Size(412, 892));
    await tester.pumpWidget(EkipmanUygulamasi(denetleyici: d));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_ana.png'));

    await tester.tap(find.text('Hareketler'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_hareketler.png'));

    await tester.tap(find.text('Zaman çizgisi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(RegExp(r'^T1-2 ')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_zaman_cizgisi.png'));

    await tester.tap(find.text('QR okut'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_qr_okuma.png'));

    await tester.tap(find.text('EKP-E1-91'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_qr_hatali.png'));

    await tester.tap(find.text('EKP-E3-20'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_odunc.png'));

    await tester.tap(find.text('İade al').first);
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_iade.png'));
    await temizle(tester);
  });

  testWidgets('telefon malzeme ve deneme paneli', (tester) async {
    await hazirla(tester);
    await boyut(tester, const Size(412, 892));
    await tester.pumpWidget(EkipmanUygulamasi(denetleyici: d));
    await tester.pumpAndSettle();
    // Ödünç bileti: son işlem ödünç olunca ana ekranda bilet görünür.
    await tester.runAsync(() => d.islemYap({'tur': Tur.odunc, 'qr': 'EKP-E3-20', 'kullanici': 'u1'}));
    d.bildirimleriKapat(senkron: true);
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_bilet.png'));

    await tester.tap(find.text('Malzeme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLA filament makarası'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_malzeme.png'));
    Navigator.of(tester.element(find.text('Tüket'))).pop();
    await tester.pumpAndSettle();

    d.agAyarla(Ag.yok);
    d.kapanmaAyarla(true);
    await tester.tap(find.byTooltip('Deneme paneli'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/telefon_deneme.png'));
    await temizle(tester);
  });

  testWidgets('tablet', (tester) async {
    await hazirla(tester);
    await boyut(tester, const Size(1280, 800));
    await tester.pumpWidget(EkipmanUygulamasi(denetleyici: d));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/tablet_ana.png'));

    await tester.tap(find.text('Zaman çizgisi'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/tablet_zaman_cizgisi.png'));
    await temizle(tester);
  });
}

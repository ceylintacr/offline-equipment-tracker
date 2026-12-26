// Arayüz akışı: kullanıcının dokunuşlarıyla (deneme paneli, QR, senkron düğmesi) uçtan uca test.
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
  Future<String> ag() async => Ag.wifi;
  @override
  Stream<String> get agDegisimleri => const Stream.empty();
  @override
  Future<int> pil() async => 100;
}

Future<void> _fontYukle(String aile, List<String> dosyalar) async {
  final y = FontLoader(aile);
  for (final f in dosyalar) {
    y.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await y.load();
}

void main() {
  sqfliteFfiInit();

  // Test ortamının varsayılan yazı tipi (Ahem) çok geniş olduğundan gerçek yazı tipi yüklenir.
  setUpAll(() async {
    // Flutter'ın yanında gelen dosyalar her işletim sisteminde aynıdır.
    final k = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _fontYukle('Roboto', ['$k/Roboto-Regular.ttf', '$k/Roboto-Medium.ttf', '$k/Roboto-Bold.ttf']);
  });

  late Directory gecici;
  late TabletDenetleyici d;
  late int senkronIstegi;

  Future<void> hazirla(WidgetTester tester, Size boyut) async {
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 1;
    senkronIstegi = 0;
    await tester.runAsync(() async {
      gecici = Directory.systemTemp.createTempSync('ekipman_akis');
      final bas = Baslangic.fromJson(
        jsonDecode(File('../scenarios/00_example/start.json').readAsStringSync()) as Map<String, dynamic>,
      );
      final sunucu = Sunucu(bas);
      final istemci = MockClient((istek) async {
        if (istek.url.path == '/baslangic') return http.Response(jsonEncode(bas.ham), 200);
        senkronIstegi++;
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
    });
    await tester.pumpWidget(EkipmanUygulamasi(denetleyici: d));
    await tester.pumpAndSettle();
  }

  Future<void> temizle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    d.dispose();
    await tester.runAsync(() async {
      await d.depo.kapat();
      gecici.deleteSync(recursive: true);
    });
    tester.view.reset();
  }

  for (final (ad, boyut) in [('tablet', const Size(1280, 800)), ('telefon', const Size(412, 892))]) {
    testWidgets('$ad: ağ elle Yok yapılınca senkron BAGLANTI_YOK verir, istek gitmez', (tester) async {
      await hazirla(tester, boyut);

      // Deneme paneli → Ağ: Yok → paneli kapat.
      await tester.tap(find.byTooltip('Deneme paneli'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yok'));
      await tester.pumpAndSettle();
      expect(d.agElle, Ag.yok);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      // QR okut → E3 → Ayşe Kaya.
      await tester.tap(find.text('QR okut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('EKP-E3-20'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.textContaining('Ayşe'));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
      expect(d.cihaz!.bekleyen.map((i) => i.islemId), ['T1-1']);

      // Senkronize et.
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Sunucuyla eşitle'));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      expect(d.sonSenkron?.kod, Kod.baglantiYok);
      expect(senkronIstegi, 0, reason: 'ağ yokken sunucuya istek gitmemeli');
      expect(find.textContaining('Ağ bağlantısı yok'), findsOneWidget);
      expect(d.cihaz!.hataSayisi, 1);

      await temizle(tester);
    });
  }
}

// Kullanım: dart run bin/server.dart [start.json] [--port 8080]
//
// Uç noktalar (ikisi de yalnızca modülü çağırır):
//   GET  /baslangic  -> başlangıç dosyasının içeriği
//   POST /senkron    -> gövde {"cihaz": "T1", "islemler": [...]}, yanıt SenkronYaniti
//   GET  /sorgu      -> sunucu kaydının durumu (demo ve hata ayıklama için)
//
// Sunucu kaydı bellekte tutulur. Dart tek iş parçacıklı olduğundan her istek
// bütünüyle işlenir; iki senkronizasyon birbirine karışmaz.
import 'dart:convert';
import 'dart:io';

import 'package:sync_engine/sync_engine.dart';

Future<void> main(List<String> args) async {
  var dosya = '../scenarios/00_example/start.json';
  var port = 8080;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--port' && i + 1 < args.length) {
      port = int.parse(args[++i]);
    } else {
      dosya = args[i];
    }
  }

  var metin = File(dosya).readAsStringSync(encoding: utf8);
  if (metin.startsWith('﻿')) metin = metin.substring(1);
  final bas = Baslangic.fromJson((jsonDecode(metin) as Map).cast<String, dynamic>());
  final sunucu = Sunucu(bas);

  final http = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('Sunucu çalışıyor, port $port. Başlangıç dosyası: $dosya');
  for (final ag in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
    for (final a in ag.addresses) {
      stdout.writeln('  http://${a.address}:$port  (${ag.name})');
    }
  }
  stdout.writeln('  Android emülatöründen: http://10.0.2.2:$port');

  await for (final istek in http) {
    try {
      await _isle(istek, bas, sunucu);
    } catch (e) {
      stderr.writeln('Hata: $e');
      await _yanit(istek, HttpStatus.badRequest, {'hata': e.toString()});
    }
  }
}

Future<void> _isle(HttpRequest istek, Baslangic bas, Sunucu sunucu) async {
  final yol = istek.uri.path;
  if (istek.method == 'GET' && yol == '/baslangic') {
    return _yanit(istek, HttpStatus.ok, bas.ham);
  }
  if (istek.method == 'POST' && yol == '/senkron') {
    final govde = (jsonDecode(await utf8.decodeStream(istek)) as Map).cast<String, dynamic>();
    final islemler = [
      for (final i in govde['islemler'] as List? ?? const []) Islem.fromJson((i as Map).cast<String, dynamic>())
    ];
    final yanit = sunucu.senkron(islemler);
    stdout.writeln('[${DateTime.now().toIso8601String().substring(11, 19)}] '
        'senkron ${govde['cihaz'] ?? '?'}: gonderilen ${yanit.gonderilen}, tekrar ${yanit.tekrar}, '
        'kayit ${yanit.kayit.length}, degisen ${yanit.degisenler.length}');
    return _yanit(istek, HttpStatus.ok, yanit.toJson());
  }
  if (istek.method == 'GET' && yol == '/sorgu') {
    return _yanit(istek, HttpStatus.ok, sunucu.sorgu());
  }
  return _yanit(istek, HttpStatus.notFound, {'hata': 'Bilinmeyen uç nokta: ${istek.method} $yol'});
}

Future<void> _yanit(HttpRequest istek, int kod, Object govde) async {
  istek.response
    ..statusCode = kod
    ..headers.contentType = ContentType.json
    ..add(utf8.encode(jsonEncode(govde)));
  await istek.response.close();
}

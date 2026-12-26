/// Sunucunun iki uç noktasına HTTP ile bağlanan istemci.
library;

import 'dart:convert';

import 'package:sync_engine/sync_engine.dart';
import 'package:http/http.dart' as http;

class SunucuHatasi implements Exception {
  SunucuHatasi(this.mesaj);
  final String mesaj;
  @override
  String toString() => mesaj;
}

class SunucuIstemcisi {
  SunucuIstemcisi(String adres, {http.Client? istemci})
      : adres = adres.trim(),
        _taban = Uri.parse(adres.trim().endsWith('/') ? adres.trim() : '${adres.trim()}/'),
        _http = istemci ?? http.Client();

  final String adres;
  final Uri _taban;
  final http.Client _http;

  static const _zamanAsimi = Duration(seconds: 8);

  Future<Map<String, dynamic>> baslangicAl() async {
    final r = await _http.get(_taban.resolve('baslangic')).timeout(_zamanAsimi);
    return _coz(r);
  }

  Future<SenkronYaniti> senkron(String cihaz, List<Islem> islemler) async {
    final r = await _http
        .post(
          _taban.resolve('senkron'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({
            'cihaz': cihaz,
            'islemler': [for (final i in islemler) i.toJson()],
          }),
        )
        .timeout(_zamanAsimi);
    return SenkronYaniti.fromJson(_coz(r));
  }

  Map<String, dynamic> _coz(http.Response r) {
    if (r.statusCode != 200) throw SunucuHatasi('Sunucu ${r.statusCode} döndü');
    return (jsonDecode(utf8.decode(r.bodyBytes)) as Map).cast<String, dynamic>();
  }
}

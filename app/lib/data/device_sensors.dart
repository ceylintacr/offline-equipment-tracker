/// Ağ türünü ve pil düzeyini işletim sisteminden okur.
library;

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:sync_engine/sync_engine.dart';

/// Testlerde sahte algılayıcı verilebilsin diye arayüz.
abstract class CihazAlgilayici {
  Future<String> ag();
  Stream<String> get agDegisimleri;
  Future<int> pil();
}

class SistemAlgilayici implements CihazAlgilayici {
  final _baglanti = Connectivity();
  final _pil = Battery();

  /// Wi-Fi veya kablolu bağlantı WIFI, yalnızca hücresel bağlantı MOBIL sayılır.
  static String cevir(List<ConnectivityResult> r) {
    if (r.isEmpty || r.every((x) => x == ConnectivityResult.none)) return Ag.yok;
    if (r.contains(ConnectivityResult.wifi) || r.contains(ConnectivityResult.ethernet)) return Ag.wifi;
    if (r.contains(ConnectivityResult.mobile)) return Ag.mobil;
    return Ag.wifi;
  }

  @override
  Future<String> ag() async {
    try {
      return cevir(await _baglanti.checkConnectivity());
    } catch (_) {
      return Ag.wifi;
    }
  }

  @override
  Stream<String> get agDegisimleri => _baglanti.onConnectivityChanged.map(cevir);

  @override
  Future<int> pil() async {
    try {
      final d = await _pil.batteryLevel;
      return (d < 0 || d > 100) ? 100 : d; // pili olmayan masaüstü
    } catch (_) {
      return 100;
    }
  }
}

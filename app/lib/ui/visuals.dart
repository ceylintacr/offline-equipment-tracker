import 'package:flutter/material.dart';

/// Ekipman ve malzemelerin fotoğraf yerine geçen görselleri: yumuşak renkli bir zemin
/// üzerinde büyük bir ikon. Renk ve ikon adından/kimliğinden türetilir, böylece her
/// ekipman her ekranda aynı görünür.
const _tonlar = [
  Color(0xFFE8495A), // mercan
  Color(0xFF3B7DDD), // mavi
  Color(0xFF1F9D63), // yeşil
  Color(0xFFD9822B), // turuncu
  Color(0xFF7C4DDB), // mor
  Color(0xFF0E9C94), // camgöbeği
];

Color tonSec(String anahtar) => _tonlar[anahtar.codeUnits.fold(0, (a, c) => a * 31 + c) % _tonlar.length];

IconData ekipmanIkonu(String id, String ad) {
  final s = '${ad.toLowerCase()} ${id.toLowerCase()}';
  bool var_(List<String> k) => k.any(s.contains);
  if (var_(['vr', 'gözlü'])) return Icons.vrpano_outlined;
  if (var_(['raspberry', ' pi'])) return Icons.memory;
  if (var_(['stm', 'arduino', 'kart', 'esp'])) return Icons.developer_board;
  if (var_(['kamera', 'kam'])) return Icons.photo_camera_outlined;
  if (var_(['osilo', 'osc'])) return Icons.monitor_heart_outlined;
  if (var_(['yazıcı', '3d'])) return Icons.print_outlined;
  if (var_(['drone', 'iha'])) return Icons.flight_outlined;
  if (var_(['laptop', 'bilgisayar'])) return Icons.laptop_outlined;
  if (var_(['multimetre', 'ölç'])) return Icons.speed_outlined;
  return Icons.devices_other_outlined;
}

IconData malzemeIkonu(String id, String ad) {
  final s = '${ad.toLowerCase()} ${id.toLowerCase()}';
  if (s.contains('sd')) return Icons.sd_card_outlined;
  if (s.contains('filament')) return Icons.all_inclusive;
  if (s.contains('lehim')) return Icons.hardware_outlined;
  if (s.contains('kablo')) return Icons.cable_outlined;
  if (s.contains('pil')) return Icons.battery_charging_full_outlined;
  return Icons.inventory_2_outlined;
}

/// Yuvarlak köşeli, renkli zeminli görsel kutusu.
class Gorsel extends StatelessWidget {
  const Gorsel({super.key, required this.ikon, required this.ton, this.boyut, this.ikonBoyutu, this.yaricap = 16});

  final IconData ikon;
  final Color ton;
  final double? boyut;
  final double? ikonBoyutu;
  final double yaricap;

  @override
  Widget build(BuildContext context) {
    final acik = Theme.of(context).brightness == Brightness.light;
    final zemin = Color.lerp(ton, acik ? Colors.white : Colors.black, acik ? 0.86 : 0.62)!;
    final on = acik ? Color.lerp(ton, Colors.black, 0.15)! : Color.lerp(ton, Colors.white, 0.35)!;
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(yaricap)),
      child: LayoutBuilder(
        builder: (_, k) {
          final kisa = k.biggest.shortestSide.isFinite ? k.biggest.shortestSide : 48.0;
          return Center(child: Icon(ikon, color: on, size: ikonBoyutu ?? kisa * 0.42));
        },
      ),
    );
  }
}

import 'package:sync_engine/sync_engine.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'format.dart';
import 'symbols.dart';
import 'theme.dart';

/// Biniş kartı gibi bir ödünç bileti: solda ekipman, kişi ve işlemin izi; delikli
/// çizginin sağında ekipmanın QR koçanı. Ödünç ve iade işlemlerinde son işlem kartıdır.
class Bilet extends StatelessWidget {
  const Bilet({
    super.key,
    required this.islem,
    required this.bicim,
    required this.konum,
    this.kod,
    this.kapat,
  });

  final Islem islem;
  final Bicim bicim;
  final Konum konum;
  final String? kod;
  final VoidCallback? kapat;

  static const _kocan = 92.0;
  static const _centik = 9.0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final renk = konum.renk(context);
    final odunc = islem.tur == Tur.odunc;
    final b = bicim;
    final kenar = t.colorScheme.outlineVariant;

    final sol = Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Icon(odunc ? Icons.north_east : Icons.south_west, size: 14, color: renk),
          const SizedBox(width: 4),
          Text(
            odunc ? 'ÖDÜNÇ BİLETİ' : 'İADE FİŞİ',
            style: t.textTheme.labelSmall?.copyWith(color: renk, fontWeight: FontWeight.w800, letterSpacing: 1.2),
          ),
          const Spacer(),
          Text(islem.islemId,
              style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant, fontFeatures: rakamlar)),
          if (kapat != null)
            SizedBox(
              width: 28,
              height: 22,
              child: IconButton(
                padding: EdgeInsets.zero,
                iconSize: 16,
                onPressed: kapat,
                icon: const Icon(Icons.close),
                tooltip: 'Kapat',
              ),
            ),
        ]),
        const SizedBox(height: 2),
        Text(
          b.ekipman(islem.ekipman),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          odunc ? '${b.kullanici(islem.kullanici)} · ${_rol(b, islem.kullanici)}' : 'Rafa döndü',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        IzCubugu(konum, kod: kod),
      ]),
    );

    final kocan = SizedBox(
      width: _kocan,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          color: Colors.white, // QR her temada beyaz zemin üzerinde okunmalı
          padding: const EdgeInsets.all(3),
          child: QrImageView(
            data: qrUret(islem.ekipman!),
            size: 58,
            padding: EdgeInsets.zero,
            backgroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text('saat', style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant, height: 1)),
        Text(
          '${islem.saat}',
          style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontFeatures: rakamlar, height: 1.1),
        ),
      ]),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: ShapeDecoration(
        color: t.colorScheme.surface,
        shadows: golge(context),
        shape: _BiletSekli(kocan: _kocan, centik: _centik, kenar: BorderSide(color: kenar)),
      ),
      child: Stack(children: [
        Row(children: [Expanded(child: sol), kocan]),
        Positioned(
          top: _centik + 3,
          bottom: _centik + 3,
          right: _kocan,
          width: 1,
          child: CustomPaint(painter: _Delikler(kenar)),
        ),
      ]),
    );
  }

  static String _rol(Bicim b, String? kullanici) {
    final k = b.bas.kullanicilar[kullanici];
    return k == null ? '' : b.rol(k.rol);
  }
}

/// Köşeleri yuvarlak, koçan hizasında üstte ve altta yarım daire çentikli bilet.
class _BiletSekli extends ShapeBorder {
  const _BiletSekli({required this.kocan, required this.centik, this.kenar = BorderSide.none});

  final double kocan;
  final double centik;
  final BorderSide kenar;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(kenar.width);

  Path _yol(Rect r) {
    final x = r.right - kocan;
    final kutu = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)));
    final centikler = Path()
      ..addOval(Rect.fromCircle(center: Offset(x, r.top), radius: centik))
      ..addOval(Rect.fromCircle(center: Offset(x, r.bottom), radius: centik));
    return Path.combine(PathOperation.difference, kutu, centikler);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _yol(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _yol(rect.deflate(kenar.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (kenar.style == BorderStyle.none) return;
    canvas.drawPath(_yol(rect), kenar.toPaint());
  }

  @override
  ShapeBorder scale(double t) => _BiletSekli(kocan: kocan, centik: centik * t, kenar: kenar.scale(t));
}

/// Bileti koçandan ayıran kesik çizgi.
class _Delikler extends CustomPainter {
  _Delikler(this.renk);

  final Color renk;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = renk
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var y = 0.0; y < size.height; y += 7) {
      canvas.drawLine(Offset(0, y), Offset(0, (y + 3.5).clamp(0, size.height)), p);
    }
  }

  @override
  bool shouldRepaint(_Delikler eski) => eski.renk != renk;
}

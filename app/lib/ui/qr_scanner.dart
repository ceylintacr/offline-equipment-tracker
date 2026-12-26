import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Kamerası olan platformlarda QR okunabilir; masaüstünde metin elle girilir.
bool get kameraVar => Platform.isAndroid || Platform.isIOS;

/// Gömülü kamera görünümü. Her okunan QR metnini [okundu] ile bildirir; aynı kod
/// kamera önünde dururken tekrar tekrar bildirilmez.
class KameraGorunumu extends StatefulWidget {
  const KameraGorunumu({super.key, required this.okundu});

  final ValueChanged<String> okundu;

  @override
  State<KameraGorunumu> createState() => _KameraGorunumuState();
}

class _KameraGorunumuState extends State<KameraGorunumu> {
  String? _son;
  DateTime _sonZaman = DateTime(0);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(fit: StackFit.expand, children: [
        MobileScanner(
          onDetect: (yakalama) {
            final metin = yakalama.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
            if (metin == null) return;
            final simdi = DateTime.now();
            if (metin == _son && simdi.difference(_sonZaman) < const Duration(seconds: 3)) return;
            _son = metin;
            _sonZaman = simdi;
            widget.okundu(metin);
          },
        ),
        // Hedef çerçevesi
        Center(
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              border: Border.all(color: t.colorScheme.primaryContainer, width: 3),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ]),
    );
  }
}

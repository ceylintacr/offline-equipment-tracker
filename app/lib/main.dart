import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'ui/home_screen.dart';
import 'ui/setup_screen.dart';
import 'ui/theme.dart';
import 'controller/tablet_controller.dart';
import 'data/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Masaüstünde (geliştirme sırasında) SQLite FFI üzerinden çalışır.
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  final denetleyici = TabletDenetleyici(depo: await YerelDepo.ac());
  runApp(EkipmanUygulamasi(denetleyici: denetleyici));
  await denetleyici.baslat();
}

class EkipmanUygulamasi extends StatelessWidget {
  const EkipmanUygulamasi({super.key, required this.denetleyici});

  final TabletDenetleyici denetleyici;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ekipman',
      debugShowCheckedModeBanner: false,
      theme: tema(Brightness.light),
      darkTheme: tema(Brightness.dark),
      home: ListenableBuilder(
        listenable: denetleyici,
        builder: (context, _) => switch (denetleyici.asama) {
          Asama.yukleniyor => const Scaffold(body: Center(child: CircularProgressIndicator())),
          Asama.kurulum => KurulumEkrani(denetleyici: denetleyici),
          Asama.hazir => AnaEkran(denetleyici: denetleyici),
        },
      ),
    );
  }
}

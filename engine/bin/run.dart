// Kullanım: dart bin/run.dart start.json commands.jsonl > results.jsonl
import 'dart:convert';
import 'dart:io';

// Göreli içe aktarma: paket çözümlemesi (pub get) gerektirmeden çalışsın diye.
import '../lib/sync_engine.dart';

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('Kullanım: run start.json commands.jsonl > results.jsonl');
    exit(64);
  }

  final bas = Baslangic.fromJson((jsonDecode(_oku(args[0])) as Map).cast<String, dynamic>());
  final sim = Simulasyon(bas);
  final cikti = StringBuffer();

  var no = 0;
  for (final satir in LineSplitter.split(_oku(args[1]))) {
    if (satir.trim().isEmpty) continue;
    no++;
    Map<String, dynamic> sonuc;
    Object? komut;
    try {
      final k = (jsonDecode(satir) as Map).cast<String, dynamic>();
      komut = k['komut'];
      sonuc = sim.calistir(k, no);
    } catch (e) {
      stderr.writeln('Komut $no işlenemedi: $e');
      sonuc = {'no': no, 'komut': komut, 'durum': 'RED', 'kod': 'HATA'};
    }
    cikti.writeln(jsonEncode(sonuc));
  }

  stdout.add(utf8.encode(cikti.toString()));
}

String _oku(String yol) {
  final s = File(yol).readAsStringSync(encoding: utf8);
  return s.startsWith('﻿') ? s.substring(1) : s;
}

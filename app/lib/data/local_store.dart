/// Yerel veri tabanı. Uygulama kapanınca korunması gerekenler burada tutulur:
/// bekleyen işlemler, bilinen kayıt, saat ve işlem sayacı. Birlikte değişmesi gereken
/// her şey tek bir transaction içinde yazılır (atomik yazım).
library;

import 'package:sync_engine/sync_engine.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Veri tabanından okunan kalıcı cihaz durumu.
class KaliciDurum {
  const KaliciDurum({
    required this.cihazId,
    required this.saat,
    required this.sayac,
    required this.bekleyen,
    required this.bilinenKayit,
  });

  final String cihazId;
  final int saat;
  final int sayac;
  final List<Islem> bekleyen;
  final List<KayitliIslem> bilinenKayit;
}

class YerelDepo {
  YerelDepo._(this._db);

  final Database _db;

  static const _surum = 1;

  /// Şema. `cihaz` tablosu tek satırlıdır (id = 1).
  static const sema = [
    '''CREATE TABLE ayar (
         anahtar TEXT PRIMARY KEY,
         deger   TEXT NOT NULL)''',
    '''CREATE TABLE cihaz (
         id       INTEGER PRIMARY KEY CHECK (id = 1),
         cihaz_id TEXT    NOT NULL,
         saat     INTEGER NOT NULL,
         sayac    INTEGER NOT NULL)''',
    '''CREATE TABLE bekleyen (
         sira          INTEGER PRIMARY KEY AUTOINCREMENT,
         islem_id      TEXT    NOT NULL UNIQUE,
         cihaz         TEXT    NOT NULL,
         saat          INTEGER NOT NULL,
         tur           TEXT    NOT NULL,
         ekipman       TEXT,
         kullanici     TEXT,
         malzeme       TEXT,
         adet          INTEGER,
         kayit_zamani  INTEGER NOT NULL)''',
    '''CREATE TABLE bilinen_kayit (
         sira      INTEGER PRIMARY KEY,
         islem_id  TEXT    NOT NULL UNIQUE,
         cihaz     TEXT    NOT NULL,
         saat      INTEGER NOT NULL,
         tur       TEXT    NOT NULL,
         ekipman   TEXT,
         kullanici TEXT,
         malzeme   TEXT,
         adet      INTEGER,
         durum     TEXT    NOT NULL,
         kod       TEXT)''',
  ];

  /// [fabrika] ve [yol] testlerde bellek içi ya da geçici veri tabanı için verilir.
  static Future<YerelDepo> ac({DatabaseFactory? fabrika, String? yol}) async {
    final f = fabrika ?? databaseFactory;
    final dosya = yol ?? p.join(await f.getDatabasesPath(), 'ekipman.db');
    final db = await f.openDatabase(
      dosya,
      options: OpenDatabaseOptions(
        version: _surum,
        onCreate: (db, _) async {
          for (final komut in sema) {
            await db.execute(komut);
          }
        },
      ),
    );
    return YerelDepo._(db);
  }

  Future<void> kapat() => _db.close();

  // ------------------------------------------------------------------ Ayarlar

  Future<String?> ayarOku(String anahtar) async {
    final r = await _db.query('ayar', where: 'anahtar = ?', whereArgs: [anahtar]);
    return r.isEmpty ? null : r.first['deger'] as String;
  }

  Future<void> ayarYaz(String anahtar, String deger) =>
      _db.insert('ayar', {'anahtar': anahtar, 'deger': deger}, conflictAlgorithm: ConflictAlgorithm.replace);

  // ------------------------------------------------------------------ Durum

  Future<KaliciDurum?> durumOku() async {
    final c = await _db.query('cihaz', where: 'id = 1');
    if (c.isEmpty) return null;
    final bekleyen = await _db.query('bekleyen', orderBy: 'sira');
    final bilinen = await _db.query('bilinen_kayit', orderBy: 'sira');
    return KaliciDurum(
      cihazId: c.first['cihaz_id'] as String,
      saat: c.first['saat'] as int,
      sayac: c.first['sayac'] as int,
      bekleyen: [for (final r in bekleyen) _islem(r)],
      bilinenKayit: [
        for (final r in bilinen) KayitliIslem(_islem(r), IslemSonucu(r['durum'] as String, r['kod'] as String?))
      ],
    );
  }

  /// Bekleyen işlemlerin kaydedilme zamanları (arayüzde göstermek için).
  Future<Map<String, DateTime>> kayitZamanlari() async {
    final r = await _db.query('bekleyen', columns: ['islem_id', 'kayit_zamani']);
    return {
      for (final s in r) s['islem_id'] as String: DateTime.fromMillisecondsSinceEpoch(s['kayit_zamani'] as int),
    };
  }

  /// Cihaz seçimi: önceki tüm veriyi siler ve yeni cihazı sıfırdan başlatır.
  Future<void> cihazSec({
    required String cihazId,
    required String baslangicJson,
    required String sunucuAdresi,
  }) =>
      _db.transaction((txn) async {
        for (final t in ['ayar', 'cihaz', 'bekleyen', 'bilinen_kayit']) {
          await txn.delete(t);
        }
        await txn.insert('ayar', {'anahtar': 'sunucu_adresi', 'deger': sunucuAdresi});
        await txn.insert('ayar', {'anahtar': 'baslangic', 'deger': baslangicJson});
        await txn.insert('cihaz', {'id': 1, 'cihaz_id': cihazId, 'saat': 0, 'sayac': 0});
      });

  /// Yeni işlem, saat ve sayaç tek bir atomik yazımla kaydedilir.
  ///
  /// [yazimSirasinda] demo içindir: işlem satırı yazıldıktan sonra, transaction
  /// tamamlanmadan çağrılır. Süreç burada sonlandırılırsa SQLite açılışta yarım
  /// kalan transaction'ı geri alır; işlem, saat ve sayaç hiç yazılmamış olur.
  Future<void> islemYaz(Islem islem, {required int yeniSayac, Future<void> Function()? yazimSirasinda}) =>
      _db.transaction((txn) async {
        await txn.insert('bekleyen', {..._satir(islem), 'kayit_zamani': DateTime.now().millisecondsSinceEpoch});
        await txn.update('cihaz', {'saat': islem.saat, 'sayac': yeniSayac}, where: 'id = 1');
        if (yazimSirasinda != null) await yazimSirasinda();
      });

  /// Başarılı senkronizasyonun sonucu tek bir atomik yazımla kaydedilir.
  Future<void> senkronYaz({
    required Iterable<String> gonderilenIdler,
    required List<KayitliIslem> bilinenKayit,
    required int saat,
  }) =>
      _db.transaction((txn) async {
        final b = txn.batch();
        for (final id in gonderilenIdler) {
          b.delete('bekleyen', where: 'islem_id = ?', whereArgs: [id]);
        }
        b.delete('bilinen_kayit');
        for (var i = 0; i < bilinenKayit.length; i++) {
          final k = bilinenKayit[i];
          b.insert('bilinen_kayit', {
            'sira': i,
            ..._satir(k.islem),
            'durum': k.sonuc.durum,
            'kod': k.sonuc.kod,
          });
        }
        b.update('cihaz', {'saat': saat}, where: 'id = 1');
        await b.commit(noResult: true);
      });

  // ------------------------------------------------------------------ Dönüşüm

  static Map<String, Object?> _satir(Islem i) => {
        'islem_id': i.islemId,
        'cihaz': i.cihaz,
        'saat': i.saat,
        'tur': i.tur,
        'ekipman': i.ekipman,
        'kullanici': i.kullanici,
        'malzeme': i.malzeme,
        'adet': i.adet,
      };

  static Islem _islem(Map<String, Object?> r) => Islem(
        islemId: r['islem_id'] as String,
        cihaz: r['cihaz'] as String,
        saat: r['saat'] as int,
        tur: r['tur'] as String,
        ekipman: r['ekipman'] as String?,
        kullanici: r['kullanici'] as String?,
        malzeme: r['malzeme'] as String?,
        adet: r['adet'] as int?,
      );
}

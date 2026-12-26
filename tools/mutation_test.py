"""Motora bilerek küçük hatalar ekler ve senaryoların her birini yakalayıp yakalamadığına bakar.

python tools/mutation_test.py

Her hata motorun geçici bir kopyasında denenir, asıl koda dokunulmaz.
"""
import shutil
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from run_scenarios import KOK, derle, hatalar, klasorler

AYNI_ANDA = 4

# (dosya, eski, yeni, açıklama)
MUTASYONLAR = [
    ("rules.dart", ".toString().padLeft(2, '0')", ".toString()",
     "Tek haneli kontrol hanesinin başına sıfır konmaması"),
    ("rules.dart", "toplam % 100", "toplam % 10",
     "Kontrol hanesinin 100 yerine 10'a göre hesaplanması"),
    ("rules.dart", "bas.cihazNo(a.cihaz).compareTo(bas.cihazNo(b.cihaz))", "a.cihaz.compareTo(b.cihaz)",
     "Eşit saatte cihaz numarası yerine cihaz adına göre sıralama"),
    ("rules.dart", "final s = a.saat.compareTo(b.saat);", "final s = b.saat.compareTo(a.saat);",
     "Toplam sıranın saate göre ters kurulması"),
    ("rules.dart", ">= bas.rolLimiti(rol)", "> bas.rolLimiti(rol)",
     "Rol sınırında bir fazla ödünç verilmesi"),
    ("rules.dart", "stok[i.malzeme]! < i.adet!", "stok[i.malzeme]! <= i.adet!",
     "Stoğun tamamının tüketilememesi"),
    ("rules.dart", "if (kod == null) _uygula(i);", "_uygula(i);",
     "Reddedilen işlemin de durumu değiştirmesi"),
    ("device.dart", "if (!bilinenIdler.contains(i.islemId)) i,", "i,",
     "Yanıt kaybından sonra işlemin yerel görünümde iki kez sayılması"),
    ("device.dart", "final kod = yerelGorunum().envanter.denetle(islem);",
     "final kod = Envanter.baslangic(bas).denetle(islem);",
     "Yerel görünüm yerine başlangıç durumuna göre denetleme"),
    ("device.dart", "? bekleyen.take(math.max(0, bas.ayarlar.mobilPaket)).toList()", "? List.of(bekleyen)",
     "Mobil veride paket sınırının uygulanmaması"),
    ("device.dart", "if (simZaman < sonrakiDeneme)", "if (simZaman <= sonrakiDeneme)",
     "Sonraki deneme anının da erken sayılması"),
    ("device.dart", "for (var k = 1; k < hata", "for (var k = 0; k < hata",
     "Üstel beklemenin bir adım kayması"),
    ("device.dart", "return math.min(b, ust);", "return b;",
     "Beklemede üst sınırın uygulanmaması"),
    ("device.dart", "if (pil < bas.ayarlar.pilEsigi)", "if (pil <= bas.ayarlar.pilEsigi)",
     "Pil tam eşikteyken senkronun reddedilmesi"),
    ("device.dart", "    acik = false;\n    hataSayisi = 0;", "    acik = false;",
     "Kapanınca hata sayısının sıfırlanmaması"),
    ("device.dart", "saat = math.max(saat, enBuyukSaat);", "saat = enBuyukSaat;",
     "Senkrondan sonra saatin maks() yerine kayıttan alınması"),
    ("server.dart", "if (_idler.add(i.islemId)) {", "if (_idler.add(i.islemId) || true) {",
     "Tekrar gönderilen işlemin kayda yeniden eklenmesi"),
    ("simulation.dart", "      c.agHatasi(zaman);\n      return (Kod.yanitKaybi", "      return (Kod.yanitKaybi",
     "Yanıt kaybının ağ hatası sayılmaması"),
]


def dene(mutasyon: tuple, gecici: Path) -> str:
    dosya, eski, yeni, _ = mutasyon
    kopya = Path(tempfile.mkdtemp(dir=gecici)) / "engine"
    shutil.copytree(KOK / "engine", kopya)
    yol = kopya / "lib" / "src" / dosya
    asil = yol.read_text(encoding="utf-8")
    if asil.count(eski) != 1:
        return "text not found"
    yol.write_text(asil.replace(eski, yeni), encoding="utf-8")
    exe = kopya / "engine.exe"
    if not derle(kopya, exe):
        return "did not compile"
    return ", ".join(k.name[:2] for k in klasorler() if hatalar(exe, k))


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    yakalanan = 0
    with tempfile.TemporaryDirectory() as g, ThreadPoolExecutor(AYNI_ANDA) as havuz:
        sonuclar = havuz.map(lambda m: dene(m, Path(g)), MUTASYONLAR)
        for (*_, aciklama), sonuc in zip(MUTASYONLAR, sonuclar):
            tamam = sonuc[:1].isdigit()
            yakalanan += tamam
            print(f"{'caught' if tamam else 'MISSED':8}{aciklama} [{sonuc}]", flush=True)
    print(f"{yakalanan} / {len(MUTASYONLAR)} caught")
    return 0 if yakalanan == len(MUTASYONLAR) else 1


if __name__ == "__main__":
    sys.exit(main())

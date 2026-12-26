# Çevrimdışı Ekipman Takibi

[![Testler](https://github.com/ceylintacr/offline-equipment-tracker/actions/workflows/test.yml/badge.svg)](https://github.com/ceylintacr/offline-equipment-tracker/actions/workflows/test.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.44-0F857C)
![Dart](https://img.shields.io/badge/Dart-3-6B3FA0)
![SQLite](https://img.shields.io/badge/SQLite-yerel-C43E4E)

[English](README.md) · **Türkçe**

Laboratuvar ekipmanlarını ödünç vermek için, bağlantı yokken de çalışan bir tablet uygulaması. Her tablet yapılan işlemi önce kendinde saklıyor, sonra gönderiyor. İki tablet çevrimdışıyken aynı ekipmanı ödünç verse bile sonunda herkes aynı sonucu görüyor.

<p align="center"><img src="docs/demo.gif" alt="Çevrimdışıyken Raspberry Pi ödünç verme, sonra gönderme ve başka bir tablet önce verdiği için işlemin geri alınması" width="860"></p>

Demoda tablet çevrimdışıyken bir Raspberry Pi ödünç veriliyor. İkinci senkronda başka bir tabletin onu daha önce verdiği ortaya çıkıyor. İşlem geri alınıyor, zaman çizgisi de nedenini gösteriyor.

## Neler yapıyor

- **QR koduyla ödünç verme ve iade.** Kodlarda kontrol hanesi var, yanlış okunan kod kabul edilmiyor.
- **Çevrimdışı çalışma.** İşlemler önce cihaza kaydediliyor, gönderilene kadar orada bekliyor.
- **Tek bir sırada anlaşma.** İşlemler geç gelse bile bütün tabletler onları aynı şekilde sıralıyor.
- **Ne olduğunu gösterme.** Her işlemin cihazda mı, sunucuda mı, reddedilmiş mi olduğu görünüyor. Geri alınanların nedeni yazıyor.
- **Cihazı yormama.** Mobil veride küçük paketler gönderiyor, her ağ hatasından sonra daha uzun bekliyor, pil azken senkron yapmıyor.
- **Zor durumları deneme.** Deneme paneliyle ağı kesebilir, pili düşürebilir, sunucu yanıtını kaybedebilir ya da uygulamayı yazma sırasında kapatabilirsin.

Telefona ve tablete uyuyor, cihazın açık ya da koyu tema ayarını kullanıyor.

<p align="center">
  <img src="docs/phone.png" alt="Telefonda ana ekran" width="250">
  <img src="docs/lend.png" alt="Ekipmanı kimin alacağını seçme" width="250">
  <img src="docs/timeline.png" alt="Üç tabletteki işlemlerin zaman çizgisi" width="250">
</p>

## Çalıştırma

[Flutter](https://docs.flutter.dev/get-started/install) 3.44 veya üstü gerekiyor. Önce sunucuyu başlat:

```bash
cd server
dart pub get
dart run bin/server.dart
```

Sonra ikinci bir terminalde uygulamayı:

```bash
cd app
flutter pub get
flutter run
```

İlk açılışta sunucu adresini girip bunun hangi tablet olduğunu seçiyorsun. Android emülatörü bilgisayarına `http://10.0.2.2:8080` adresinden ulaşıyor. Aynı Wi-Fi'daki gerçek telefonda sunucunun yazdırdığı adresi kullan. Windows'ta Geliştirici Modu'nu açıp `flutter run -d windows` komutunu kullan.

Sunucu kayıtları bellekte tutuyor ve giriş istemiyor. Yalnızca güvendiğin bir ağda kullan.

## Tabletler nasıl anlaşıyor

1. Her cihazda, işlem yapıldıkça artan bir sayaç var. Her senkronda sunucununkine yetişiyor.
2. İşlemler bu sayaca göre sıralanıyor. Eşitlik olursa numarası küçük olan cihaz öne geçiyor.
3. Geç kalmış bir işlem gelince sunucu bütün listeyi baştan oynatıyor. Önceden geçerli olan bir işlem artık reddedilebiliyor, tersi de olabiliyor.
4. Her işlemin kendi kimliği var. Yanıt kaybolunca yeniden gönderilen işlem iki kez sayılmıyor.

## Klasörler

```
├── engine/       kurallar, sade Dart, arayüzü yok
├── server/       motoru HTTP üzerinden sunan küçük sunucu
├── app/          Flutter uygulaması
│   └── lib/
│       ├── data/         SQLite, sunucu istekleri, ağ ve pil
│       ├── controller/   motoru cihaza bağlayan katman
│       └── ui/           ekranlar
├── scenarios/    komutlar ve beklenen sonuçları
└── tools/        senaryoları çalıştıran betikler
```

Uygulama, sunucu ve senaryolar aynı motoru kullanıyor.

## Testler

```bash
python tools/run_scenarios.py     # motor için 9 senaryo
python tools/mutation_test.py     # tek tek 18 küçük hata ekliyor, hepsi yakalanmalı
cd app && flutter test            # veri tabanı, senkron ve ekranlar
```

## Lisans

[MIT](LICENSE)

# Gallery Cleaner

Ticari mobil galeri temizleme uygulaması. MVP 1: manuel swipe, geri alma, filtreleme, oturum devamı ve kullanıcı onaylı güvenli silme. MVP 2: cihaz üzerinde AI; bu repository başlangıç kapsamına dahil değil.

## Başlangıç
Flutter başlangıç uygulaması Android ve iOS için sade bir Gallery Cleaner ekranı açar. MVP 1 akışları geliştirme planındaki ilgili görevlerle eklenecek.

Projeyi Flutter 3.44.0 ve Dart 3.12.0 ile doğrulayın. Depo kökünde şu komutları çalıştırın.

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d DEVICE_ID
```

`DEVICE_ID` yerine `flutter devices` çıktısındaki hedef cihaz kimliğini yazın. Windows'ta Android SDK ve yetkilendirilmiş bir Android cihaz veya emülatör kullanın. iOS derleme ve çalıştırma için macOS ve Xcode gerekir.

Geliştirmeye özel geçici uygulama kimlikleri Android'de `test.gallerycleaner.gallery_cleaner`, iOS'ta `test.gallerycleaner.galleryCleaner`. Yayın öncesinde ekibin onayladığı kalıcı kimlikler kullanılmalı.

## Belgeler

- [Ürün gereksinimleri](docs/PRODUCT_REQUIREMENTS.md)
- [Teknik tasarım](docs/TECHNICAL_DESIGN.md)
- [Veritabanı](docs/DATABASE_DESIGN.md)
- [30 günlük backlog](docs/DEVELOPMENT_ROADMAP.md)
- [Ortam](docs/DEVELOPMENT_SETUP.md)
- [Test](docs/TEST_STRATEGY.md)
- [Yayın](docs/RELEASE_GUIDE.md)
- [Mimari kararlar](docs/adr/README.md)
- [Katkı kuralları](CONTRIBUTING.md)

- [ENG-02 başlangıç görevi](docs/DEVELOPMENT_ROADMAP.md#eng-02--repository-ve-başlangıç-uygulaması)

## ENG-05 Android galeri prototipi

Yalnız sentetik fixture albümünü kullanan izin ve thumbnail prototipi için [çalıştırma ve test adımları](docs/spikes/android-gallery.md). Normal uygulamadan ayrı olarak `flutter run --target lib/main_android_gallery_spike.dart -d DEVICE_ID` ile açılır.

## ENG-06 güvenli çöp kutusu prototipi

Yalnız üretilmiş tek fixture için debug test ekranı: `flutter run --debug --target lib/main_android_trash_spike.dart -d DEVICE_ID`. [Onay, iptal ve doğrulama adımları](docs/spikes/android-trash.md) uygulanır; kalıcı silme veya otomatik retry yoktur.

## ENG-08 izin ve uygulama yaşam döngüsü

Android izin mantığı ve davranış kapısı için ürün tasarımından ayrı teknik test girişi: `flutter run --debug --target lib/main_permission_probe.dart -d DEVICE_ID`. [Sınırlar, entegrasyon ve test adımları](docs/spikes/permission-lifecycle.md). Bu ekran medya okumaz veya silmez; ürün UI onayı yerine geçmez.

iOS izin geliştirmesi ve gerçek cihaz doğrulaması PM kararıyla ertelendi: sorumlu @cerentolunay, mevcut engel Mac/Xcode erişiminin olmaması. [ENG-07 / #8](https://github.com/cerentolunay/gallery-cleaner/issues/8) ortam/fizibiliteyi, [ENG-08 / #9](https://github.com/cerentolunay/gallery-cleaner/issues/9) izin adaptörünü takip eder. Android ilerleyebilir; iOS desteği henüz doğrulanmadı.

## Tasarım

[Spec](docs/design/UI_UX_DESIGN_SPEC.md) · [Prototip](docs/design/prototype/index.html) · [Teslim](docs/design/handoff.md) · [İnceleme](docs/design/review.md)

## ENG-09 galeri repository ve metadata

Gerçek fotoğraf metadata'sını domain portuna bağlayan Android adaptörü ve ayrı fixture doğrulama ekranı için [sözleşme, sınırlamalar ve test adımları](docs/spikes/gallery-repository.md). `flutter run --debug --target lib/main_gallery_repository_probe.dart -d DEVICE_ID`. Android tablette test edilecek; iOS desteği doğrulanmadı.

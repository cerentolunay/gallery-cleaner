# ENG-05: Android galeri erişim prototipi

Issue: [#6](https://github.com/cerentolunay/gallery-cleaner/issues/6). Bu çalışma üretim galeri adaptörü değildir; üretim metadata ve sayfalama işleri ENG-09/11 kapsamındadır.

## Çalıştırma

Depo Flutter 3.44.0 / Dart 3.12.0 ister. Mevcut normal giriş dosyası ve sentetik başlangıç ekranı korunur. Prototip yalnız açıkça seçilen girişle çalışır:

```powershell
flutter pub get --enforce-lockfile
flutter run --debug --target lib/main_android_gallery_spike.dart -d DEVICE_ID
```

`DEVICE_ID` yerel cihaz kimliğiyle değiştirilir; kimlik test kanıtına veya paylaşılan loga yazılmaz. Windows/web/iOS bu prototipin doğrulanmış hedefi değildir; Android dışındaki kaynak plugin çağırmadan genel hata döndürür.

## Yalnız sentetik test verisi

```powershell
python tools/create_eng05_fixtures.py build/eng05-fixtures
adb -d shell mkdir -p /sdcard/Pictures/GalleryCleaner_ENG05_Fixtures
Get-ChildItem -LiteralPath build/eng05-fixtures -Filter '*.png' | ForEach-Object {
  adb -d push $_.FullName ('/sdcard/Pictures/GalleryCleaner_ENG05_Fixtures/' + $_.Name)
  adb -d shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d ('file:///sdcard/Pictures/GalleryCleaner_ENG05_Fixtures/' + $_.Name)
}
```

Üretici beş adet geometrik, EXIF içermeyen PNG oluşturur; var olan çıktı dizinini ezmez. Yeni koşuda yeni çıktı dizini seçilebilir. Uygulama yalnız `GalleryCleaner_ENG05_Fixtures` albümünü ve `eng05_fixture_1.png`–`eng05_fixture_5.png` isimlerini kabul eder. Diğer albümlerin içerikleri veya orijinal dosyalar açılmaz. Albüm keşfi için erişilebilir albüm listesi alınır; liste gösterilmez veya loglanmaz. En fazla 50 fixture albüm kaydı incelenir, beş adet 192×192 thumbnail yüklenir; kimlik olarak yalnız sentetik dosya etiketi gösterilir. Bu sınır üretim filtresi veya güvenlik yetkilendirmesi yerine geçmez; test fixture'ları için ayrılmış albümdür.

## İzin sözleşmesi

- Android 12L/API 32 ve altında `READ_EXTERNAL_STORAGE` (maxSdkVersion=32).
- Android 13/API 33 ve üstünde yalnız `READ_MEDIA_IMAGES`.
- Android 14/API 34 ve üstünde `READ_MEDIA_VISUAL_USER_SELECTED`.
- Video, ses, konum, yazma, `MANAGE_MEDIA`, `MANAGE_EXTERNAL_STORAGE` ve eski storage fallback istenmez.
- İlk açılış mevcut izni sorgular; sistem penceresi yalnız kullanıcı “Request photo access” düğmesine bastığında açılır.
- `authorized`, `limited`, `denied`, `restricted` ve `unknown` ayrıdır. İzin varken erişilebilir fixture olmaması ayrı boş durumdur.
- Arka plana geçiş ve resume, eski provider durumunu geçersiz kılar. Kullanıcı ayarlardan döndüğünde izin tekrar sorgulanır; otomatik izin isteme yoktur.
- Thumbnail yüklemesi sırasında izin değişirse sonuçlar atılır. Gecikmiş eski istek yeni durumu ezmez.
- Plugin logları kapalıdır. Native hata mesajları saklanmaz/gösterilmez; genel `galleryUnavailable` döner.
- Silme API'si, DB, kalıcı metadata veya native dosya yolu kullanılmaz.

## Manuel doğrulama

1. Yalnız üretilmiş fixture'ları kullan. Sistem seçicisinde kişisel fotoğraf seçme.
2. İlk açılışta prompt olmadığını kontrol et. “Request photo access” → reddet: ekran izin yok durumuna dönmeli; çökme olmamalı.
3. Tekrar izin iste ve tam fotoğraf erişimi ver. Beş fixture kimliği ve thumbnail görünmeli; genel galeri açılmamalı.
4. Android 14+ sistem penceresinde yalnız iki fixture seç. Ekranda `limited` ve iki erişilebilir fixture görünmeli. Sistem seçimini değiştirmek için açık kullanıcı eylemiyle tekrar izin istenebilir.
5. Android uygulama ayarlarından fotoğraf erişimini kaldırıp uygulamaya dön. Eski thumbnail'lar ve sayı kalmamalı; `denied` gösterilmeli.
6. İzin varken fixture albümü erişilebilir değilse sıfır fixture, izin reddinden farklı gösterilmeli.
7. Android 11–12, 13, 14+ için cihaz/OS, gerçek sonuç ve NOT RUN/BLOCKED durumlarını ayrı kaydet. Tek OS testi diğer sürümleri doğrulamaz.

## Bağımlılık doğrulaması ve riskler

`photo_manager 3.12.0` doğrudan pinlendi; paket manifesti Dart >=2.13 <4 ve Flutter >=2.2 bildiriyor. Apache-2.0 lisansı, değişiklik günlüğü ve Android Gradle yapılandırması incelendi. Paket compileSdk 36, Java 17 ve AGP 9 yerleşik Kotlin yolunu destekleyen yapılandırma kullanıyor. Kullanılan proje AGP 9.0.1 / Gradle 9.1.0 ile gerçek derlemede ayrıca doğrulanır. Paket lockfile'ı teslimata dahildir; komşu paketler topluca yükseltilmez.

Geniş fotoğraf erişiminin mağaza politikası uygunluğu bu cihaz prototipiyle kanıtlanmaz. iOS izin metni veya PhotoKit implementasyonu eklenmedi; ayrı ENG-07 kapsamındadır. Release signing, mağaza yükleme ve yayın bu görevin dışındadır.

## Kaynaklar

- [photo_manager 3.12.0](https://pub.dev/packages/photo_manager/versions/3.12.0)
- [Paket değişiklik günlüğü](https://pub.dev/packages/photo_manager/changelog)
- [Kaynak ve Apache-2.0 lisansı](https://github.com/fluttercandies/flutter_photo_manager)
- [Android seçili fotoğraf erişimi](https://developer.android.com/about/versions/14/changes/partial-photo-video-access)

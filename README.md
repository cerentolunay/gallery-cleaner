# Gallery Cleaner

Ticari mobil galeri temizleme uygulaması. MVP 1: manuel swipe, geri alma, filtreleme, oturum devamı ve kullanıcı onaylı sistem çöp kutusuna taşıma. MVP 2: cihaz üzerinde AI; bu repository başlangıç kapsamına dahil değil.

## Başlangıç
Normal `lib/main.dart` girişi kalıcı ilk açılış, fotoğraf izni, Home, albüm/tarih
filtresi, gerçek fotoğraf swipe, Tut/Aday, Geri al, aday incelemesi, oturuma devam,
sonuç/geçmiş ve ayarlar ekranlarını bağlar. Kayıtlı oturumlar yeniden açılışta
DB'den keşfedilir; tema ve TR/EN dil tercihi kalıcıdır. [Resume](docs/resume-sessions.md),
[sonuç/geçmiş](docs/session-results.md), [ayarlar](docs/preferences.md).

Swipe yalnız karar kaydeder. Android sistem taşıma orkestrasyonu ve salt okunur
kurtarma kodu vardır; ürün taşıma kapısı gerçek sistem kabulüne kadar kapalıdır.
iOS native desteği BLOCKED'dır. Yerel geliştirme ile mağaza yayını farklı
aşamalardır: [güncel teslim](docs/mvp-completion-review.md), [açık kapılar](docs/known-issues.md),
[gereksinim–test matrisi](docs/traceability.md).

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

## ENG-19 Android native köprü

`app.gallery/platform.v1` kanalında sürümlü `TrashGateway`, kalıcı native receipt
ve Activity Result lifecycle uygulanır. Ayrı teknik hedef:
`flutter run --debug --target lib/main_android_trash_bridge_probe.dart -d DEVICE_ID`.
Yalnız üretilmiş, içerik hash'i doğrulanan 100 test PNG'si kullanılır; sistem
onayını kullanıcı verir. [Sözleşme ve cihaz adımları](docs/android-trash-bridge.md).
Mevcut UNKNOWN kaydı varken APK değiştirilmez. Salt okunur katalog kurtarma ve
ayrı debug test paketi [ENG-19 lifecycle doğrulamasında](docs/eng19-lifecycle-recovery.md) açıklanır.
Ürün Review ekranındaki sistem aksiyonu kapalıdır; DB/native orkestrasyonu
ENG-21/22 kapsamındadır. iOS native köprü bu görevde uygulanmaz.

iOS izin geliştirmesi ve gerçek cihaz doğrulaması PM kararıyla ertelendi: sorumlu @cerentolunay, mevcut engel Mac/Xcode erişiminin olmaması. [ENG-07 / #8](https://github.com/cerentolunay/gallery-cleaner/issues/8) ortam/fizibiliteyi, [ENG-08 / #9](https://github.com/cerentolunay/gallery-cleaner/issues/9) izin adaptörünü takip eder. Android ilerleyebilir; iOS desteği henüz doğrulanmadı.

## ENG-20 iOS destek kapısı

ENG-20: iOS/native PhotoKit desteği Mac/Xcode ve gerçek cihaz kabulü gelene kadar
kapalıdır. iOS/web/desktop trash portu native çağrı yapmadan unsupported döner;
geçmiş işlem doğrulanamıyorsa UNKNOWN korunur. Android mevcut ENG-19 köprüsünü
kullanır. [iOS kabul planı](docs/ios-trash-validation.md), [teslim](docs/eng-20-delivery.md).

## ENG-22 bekleyen işlemleri kurtarma

Uygulama açılışı, foreground dönüşü ve açık durum kontrolü önceki journal'ı salt
okunur doğrular; hiçbir taşıma isteği tekrar gönderilmez. Kalıcı lease, item
kanıtı ve canlı yürütmeyle ortak kilit kullanılır. İzin reddedildiğinde de
belirsizlik açıklaması ve durum kontrolü görünür. Yerel **681/681 host test**,
temiz analiz ve normal Android debug APK derlemesi geçti; gerçek Android
lifecycle kabulü **NOT RUN**, iOS **BLOCKED**. Üretim taşıma kapısı false kalır.
[Kurtarma sözleşmesi](docs/trash-recovery.md), [teslim ve sınırlar](docs/eng-22-delivery.md).

## Tasarım

15 Aralık 2026 kullanıcı brief'i ile bütün ürün akışı **Swiss Modern × Everyday
Blue** tasarımına taşındı. Ana Sayfa, Geçmiş ve Ayarlar alt sekmeleridir; fotoğraf
seçimi, swipe, aday inceleme ve sonuç ayrı görev ekranlarıdır. Tanıtım üç sayfadır.
Swipe ekranındaki Adaya ekle / Geri al / Sakla eylemleri aynı güvenli karar
mekanizmasını kullanır. Açık/koyu/sistem teması, kalıcı TR/EN tercihi ve yerel
lisanslı Inter fontu desteklenir. Fotoğraf sayıları gerçek erişilebilir katalogdan
gelir; örnek görseller yalnız tanıtım ve sentetik test içindir.

[Güncel tasarım sistemi](docs/design/DESIGN_SYSTEM.md) ·
[Ekranlar](docs/design/screens.md) ·
[Navigasyon](docs/design/NAVIGATION.md) ·
[Redesign teslim raporu](docs/design/UI_REDESIGN_REPORT.md)

Normal geliştirme APK'sı `flutter build apk --debug` ile
`build/app/outputs/flutter-apk/app-debug.apk` konumunda oluşturulur. Native
journal'da bekleyen/belirsiz işlem bulunan telefondaki APK değiştirilmez;
önizleme için temiz emülatör kullanılır. Bu UI çalışması ürün taşıma kapısını
açmaz ve iOS kabulünü tamamlamaz.

ENG-21 toplu onay/use case ve kalıcı parti kaydı geliştirildi. Gerçek Android
sistem kabulü tamamlanana kadar ürün taşıma kapısı kapalıdır; iOS desteklenmez.
[İşlem sözleşmesi ve sınırlar](docs/trash-orchestration.md),
[ENG-21 teslimi](docs/eng-21-delivery.md).

[Spec](docs/design/UI_UX_DESIGN_SPEC.md) · [Prototip](docs/design/prototype/index.html) · [Teslim](docs/design/handoff.md) · [İnceleme](docs/design/review.md)

## UI-01 ortak Flutter bileşenleri

Onaylı spec 0.7, ortak tema ve TR/EN l10n altyapısı için [UI-01 uygulama notları](docs/design/ui-01.md). Bileşenleri ayrı test ekranında görmek için `flutter run --debug --target lib/main_design_system.dart -d DEVICE_ID`. Bu önizleme cihaz galerisini okumaz; gerçek ekran/veri bağlantıları sonraki UI/ENG görevlerindedir.

## UI-02 açılış, izin ve navigasyon

Normal `lib/main.dart` girişi artık GoRouter açılış/izin kabuğunu kullanır. [UI-02 route ve entegrasyon sözleşmesi](docs/design/ui-02.md). Özellik ekranları ve kalıcı onboarding ENG-23–25 ile gerçek veriye bağlandı; ENG-10 filtre ekranı gerçek albüm/tarih önizlemesini sağlar. UI-01 ve UI-02, Android regresyon PR #57 ile main içine birleştirildi.


Fotoğraf işlemi yalnız sistem çöp kutusuna taşımadır; uygulama kalıcı silme veya çöp kutusunu boşaltma yapmaz. [Çöp kutusu sözleşmesi](docs/design/trash-policy.md).

## ENG-09 galeri repository ve metadata

Gerçek fotoğraf metadata'sını domain portuna bağlayan Android adaptörü ve ayrı fixture doğrulama ekranı için [sözleşme, sınırlamalar ve test adımları](docs/spikes/gallery-repository.md). `flutter run --debug --target lib/main_gallery_repository_probe.dart -d DEVICE_ID`. 9 Aralık Android cihaz kabulü [regresyon belgesinde](docs/android-device-regression.md); gerçek limited seçim ve iOS desteği doğrulanmadı.


## ENG-10 albüm ve tarih filtresi

Home → Yeni oturum → filtre ekranından erişilebilir albüm, ay/yıl veya tarih aralığı seçilebilir. Fotoğrafları göster, seçime uyan ilk sayfanın salt okunur önizlemesini açar. Devam aksiyonu ENG-14 oturum hazırlığına bağlanır; swipe ekranı ayrı ENG-15 görevidir. [Filtre sözleşmesi, testler ve tablet adımları](docs/design/eng-10-filters.md).

## ENG-11 sayfalama ve önizleme belleği

Filtre önizlemesi 50'şer metadata kaydıyla devam eder; son 150 kaydı ve sınırlı thumbnail önbelleğini tutar. [Davranış, bütçeler ve cihaz/profil kontrolleri](docs/design/eng-11-paging.md). Bu okuma penceresi kalıcı temizlik oturumu veya tüm galeri boyutu değildir.

## ENG-12 yerel veritabanı altyapısı

Drift bağlantı sahipliği, FK ve özel Android bootstrap dosyası için [sözleşme ve doğrulama](docs/database-bootstrap.md). Ürün tabloları/kalıcı oturum davranışı ENG-13 ve sonraki görevlerde tamamlanır; bu altyapı tek başına oturumların kaydedildiği anlamına gelmez.

## ENG-13 ürün şeması

Yedi tablo, ilişkiler, transaction bütünlüğü ve v1 snapshot doğrulaması için [veritabanı şema sözleşmesi](docs/database-schema.md). Ürün DB'si bootstrap'tan ayrı açılır; oturum/karar use case'leri sonraki görevlerde bağlanır.

## ENG-14 temizlik oturumu

Filtre önizlemesinden Devam, metadata listesini sayfalı hazırlayıp sabit sıra ve cursor ile tek transaction'da kaydeder. Hazırlık iptal edilebilir; yarım ACTIVE oturum bırakılmaz. [Oturum, geçişler ve doğrulama sınırları](docs/cleaning-sessions.md). Home ve gerçek swipe/karar/undo/Review akışı mevcuttur; cold-start discovery ve kalıcı tercihler sonraki teslimle bağlandı. [Güncel teslim ve açık kapılar](docs/mvp-completion-review.md).

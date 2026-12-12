# Gallery Cleaner

Ticari mobil galeri temizleme uygulaması. MVP 1: manuel swipe, geri alma, filtreleme, oturum devamı ve kullanıcı onaylı sistem çöp kutusuna taşıma. MVP 2: cihaz üzerinde AI; bu repository başlangıç kapsamına dahil değil.

## Başlangıç
Flutter uygulama kabuğu açılış, galeri izni ve ekran geçişlerini yönetir. Home, gerçek filtreye giriş ve aynı süreçte oluşturulan/duraklatılan oturumun DB kartını sunar. Fotoğraf ekranında Tut/Aday kararları, event ve cursor ile atomik kaydedilir; fotoğraf galeride kalır. Geri al, kararları sondan başa telafi kaydıyla geri yükler ve doğru fotoğrafa döner. Uygulama yeniden açıldığında eski oturumun keşfi ENG-23, sonuç/geçmiş ekranlarının tamamlanması sonraki görevler kapsamındadır. Aday incelemede sayfalı liste, aday çıkarma/tümünü iptal ve güvenli seçim önizlemesi sunulur; native taşıma henüz başlatılmaz. [Review sözleşmesi](docs/review-candidates.md), [ortak cihaz kabulü](docs/eng16-18-device-acceptance.md). [UI-03 bağlantı ve sınırları](docs/design/ui-03.md), [fotoğraf ekranı](docs/design/eng-15-swipe.md), [karar motoru](docs/decision-engine.md), [geri alma](docs/undo-decisions.md). ENG-16/17/18 Android tablet kabulü tamamlandı ([rapor](docs/android-eng16-18-acceptance.md)); test sonuçları [test kanıtındadır](docs/test-evidence.md).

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

## UI-01 ortak Flutter bileşenleri

Onaylı spec 0.7, ortak tema ve TR/EN l10n altyapısı için [UI-01 uygulama notları](docs/design/ui-01.md). Bileşenleri ayrı test ekranında görmek için `flutter run --debug --target lib/main_design_system.dart -d DEVICE_ID`. Bu önizleme cihaz galerisini okumaz; gerçek ekran/veri bağlantıları sonraki UI/ENG görevlerindedir.

## UI-02 açılış, izin ve navigasyon

Normal `lib/main.dart` girişi artık GoRouter açılış/izin kabuğunu kullanır. [UI-02 route ve entegrasyon sözleşmesi](docs/design/ui-02.md). Home ve özellik ekranlarının bir bölümü açık geliştirme yer tutucusudur; Oturum/işlem verisi ve kalıcı onboarding ilgili ENG/UI görevlerinde tamamlanacaktır; ENG-10 filtre ekranı gerçek albüm/tarih önizlemesini sağlar. UI-01 ve UI-02, Android regresyon PR #57 ile main içine birleştirildi.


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

Filtre önizlemesinden Devam, metadata listesini sayfalı hazırlayıp sabit sıra ve cursor ile tek transaction'da kaydeder. Hazırlık iptal edilebilir; yarım ACTIVE oturum bırakılmaz. [Oturum, geçişler ve doğrulama sınırları](docs/cleaning-sessions.md). Home #49, fotoğraf kartı/swipe ENG-15 ve açılışta oturumu otomatik bulma ENG-23 henüz tamamlanmadı; session route'u geliştirme yer tutucusudur.

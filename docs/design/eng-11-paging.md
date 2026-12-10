# ENG-11 — Sayfalama ve thumbnail sınırları

Issue #12 · feature/eng-11 · taban main `25f0203`. Spec 0.8 / token 0.2; mevcut FIL önizlemesi ve PHO/MSG/BTN durumları kullanılır. Home/UI-03 çalışması bu teslimin dışında kalır. Yeni paket, şema veya native yazma/silme API'si yoktur.

## Okuma sözleşmesi

`pagedGalleryProvider(filter)` ilk 50 metadata kaydını okur. `loadMore()` cursor ile devam eder; aynı anda tek sayfa isteği kabul edilir. Kimlik bazlı dedup ve tarih azalan / kimlik artan sıralama denetlenir. Tekrarlayan cursor, geriye dönen kayıt veya geçersiz cursor yeni bir otomatik istek oluşturmaz; kullanıcı baştan yükleyebilir. Normal okuma hatasında son pencere ve cursor korunur; Tekrar dene aynı sayfayı açık kullanıcı eylemiyle okur.

Metadata penceresi en fazla **150 kayıt** tutar. Eski kayıtlar, tüm kimlikleri içeren büyüyen bir set tutulmadan bırakılır. İlerleme bilgisi yüklenen/halen gösterilen önizleme aralığıdır; bütün galerinin sayısı veya temizlik kararı değildir. Önceki önizlemeler bırakıldığında bu durum ve Baştan yükle eylemi görünür. Bu okuma penceresi ENG-14'ün kalıcı oturum snapshot'ı yerine geçmez.

`galleryReadScopeProvider` foreground/izin revizyonu ve galeri değişiminde yeni bir okuma kapsamı açar. Pencere, thumbnail servisi ve eski Future cevapları bu kapsamla geçersizleşir. Native bildirim hatası otomatik retry döngüsü oluşturmaz. Ekran/family dispose edildiğinde geç gelen cevaplar yeniden gösterilemez. Galeri veya seçili fotoğraflar değişirse mevcut pencere güvenli biçimde yeniden başlar.

Devam okuması başarıyla bitince ilk yeni fotoğraf, centered `CustomScrollView` içinde görünür alanın başına yerleştirilir. Önceki satırlar üst sliver'da ters büyüme sırasıyla, yeni satırlar alt sliver'da normal sırayla lazy oluşturulur. Dördüncü sayfada eski 50 kayıt bırakıldığında değişken thumbnail/yazı yüksekliğinden bağımsız olarak yeni fotoğraflar atlanmaz; eski satırlar yukarı kaydırılarak görülebilir. Kaydırma anchor'ı okuma kapsamına bağlıdır; galeri değişimi, filtre/izin yenilenmesi veya baştan yükle önceki anchor'ı temizler. Geç append cevabı yeni ekranı yeniden konumlandıramaz.

## Native devam sorgusu

Android adaptörü kendi ürettiği son **16 cursor sınırını** sınırlı bir map'te tutar. Sonraki sorguda cursor öğesinin hâlâ var olduğunu ve tarihinin değişmediğini doğrular; native sorguya tarih/lexical-ID keyset koşulu ekler. Aynı tarihli öğeler ve tarihi bilinmeyen kayıtlar ayrı koşullarla aynı sıralamada devam eder. Önceki sayfalar normal ardışık okumada yeniden taranmaz.

Cache dışında veya başka bir okuyucudan gelen cursor mevcut doğrulanmış tarama yoluna düşebilir; sınırsız checkpoint geçmişi tutulmaz. Kaldırılmış/değişmiş cursor geçersizdir; otomatik yeniden başlama veya silindi kabulü yoktur. Galeri değişimi ve yeni ilk sayfa checkpoint'leri temizler. Concurrent dış galeri değişiklikleri kalıcı snapshot garantisi değildir; snapshot ENG-14'e aittir.

## Thumbnail bütçesi

- Yalnız `GalleryRepository.thumbnail` çağrılır; orijinal dosya/byte veya boyut hesabı yoktur.
- Mantıksal genişlik × devicePixelRatio için 192/384/768/1024 boyutlarından biri seçilir; 1024 üstüne çıkılmaz. Kimlik ve boyut birlikte cache anahtarıdır.
- Encoded byte LRU: en fazla **4 MiB ve 48 kayıt**. Büyük backing buffer tutan küçük typed-data view'ları kopyalanarak daraltılır; bütçeden büyük tek sonuç tutulmaz.
- En fazla **2 native istek**, toplam **12 pending iş**. Aynı anahtarın devam eden isteği paylaşılır; dolu kuyruk genel, tekrar denenebilir hata döndürür. Sonraki en fazla üç önizleme, görünür satırların provider abonelikleriyle hazırlanır; tüm sayfa için thumbnail istenmez.
- Sliver listeleri yalnız görünür alanı kurar; satır keep-alive/padding cache'i büyütülmez. Sayfa veya izin kapsamı kapanınca kuyruk ve byte cache temizlenir; geç native sonuç cache'e alınmaz.
- Flutter decoded cache'inden yalnız bu servisin sahip olduğu `MemoryImage` anahtarları çıkarılır. Bellek baskısında canlı görüntünün duplicate decode'u önlenir; kapsam kapanırken canlı kayıt da çıkarılır. Uygulamanın başka resimlerinin global cache'i temizlenmez.

Bu rakamlar mühendislik başlangıç limitleridir. 4 MiB, bütün Flutter/Android sürecinin veya plugin'in native cache'inin toplam RAM limiti değildir. Büyük gerçek galeri/Glide performansı ayrıca ölçülmelidir; sentetik test onun yerine geçmez.

## Arayüz ve metin eşlemesi

Mevcut filtre ekranında yükleniyor/boş/hata/limited ve fotoğraf placeholder'ı korunur. Devam düğmesi yalnız galeri okur. Bir thumbnail hatası diğer satırları kapatmaz; ilgili önizleme ayrıca yeniden yüklenebilir. Yeni metinler TR/EN ARB, `copy.md` ve `l10n-key-map.json` içinde; domain veya widget doğrudan native/DB çağırmaz. Reduced motion ve semantik durumlar mevcut ortak bileşenlerden gelir.

## Değişen dosyalar

- Application: yeni `gallery_read_scope.dart`, `paged_gallery_controller.dart`, `gallery_thumbnail_provider.dart`; mevcut `gallery_controller.dart` uyumluluk bağlantısı. Hepsi `lib/features/gallery/application/` altında.
- Data/presentation: `lib/features/gallery/data/device_gallery_repository.dart`, yeni `thumbnail_loader.dart`; `lib/features/gallery/presentation/filter_screen.dart`.
- L10n: `lib/l10n/app_en.arb`, `app_tr.arb`, üretilmiş `gallery_localizations.dart`, `gallery_localizations_en.dart`, `gallery_localizations_tr.dart`.
- Testler: `test/features/gallery/device_gallery_repository_test.dart`; yeni `paged_gallery_controller_test.dart`, `thumbnail_loader_test.dart`, `paged_filter_test.dart`; yeni `integration_test/eng11_memory_test.dart` ve `test_driver/eng11_memory_driver.dart`. Mevcut native fixture testi değiştirilmeden çalıştırıldı.
- Belgeler: `README.md`, `docs/design/copy.md`, `docs/design/l10n-key-map.json`, bu sözleşme, `docs/test-evidence.md` ve `docs/evidence/eng-11-memory.json`.

## Tekrarlama ve cihaz güvenliği

```powershell
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze --no-pub
flutter test --no-pub test --reporter expanded
# Tek bağlı Android cihazında, bekleyen/UNKNOWN trash journal yokken:
flutter drive --profile --no-pub --keep-app-running --profile-memory=build/eng11-devtools-memory.json --driver=test_driver/eng11_memory_driver.dart --target=integration_test/eng11_memory_test.dart -d DEVICE_ID
# Yalnız üretilmiş beş ENG-05 fixture ve kullanıcı tarafından verilmiş fotoğraf izniyle:
flutter test integration_test/android_gallery_test.dart --no-uninstall -d DEVICE_ID
```

Profil koşucusu **50.000 sentetik metadata kaydı ve thumbnail boyutunda byte tamponu** kullanır; görüntü decode veya cihaz galerisi okumaz. VM service/DevTools raporunda yalnız aggregate byte/object sayıları tutulur. Gerçek galeri performansı değildir. `--keep-app-running` zorunludur: drive'ın varsayılan kapanışı uygulamayı kaldırabilir. Native fixture koşusunda `--no-uninstall` ile uygulama/izin/trash journal korunur. Sistem çöp kutusu işlemi veya kişisel fotoğraf testi yapılmaz.

Gerçek komut/sonuçlar, ilk başarısız koşular, cihaz ölçümleri ve NOT RUN/BLOCKED sınırları [test kanıtında](../test-evidence.md) kayıtlıdır. 10 Aralık son kod: 251/251 otomatik test ve analiz PASS. 9 Aralık SM-A336E/API 36 üzerinde sentetik 50k profil koşusu ve dört native fixture testi PASS. Son sliver düzeltmesi fiziksel cihazda yeniden kurulmadı; kullanıcı kurulumu erteledi. Sayısal [bellek kanıtı](../evidence/eng-11-memory.json) GC sonrası heap/object örneklerini içerir; gerçek 50k fotoğraf/decoder/Glide toplam RAM veya frame performansı ölçümü değildir.

## Teknik kaynaklar

[Riverpod auto-dispose](https://riverpod.dev/docs/concepts2/auto_dispose), [Flutter ImageCache.evict](https://api.flutter.dev/flutter/painting/ImageCache/evict.html) ve mevcut Flutter 3.44 kaynakları incelendi. photo_manager 3.12.0 `CustomFilter`/Android cursor kaynakları ve lockfile doğrulandı; web üzerindeki pinli pub API sayfasına erişim başarısız olduğunda yerel pinli kaynak esas alındı. Yeni paket sürümü/API varsayılmadı.

## Risk ve geri alma

Galeri değişiminde pencere baştan başlar; eski önizlemeler kalıcı oturum verisi değildir. Keyset/native davranışı OS/OEM'e bağlıdır. Fiziksel cihaz kabulü ve sentetik profil ölçümü ayrı kanıttır; iOS/Mac, gerçek limited seçim, TalkBack/VoiceOver ve büyük gerçek galeri kapsamı ayrıca işaretlenir. Geri alma ENG-11 değişikliğini geri alır; medya, DB veya trash journal değiştirilmez.

## PR açıklaması taslağı

Refs #12. İlk 50 öğeyle sınırlı galeri önizlemesine tek aktif istekli cursor devamı, 150 metadata kayıtlık pencere ve sınırlı thumbnail cache/queue eklendi. Android'in üretilmiş cursor'ları keyset sorgusuyla devam eder; galeri/izin değişiminde eski sayfa ve thumbnail cevapları atılır. Mevcut filtre ekranına TR/EN devam/tekrar deneme durumları bağlandı; Home, oturum ve native yazma işlemi eklenmedi.

Doğrulama: 251/251 unit/widget, temiz analiz/format/token kontrolü; Android API 36 üzerinde dört native fixture testi ve 50k sentetik profil PASS. Devam okumasında ilk yeni fotoğrafın konumu ve galeri yenilenmesinde anchor'ın temizlenmesi iki widget regresyonuyla korundu. 5k–50k arasında 150 canlı MediaRef, 3 MiB/48 kayıt cache ve yaklaşık 9,86 MiB GC sonrası Dart heap. Son sliver ekranının fiziksel turu, gerçek 50k galeri/decoded peak RAM/frame timing/TalkBack NOT RUN; iOS bu ortamda BLOCKED. Ayrıntı docs/test-evidence.md ve docs/evidence/eng-11-memory.json içinde. Sürüm/şema migrasyonu yoktur; rollback yalnız bu kod değişikliğini geri alır. PM, 10 Aralık'ta mevcut kanıtla kod kabulünü ve PR üzerinden merge/kapanışı istedi; ikinci geliştirici onayı gerçekleşmiş gibi gösterilmez. Kalan fiziksel UI kabulü #50, gerçek büyük galeri performansı #29 ve platform izin doğrulamaları #8/#9/#21 kapsamında izlenir.

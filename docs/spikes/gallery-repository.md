# ENG-09 — Android galeri repository ve metadata

## Kapsam ve durum

Başlangıç: origin/main `0b8f6de`; dal `feature/eng-09`. GitHub [ENG-09 / #10](https://github.com/cerentolunay/gallery-cleaner/issues/10).

Android izin altyapısı ENG-08 ile main'e alındı. ENG-07 iOS fizibilitesi ve ENG-08'in kalan UI/iOS kabul adımları açıktır; README'deki PM erteleme kararı Android veri katmanı çalışmasına izin verir. Bu teslim iOS desteği veya UX-09 tasarım onayı değildir.

## Veri ve kimlik sözleşmesi

- `DeviceGalleryRepository`, fake ile aynı saf Dart `GalleryRepository` portunu uygular. UI yalnız Riverpod provider/controller kullanır. Varsayılan gerçek adaptördür; fake yalnız `useFakeGalleryProvider` override ile seçilir. Desteklenmeyen platformda galeri okuması kapalıdır.
- Fotoğraf olmayan ve çöp kutusundaki kayıtlar hem native filtrede hem eşleştirmede elenir. Pozitif Android MediaStore `_id` değeri aynen korunur; dosya yolu veya albüm ID'si medya kimliği yerine kullanılmaz.
- Pinned photo_manager 3.12.0 Android kaynakları `MediaStore.Images.Media.EXTERNAL_CONTENT_URI` kullanıyor. `MediaId.volume = external` bu sentetik toplu koleksiyonu belirtir; fiziksel `external_primary` veya SD kart adı tahmin edilmez. Farklı volume/platform/path kimlikleri resolve/thumbnail için reddedilir. Bu okuma kimliği bir silme yetkisi değildir; fiziksel volume doğrulaması ve güvenli trash akışı kendi ENG görevinde korunmalıdır.
- Tarih UTC'dir. Plugin Android API 29+ üzerinde DATE_TAKEN bulunmadığında DATE_ADDED kullanır; daha eski sürümlerde DATE_ADDED döner. Bu değer her kayıtta gerçek çekim tarihi garantisi vermez. Sıfır/eksik tarih null, sıfır/negatif boyutlar null olur.
- `bytes` liste metadata'sında bulunmadığı için null kalır. `file`, `originBytes`, `fileSize` ve dosya yolu API'leri çağrılmaz. API 30+ üzerinde MediaStore favori bilgisi map edilir; daha eski sürümlerde `isFavorite = null` olur. Android sürümü plugin `systemVersion` üzerinden okunur; Flutter'ın minimum SDK'sı 30 varsayılmaz.
- Native plugin eksik genişlik/yükseklik için kendi EXIF metadata fallback'ini yapabilir. Uygulama her orijinali okuyup byte hesabı yapmaz; pluginin tüm dahili IO'sunun olmadığı iddia edilmez.
- Tarih sıralaması azalan, bilinmeyen tarih sonda, eşit tarihte native ID metin sıralamasıdır. Tarih aralığı başlangıcı dahil, sonu hariçtir. Albüm yoksa tüm galeriye geri dönülmez.
- İlk sayfa 50 fotoğraftır. Metadata 50'lik native parçalarla okunur; kısa native parça tek başına galeri sonu sayılmaz, filtreli native count üst sınır olarak kullanılır. Mevcut portun cursor desteği kimliği yeniden tarar, tüm galeri RAM'e yüklenmez. Büyük galeride cursor arama maliyeti, eşzamanlı galeri değişiminde snapshot tutarlılığı, prefetch/cache bütçeleri ve optimize sayfalama ENG-11 kapsamındadır.

## İzin ve eski cevaplar

Repository ömrü `galleryPermissionProvider` grant + revision değerine bağlıdır. Her okumada izin önce/sonra kontrol edilir; foreground kaybı, ret veya limited yeniden seçiminde eski repository sonuçları reddedilir. Riverpod controller ve thumbnail provider aynı izni izler. Loading sırasında önceki AsyncData/thumbnail gösterilmez; erişim kapanınca ekran fotoğrafları hemen kaldırır.

Galeri değişiklik aboneliği yalnız izin varken kurulur ve yalnız kendi callback'ini kaldırır. Pluginin global bildirim servisi başka tüketiciler için açık kalabilir. Bildirim hatası otomatik retry döngüsü başlatmaz; bu durumda kullanıcı ekranı yeniden açarak/yenileyerek sorgular. Native exception metni ekrana veya loga taşınmaz.

## Android tablette manuel kabul — henüz çalıştırılmadı

Yalnız `tools/create_eng05_fixtures.py` ile üretilmiş beş farklı geometrik PNG'yi `GalleryCleaner_ENG05_Fixtures` albümüne ekleyin. Kişisel medya seçmeyin. Fixture üretimi/aktarma için mevcut [ENG-05 adımları](android-gallery.md) geçerlidir; cihaz dosyaları otomatik silinmez.

```powershell
flutter pub get --enforce-lockfile
flutter run --debug --target lib/main_gallery_repository_probe.dart -d DEVICE_ID
```

1. `ENG-09 gallery repository probe` başlığını doğrulayın. Erişim yokken görüntü yüklenmemeli, sistem izin penceresi kendiliğinden açılmamalı.
2. Request photo access ile yalnız üretilen beş fixture'a limited erişim verin. Beş ayrı görsel ve doğru boyutlar görünmeli; byte boyutu unknown kalmalı. ENG-08 fixture albümünün adı farklıdır; bu ekran yalnız ENG-05 albümünü açar.
3. Galeri uygulamasında bir fixture'ı favori yapıp uygulamaya dönün. API 30+ için ilgili satırın Favorite: yes olması beklenir. Diğer kişisel fotoğraflar üzerinde işlem yapmayın.
4. Fixture albümü yokken/boşken boş durum; sorgu hatasında hata durumu görülmeli. Test ekranı albüm bulunamadığında tüm galeriyi açmamalı.
5. Ayarlardan erişimi kaldırıp dönün. Önceki görseller/thumbnail kalmamalı. Sonra yeniden limited erişim verildiğinde eski izin revizyonunun geç cevapları geri gelmemeli.
6. Yükleme sırasında background/foreground ve limited seçim değişimini deneyin. Gerçek native SQL, metadata, görsel decode ve OEM davranışı cihaz sonucu ile kaydedilmeli; mocked kanal testleri bunların yerine geçmez.

Ürün girişini değiştirmek UX-09/#47/#48 onay ve UI entegrasyon kapsamıdır. Bu ayrı teknik giriş loading/empty/error/data kabulünü görünür kılar; onaylı son ürün tasarımı diye sunulmaz. iOS testi Windows'ta BLOCKED kalır.

## Kaynak doğrulaması

- [photo_manager 3.12.0 resmi paket belgesi](https://pub.dev/packages/photo_manager/versions/3.12.0): asset metadata, custom SQL filtre, thumbnail ve değişiklik bildirimleri.
- [Android MediaStore VOLUME_EXTERNAL](https://developer.android.com/reference/android/provider/MediaStore#VOLUME_EXTERNAL): tüm harici volume'ları birleştiren sentetik koleksiyon.
- Kurulu/kilitli 3.12.0 kaynaklarında `CursorExtensions.kt`, `ConvertUtils.kt`, `IDBUtils.kt`, `AssetEntity`, `CustomFilter`, `OrderByItem`, `NotifyManager` ve `systemVersion` sözleşmeleri okundu. Yeni paket veya lockfile değişikliği yok.

## PR açıklaması taslağı

**Başlık:** feat: implement Android gallery repository and metadata

**İlişki:** Refs #10; gerçek Android tablet kabulü tamamlanmadan otomatik kapanış kullanılmaz.

Android image-only photo_manager adaptörünü mevcut `GalleryRepository` portuna bağlar. Metadata eksikliği null olarak korunur, dosya boyutu için orijinaller açılmaz. Native kimlik sentetik external koleksiyonuyla saklanır. İzin revizyonu değiştiğinde eski sayfa/thumbnail sonuçları atılır. Fake ve cihaz repository'si provider üzerinden seçilir; ayrı fixture test ekranı loading/empty/error/data gösterir.

**Doğrulama:** Gerçek komut/sonuçlar [test kanıtında](../test-evidence.md) ENG-09 başlığındadır. Fiziksel Android tablette ve iOS'ta test edilmedi. SQL sıralaması ve native metadata davranışı tablet üzerinde ayrıca doğrulanacak.

**Risk ve geri alma:** Büyük galeri cursor araması metadata'yı yeniden tarar; ENG-11 optimizasyonu beklenir. Normal uygulama girişinden bu adaptöre geçiş ayrı UI işi olarak kalır. Yeni test girişini çalıştırmamak ek yüzeyi devre dışı bırakır; DB/schema veya native silme değişikliği yoktur. İlk yerel teslimden sonra kullanıcı commit/push için açık yetki verdi. Fiziksel Android kabulü ve review beklenirken PR incelemeye açılır; bu kayıt merge veya cihaz kabulü sayılmaz.

### 9 Aralık 2026 cihaz sonucu güncellemesi

[Birleşik Android regresyonu](../android-device-regression.md) ve [test kanıtı](../test-evidence.md) bu belgedeki önceki NOT RUN kaydını günceller. Android tablette tam erişim, beş farklı fixture/thumbnail ve Unicode metadata, native favori bildirimi, izin ret gate'i ve journal'lı sistem çöp kutusu iptal/onay doğrulandı. Gerçek limited seçim penceresi doğrulanamadı; iOS/TalkBack/VoiceOver kabulü yapılmadı. Geçmiş tarihli NOT RUN/BLOCKED kayıtları sonraki cihaz testinin yapılmadığı anlamına gelmez.
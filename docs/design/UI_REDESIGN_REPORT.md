# Gallery Cleaner · UI redesign teslim raporu

15 Aralık 2026 · Swiss Modern × Everyday Blue · `feature/ui-swiss-everyday-blue` · başlangıç `e516017`

## Amaç ve değişiklik

Kullanıcının referansı ve tam uygulama brief'i; merkezi mavi design system, offline Inter, fotoğraf kompozisyonlu giriş, üç sekmeli navigasyon ve bütün ürün ekranlarına uygulanır. Flutter/Dart, Riverpod, GoRouter, Drift/SQLite, custom swipe ve native güvenlik mimarisi korunur.

| Alan | Sonuç |
|---|---|
| Tema | Tek JSON, üretilmiş Dart, açık/koyu/sistem; düz yüzey, sakin mavi, semantik durum |
| Font/asset | Inter 4.1 OFL yerel TTF; Türkçe cmap kontrolü. İki mevcut sentetik fotoğraf ve ortak vektör marka; Android/iOS simge dışa aktarmaları |
| Navigasyon | State koruyan Home/Geçmiş/Ayarlar; giriş/seçim/session/review/sonuç dışarıda |
| Giriş | Yapay beklemesiz splash, üç sayfalı onboarding, gerçek izin ve güvenli Şimdi değil |
| Home/seçim | Gerçek aggregate adet, Albüm/Tarih, gerçek albüm metadata/cover; filtre/paging korunur |
| Swipe/review | Kırpılmayan sahne, etiketli üç karar, kayıt/geçiş kilidi; lazy grid ve salt okunur ayrıntı |
| Sonuç/geçmiş | Gerçek status/count/byte; UNKNOWN ayrımı; paging ve recovery kilitleri |
| Ayarlar/durum | Gruplu liste, kalıcı tema/dil sheet, gerçek bilgi/lisans; ortak empty/error/loading |
| Teknik girişler | Altı opt-in giriş `GalleryDiagnosticApp` ile ortak tema/l10n/font lisansı kullanır; ürün navigasyonuna eklenmez |

## Referansa uyum ve farklar

Fotoğraf odağı, üç tab, mavi ana eylem, albüm satırları, koyu swipe, aday grid'i ve sade sonuç/ayar düzeni uygulanır. Ekranlar Flutter widget'larıdır; referans kolajı/telefon çerçevesi gömülmez.

- Yüzde ve örnek sayaç kopyalanmaz. Toplam gerçek aggregate metadata; örtüşen albümler toplanmaz.
- Favoriler hızlı filtresi portta yoktur; dummy eylem gösterilmez. Favori koruması devam eder.
- Geçmiş metadata sunar; yeni kişisel fotoğraf/ID saklamadan durum ikonu kullanılır. Terminal listeye sahte devam yoktur.
- Çöp kutusu anında alan boşaltmayabilir. Boyut potansiyeldir; bilinmeyen boyut sayısı gizlenmez.
- Bildirim/paylaşım/depolama ölçümü veya yayımlanmamış politika URL'si için çalışmayan kontrol yoktur.
- Marka geçicidir; ticari uygunluk ayrıca. Ürün adı/package identifier korunur.
- Başlangıç açık muted `#647184`, ikincil yüzey üzerinde kontrast için `#5E6B7D` yapıldı; [32 çiftin ölçümü](tokens/contrast.md).
- Telefonda EN review etiketlerinin gereksiz kırılması yerel 4×8 dp eylem padding'iyle düzeltildi; minimum 48×48 dp hedef korunur. Ayrı EN review golden eklendi.

## Değişen alan haritası

| Alan | Dosyalar |
|---|---|
| Token/tema | `docs/design/tokens/theme.json`, `lib/app/design_tokens.g.dart`, `lib/app/theme.dart` |
| Route/giriş | `lib/app/router.dart`, `lib/app/presentation/{app_route_screen,onboarding_screen,permission_screen,tab_shell}.dart` |
| Ortak UI | `lib/shared/widgets/gallery_components.dart`, `gallery_brand.dart`, `gallery_diagnostic_app.dart`; altı teknik girişte ortak tema kullanımı |
| Feature | `lib/features/{home,gallery,cleaning,settings}/presentation/` ekranları ve dar kapsamlı widget'lar |
| Albüm özeti | Optional count/aggregate metadata, mevcut native adapter ve scope provider'ları; DB şeması değişmez |
| Dil/font | ARB ve üretilmiş l10n; `assets/fonts/`, `pubspec.yaml` yerel asset kayıtları |
| Kontrol | Tema/route/entry/home/filter/swipe/review/result/history/settings testleri ve sentetik goldens |

[Değişen dosyaların tam listesi](UI_REDESIGN_FILES.txt), başlangıç `e516017` ile
teslim dalı arasındaki yolları içerir. Harita native protokol veya domain/application
katmanının yeniden yazıldığı anlamına gelmez.

## Güvenlik ve performans

Swipe/button yalnız yerel karar kaydeder. Ayrı uygulama onayı, platform yetkilendirmesi, uygunluk, ürün kapısı ve recovery kilitleri korunur. Kalıcı silme/UNKNOWN retry eklenmez. UI doğrudan DB/native çağırmaz. Şema ve kullanıcı kayıtları temizlenmez.

Cache, scope revision ve bounded paging sürer. Home tüm galeriyi gezmek yerine aggregate metadata okur. Görünür albüm cover'ı sınırlı sorgudur. Dekoratif decode boyutu sınırlandırılır; kaynak PNG'nin sıkıştırıldığı iddia edilmez. Runtime ağ asset/font indirmesi ve analytics/tracking/AI eklenmez.

## Doğrulama kaydı

Başlangıç **854/854 Flutter testi PASS**. Kesin komutlar ve nihai sonuçların kanonik kaydı [test-evidence.md](../test-evidence.md). Eski prototip veya ENG performans sonucu yeni redesign kabulü diye aktarılmaz.

| Kontrol | Gerçek durum / kayıt |
|---|---|
| Baseline | 854/854 PASS, redesign öncesi |
| Kontrast | 32/32 metin/kontrol çifti PASS; [ölçüm](tokens/contrast.md) |
| Static analysis | Direct Dart ve son `flutter analyze` PASS; no issues |
| Python gizlilik / manifest | Gizlilik 8/8 PASS; manifest PASS; root nihai kanıt kaydı |
| Giriş goldens/yerleşim | 17/17 PASS; 13 entry PNG üretildi ve incelendi |
| Route/Undo/composition ile giriş grubu | 71/71 PASS; TR/EN 320×568 %200 ve sekme state kontrolü dahil |
| TR/EN review düzeltmesi | 24/24 odaklı test PASS; EN review golden eklendi, toplam 25 PNG |
| Android native | 40 Kotlin testi PASS; nihai yeniden derleme kaydı ayrıca |
| Telefon önizlemesi | Ayrı `.uipreview` test uygulaması kuruldu; önizleme APK'sı Download'a kopyalandı. Mevcut ürün uygulamasında altı özel dosyanın önce/sonra guard kontrolü eşleşti |
| Final Flutter/golden suite | **905/905 PASS**, son kaynak; 25 golden karşılaştırması dahil |
| Android build | Normal evrensel debug ve ayrı telefon preview APK **PASS** |
| Android integration | **5/5 PASS**; widget failure 0, beklenmeyen medya portu çağrısı 0 |
| Gerçek UI | Emülatörde iki fixture ile seçim/swipe/Review, sekmeler ve tema kalıcılığı PASS; fiziksel telefonda TR boş Geçmiş görüldü |
| iOS/Xcode | macOS erişimi yoksa BLOCKED |
| TalkBack/VoiceOver/düşük RAM/gerçek büyük galeri | Çalıştırılmadıysa NOT RUN; golden bu kabul yerine geçmez |

### Nihai teslim kaydı

Son kaynak `41a1fde`: **905 Flutter, 40 Kotlin ve 8 Python testi PASS**, analiz ve format temiz. Android sentetik tam-app integration **5/5 PASS**; rapor gerçek Android Flutter/SQLite içindir, native medya kabulü değildir. Ayrıntılı komutlar, ilk başarısız denemeler ve driver'ın nonfatal cleanup uyarısı [test-evidence.md](../test-evidence.md) içinde korunur.

Normal APK [gallery-cleaner-swiss-blue-debug.apk](../../build/redesign/gallery-cleaner-swiss-blue-debug.apk), 176.183.252 byte; ürün ID'si `test.gallerycleaner.gallery_cleaner` kalır. Telefon için [ayrı önizleme APK'sı](../../build/redesign/gallery-cleaner-swiss-blue-preview.apk), `.uipreview` / **Gallery Cleaner UI Preview** adıyla kuruldu ve `Download/GalleryCleaner-SwissBlue-Preview.apk` kopyası yenilendi. Bu yerel test varyantıdır; tracked ürün ID/build.gradle/manifest değişmedi. Native journal yokluğu doğrulanıp önizleme `install -r` ile güncellendi. Asıl telefon uygulamasında APK/özel kayıt guard'ı sonrasında da eşleşti: 6 dosya, hata 0. Eski UNKNOWN kayıtlar korunur.

Yerel commit'ler: `b4d6be5` ana redesign ve testler; `41a1fde` emülatörün yakaladığı dar EN aday düğmesi düzeltmesi; bu raporu içeren son dokümantasyon commit'i dal geçmişindedir. Main checkout korunmuştur; remote push/main merge yapılmadı.

## Görsel kanıt

Feature ekranları [screens.md](screens.md#görsel-kanıt-haritası), giriş/durum varyantları [entry golden dizini](../../test/app/goldens/entry). Aynı Inter/MaterialIcons ve yerel sentetik fotoğraf kullanılır. Widget golden, emulator ve gerçek telefon görüntüsü ayrı kanıt türleridir. Kişisel galeri kaydedilmez.

Gerçek APK görüntüleri [yerel screenshots dizininde](../../build/redesign/screenshots):
`emulator-onboarding`, `emulator-permission`, `emulator-home`, `emulator-filter`,
`emulator-swipe`, `emulator-review`, `emulator-history-empty`, `emulator-settings`,
`emulator-settings-dark`, `emulator-home-dark`, `emulator-restored-home` ve
`phone-history-empty` PNG'leri. `emulator-review-before-fix` ilk hatayı saklar.
APK ve gerçek cihaz görüntüleri ignored build artefact'ıdır; repository'ye yalnız
sentetik widget goldens ve font lisansı eklenir. Splash, sonuç ve hata gibi ek
durumların görsel kanıtı golden haritasındadır.

## Açık kontroller / sonraki kapsam

iOS izin/Recently Deleted/edge-back, ekran okuyucuyla insan testi ve düşük RAM/gerçek büyük galeri ölçümü ilgili kabulde kalır. Ticari marka ve son store varlıkları ayrıca incelenir. Favoriler hızlı filtresi, bildirim/paylaşım ve cihaz depolama bilgisi ayrı capability/backlog kapsamıdır.

UI teslimi için işlem kapısı veya mevcut UNKNOWN kayıt temizlenmez. Yerel commit yetkisi brief'tendir; remote push/main merge, signing ve store yükleme bu teslim yetkisinde değildir.

## PR açıklaması taslağı

```text
feat: redesign Gallery Cleaner with Swiss Modern Everyday Blue

Replace the previous visual shell with a shared blue design system, offline
Inter, three-page onboarding and state-preserving Home/History/Settings tabs.
Update permission, selection, swipe, review, results and settings while
retaining existing sessions, paging and safe-trash gates.

Use real aggregate album metadata and truthful persisted result counts.
Do not show invented percentages, unsupported favorites filters or guaranteed
storage savings. Keep UNKNOWN recovery read-only and preserve user data.

Validation: 905 Flutter tests, 40 Kotlin tests, 8 Python privacy tests,
clean analysis/format, 25 reviewed goldens, normal debug APK and five
Android synthetic full-app scenarios passed. Real Android fixture UI,
dark preference/review persistence and original-phone preservation checked.
See docs/test-evidence.md for commands, local artifacts and cleanup warning.
Remaining platform acceptance: iOS/Xcode, human screen-reader checks and any
real-gallery/low-RAM measurements marked NOT RUN or BLOCKED.
```

## Ek teslim: logo ve uygulama amblemi

15 Aralık 2026, kullanıcının ek isteği: dört fotoğraf yaprağı tek vektör
kaynağından çizildi. Uygulama içi logo, Android legacy/adaptive/monochrome simge
ve açık/koyu native açılış işareti aynı kimliği kullanır. iOS'un 15 opak RGB
simge dosyası ve altı native açılış görseli de yenilendi. Kaynak, SVG/PNG
bağlantıları ve tekrar üretim [asset kaydındadır](assets.md#logo-ve-native-simge-üretimi).

Ek değişiklikte **18/18 hedefli test PASS**, son token/vektör/PNG üretim
kontrolü **1/1 PASS**, analiz/format ve normal/ayrı preview Android derlemeleri
**PASS**. İki splash golden yenilendi ve incelendi. Önceki 905 tam test koşusu
marka ek isteği öncesindeki kabul kaydıdır; burada tekrar çalıştırılmadı.
Yeni Kotlin iş mantığı yok. [Gerçek komutlar ve sınırlar](../test-evidence.md#ui-marka-ek-isteği--15-aralık-2026).

Yukarıdaki APK yolları yeni logolu sürümle yenilendi: normal APK **196.394.057 byte**,
arm64 telefon önizlemesi **101.953.074 byte**. `.uipreview` telefonda `install -r`
ile güncellendi ve İndirilenler kopyası yenilendi; kurulu APK yeni derlemeyle
birebir doğrulandı. Asıl paketin altı korunan dosyası guard kontrolünde aynı kaldı,
hata 0. Kullanıcı tercihi veya kayıt temizleme yapılmadı.

Android kaynak/paket kontrolü PASS; launcher/native açılış ekranının cihazda
manuel görsel kabulü NOT RUN. iOS Xcode/cihaz doğrulaması BLOCKED.
Uygulama commit'i `9882319`, takip eden dokümantasyon düzeltmesi bu dalın
geçmişindedir. Remote push/main merge yapılmadı.

PR taslağına ek:

```text
Unify the in-app mark, Android adaptive/themed launcher and native launch
artwork around one four-photo-leaf vector. Export opaque iOS icon bitmaps,
day/night launch variants and reusable SVG/PNG artwork without a new package.
Validate deterministic exports, 18 entry/export checks, analysis and both
Android debug variants. Update the separate phone preview while preserving
the original app and its pending records. iOS build remains blocked by Xcode.
```

## Ek teslim: buton aralıkları — 16 Aralık 2026

Aynı feature dalında izin yardımcı eylemleri, aday inceleme/sayfalama,
erişilemeyen aday ve fotoğraf listesi eylemleri arasındaki eksik boşluklar
tamamlandı. Onay/geçmiş/ayar pencerelerinde alt alta taşan butonlar da ortak
8 dp aralığı kullanır. Beş ilgili golden yenilendi; TR/EN dar ekran ve büyük
yazı regresyonları gerçek düğme konumlarını denetler.

Son tam koşu **909/909 PASS**, odaklı regresyon grubu **39/39 PASS** ve
gizlilik **8/8 PASS**. Analiz temiz; Android debug APK mevcut Gradle önbelleğiyle
çevrimdışı derlendi (online deneme Google Maven SSL hatası aldı).
İlk yeni testlerdeki üç lazy scroll varsayımı düzeltilip
tam koşu tekrarlandı. [Komutlar, loglar ve platform sınırları](../test-evidence.md#ui-buton-aralıkları-ve-main-teslimi--16-aralık-2026).

Bu ek istek UI/marka dalının tamamı için PR ve main merge yetkisini içerir;
yayın, signing veya mağaza yüklemesi içermez. GitHub'ın gerçek PR/CI/merge
kaydı teslim sonucunun kaynağıdır. iOS doğrulaması BLOCKED; bu ek değişiklikte
fiziksel telefon görsel testi NOT RUN.

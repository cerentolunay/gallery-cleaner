# Test kanıtları

## 15 Aralık 2026 — ENG-22 Android kesinti testi

Güncel main tabanı bdec81f, yerel feature/eng-22. SM-X610 / API 36 üzerinde debug
test paketi eng22sandbox ve 201 yeni üretilmiş kareli görsel kullanıldı.
Paket ve albüm, ürünün ve önceki ENG-21 senaryolarının kayıtlarından ayrıdır.

- Flutter analiz temiz. Hedefli recovery/SQLite/lifecycle/UI paketi **95/95**,
  tam Flutter paketi **854/854**, Android native birim testleri **40/40**
  geçti. İzole APK ve normal Android debug APK derlendi, paket kimlikleri
  doğrulandı. Recovery fixture ayarı normal Flutter hedefinde reddedildi.
- Android sistem onayı beklerken ilk 100 test öğesi için tek bekleyen native
  kayıt oluştu. Yalnız test paketi force-stop edildi. Android onay penceresi
  önde kaldığı için ilk yeniden açma denetimi uygulama ekranına ulaşamadı.
  Kullanıcı eski pencerede İptal'e dokunduktan sonra test paketi yeniden açıldı.
- Yeniden açılışta yeni native taşıma isteği **0**, yeni işlem engelli.
  Manuel doğrulamada **1** salt okunur native sorgu ve **0** yeni taşıma isteği
  gözlemlendi. Kesin Android makbuzu bulunmadığı için **100 UNKNOWN ve
  101 NOT_REQUESTED** kaldı. Native günlükte tek bekleyen kayıt korundu.
- Yalnız ENG-22 test paketinin seçili fotoğraf izni kaldırıldı. Manuel
  kontrolde native sorgu ve taşıma sayıları **0**, iki sonuç grubu ve engel
  aynı kaldı. Test paketi izinsiz ve kaydı korunmuş durumda bırakıldı.
  Normal uygulama yeniden açıldı, native günlük özeti başlangıçla eşleşti.
- Fiziksel test bu oturumda kesinti ve izin kaybı kapsamındadır. Canlı sistem
  onayından dönüşte executor sahipliği ve kesin native kanıtla engelin
  kalkması ayrı cihaz adımları olarak açıktır. Üretim taşıma kapısı kapalı.
  [ENG-22 takip kaydı](https://github.com/cerentolunay/gallery-cleaner/issues/23)

### 15 Aralık 2026 — Canlı dönüş ve kesin kayıttan kurtarma

Aynı SM-X610 / API 36 tablette yeni eng22receiptsandbox paketi ve
GalleryCleaner_ENG22_Receipt_Fixtures albümüyle 201 üretilmiş görsel
kullanıldı. Sınırlı izin bu albüme verildi. Her iki Android penceresinde
kullanıcı İptal'e dokundu; başarılı taşıma sayısı 0 kaldı.

- Canlı dönüşte aynı uygulama süreci korundu. Flutter kaydı **100 iptal,
  101 gönderilmeyen, 0 belirsiz** oldu. Kurtarma canlı işlemi devralmadı;
  1 native istek ve 0 native kurtarma sorgusu kaydedildi.
- İkinci denemede debug düzeneği Android'in kesin iptal makbuzunu bekledi
  ve Dart sonucunu SQLite'a yazmadan tuttu. Süreç durduruldu. Yeni süreçte
  ürünün AppTrashRecovery gözlemcisi ve controller'ı **1 salt okunur
  sorgu ve 0 yeni taşıma isteği** ile işlemi kapattı. Sonuç **100 iptal,
  101 gönderilmeyen, 0 belirsiz**. Bekleyen kayıt engeli kalktı ve native
  makbuzlar byte olarak aynı kaldı.
- Analiz, 854 Flutter testi, 40 Android native birim testi ve debug test
  APK derlemesi geçti. Normal uygulama tekrar açıldı, native günlük özeti
  korundu. Üretim için gerçek taşıma anahtarı kapalı kaldı.

Debug APK hedefi lib/main_android_trash_orchestration_probe.dart,
Gradle ayarları galleryCleanerFixtureSandbox=true ve
galleryCleanerFixtureRun=receipt, Dart define ENG22_RECEIPT_TEST=true.


## 12 Aralık 2026 — ENG-22 hata kurtarma ve doğrulama

Yerel `feature/eng-22`, ENG-21 ve önceki yerel bağımlılıklarının üzerindedir.
Flutter **3.44.0**, Dart **3.12.0**, Windows host. Commit/push/PR/merge/issue
kapanışı yapılmadı. Yeni commit'in bağımsız temiz checkout doğrulaması, kaynak
manifesti ve APK hash'i bu kayıtta henüz yoktur.
[Kurtarma sözleşmesi](trash-recovery.md), [teslim/PR taslağı](eng-22-delivery.md).

| Kontrol | Sonuç | Süre |
|---|---|---|
| `flutter analyze --no-pub` | **No issues found / PASS / exit0** | **6,3 s** |
| Hedefli recovery application/gerçek SQLite/widget testleri | **85 PASS** | Ayrı süre kaydedilmedi |
| Hedefli navigation/undo/composition regresyonları | **56 PASS** | Ayrı süre kaydedilmedi |
| `flutter test --no-pub --reporter expanded` | **681/681 PASS / exit0** | **31,6 s** |
| `flutter build apk --debug --no-pub --target lib/main.dart` | **PASS / exit0** | **61,5 s**, Gradle **57,6 s** |

Hedefli koşular tam paketle örtüşür; test sayıları birbirine eklenmez. Pub/codegen,
l10n/format/token kontrolünün ayrı komut sonuçları bu bölümde aktarılmadı;
onlar için yeni bir temiz checkout başarısı iddia edilmez. APK derlemesi cihaz
kurulumu veya gerçek sistem kabulü değildir.

- İlk analiz brace lint'leri nedeniyle **FAIL** verdi; koşullu bloklar düzeltildi.
- İlk tam paket route/harness/composition hatalarıyla **FAIL** verdi. ENG-22
  startup journal okuması artık gerçek DB açtığı için önceki DB-free startup
  beklentisi, üretim composition + gerçek in-memory SQLite ile güvenli tarama
  doğrulamasına çevrildi. Navigation'ın ayrı fake session deposu için boş sentetik
  recovery repository sağlandı; gerçek platform DB hatası route testlerini
  ilgisiz biçimde bloklamaz. Preview eylemleri kaydırılarak görünür yapıldı;
  panel testi uygulama tema extension'ıyla bağlandı. Assertion kaldırılmadı,
  test skip edilmedi. Düzeltmelerden sonraki tam sonuç **681/681 PASS**.
- Startup/resume ve manuel kontrol yalnız `reconcile` kullanır. STAGED partiler
  NOT_REQUESTED olur; sabit gönderilmiş çocuk kimliği ve tam item kümesi dışında
  native sorgu yoktur. Kalıcı lease eski yanıtı reddeder; terminal receipt'ler
  korunur. Timeout, yetersiz izin/destek, eksik/bozuk cevap ve DB hatası yeni
  taşıma isteği doğurmaz; UNKNOWN/global kilit sürer.
- Canlı executor ve recovery aynı `TrashWorkLock` kullanır. Sistem penceresinden
  resumed olayı, henüz sonucunu kaydeden yürütmeyi erken devralmaz. Recovery için
  ek router refresh listener'ı kaldırıldı; `lib/app/router.dart` ENG-22 kaynak
  değişikliği içermez. İzin reddedilmiş/restricted olsa da permission yüzeyinde
  belirsizlik açıklaması ve salt okunur durum kontrolü görünür.
- Kaynak değişiklikleri şema/migration/lockfile veya native/PhotoKit davranışını
  değiştirmez. Üretim taşıma kapısı **false** kalır. Fotoğraf içeriği, kimliği ve
  dosya yolu ürün loglarına eklenmedi; testler sentetik fixture kullanır.
- Gerçek Android sistem onayı/iptali, foreground/background, süreç ölümü ve
  TalkBack kabulü **NOT RUN**. Yeni APK kurulumu veya fotoğraf taşıma yapılmadı.
  iOS native/iPhone/VoiceOver **BLOCKED — Mac/Xcode ve cihaz doğrulaması yok**.
  İnsan review, CI ve mağaza/yayın kabulü iddia edilmez; issue kapanışı bekleyen
  platform kabulünün yerine geçmez.

## 12 Aralık 2026 — ENG-21 toplu onay orkestrasyonu

`feature/eng-21`, base **ae4dbe213707f8680827b84ef7f55d8969ad856a** + ENG-18/19/20
yerel kaynakları. Commit/push/merge/issue kapanışı yapılmadı. Önceki kabul
engelleri açık. [İşlem sözleşmesi](trash-orchestration.md),
[dosyalar, riskler ve PR taslağı](eng-21-delivery.md).

Windows / Flutter **3.44.0** / Dart **3.12.0**. Ayrı yeni
`eng-21-verification` worktree'si aynı base + kaynak snapshot'ıyla doğrulandı;
yeni commit'in temiz Git checkout'ı değildir. Son 51 Dart/ARB/Kotlin/XML
manifesti `build/eng21/source-manifest-final.json`, SHA-256
**a684675a5001a6cf1cbbc1316484178d7bcebb59db3bf6c2a9c56cfef2fddfd9**.

| Komut | Sonuç | Süre |
|---|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS / exit0 | 4,5 s |
| `dart run build_runner build` | PASS / exit0 | 56,9 s |
| `flutter gen-l10n` | PASS / exit0 | 2,1 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / 199 dosya, 0 fark | 2,3 s |
| `flutter analyze --no-pub` | No issues found / exit0 | 9,3 s |
| `flutter test --no-pub --reporter expanded` | **637/637 PASS / exit0** | 32,9 s |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit0 | 4,3 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` | PASS / exit0 | 16,1 s (Gradle 13,3 s) |

CONTRIBUTING sırası ilk snapshot'ta 636 test/APK dahil geçti. Son UI incelemesi
belirsiz işlemden güvenli çıkış davranışını düzeltti ve bir widget testi ekledi;
ardından format, analyze, **tam test paketi** ve APK son snapshot'ta tekrarlandı.
Tablodaki bu dört satır son koşudur; paket/generated/token girdileri değişmez.
592 testlik ENG-20 tabanına **45 yeni test**: gerçek SQLite/application 36 ve
ekran/controller 9. Odaklı koşular bu testlerle örtüşür, tam suite'e eklenmez.

- Açık app cancel, kapalı ürün kapısı ve unsupported capability: journal/native
  isteği yok. Missing/favorite true/null/yanlış kimlik/izin kaybı tam seçimi
  durdurur; sessiz alt küme onayı yok.
- Gerçek SQLite: sabit 201 item → 100/100/1, her native çağrıdan önce REQUESTED
  ve EXECUTING commit'i; double confirm ve ikinci use case instance'ı tek native
  istek; stale revision/subset/reorder/duplicate ve transaction içi izin kaybı rollback.
- Sistem cancel/failed/UNKNOWN ikinci partide kalanları NOT_REQUESTED tutar.
  Karar event'leri ve aday kararları korunur. Mixed item sonuçları kısmi sayılır;
  geç timeout cevabı UNKNOWN'u kendiliğinden başarıya çeviremez. Native retry ve
  otomatik reconcile çağrısı sayısı sıfır.
- Tek kullanımlık/out-of-order/payload claim, sonuç overwrite engeli, idempotent
  finish, global başka oturum engeli, lost begin acknowledgment ve
  claim/record/finish SQL trigger hataları doğrulandı. Disk kapanıp açıldıktan
  sonra REQUESTED korunur ve native tekrar gönderilmez.
- UI: stale izin epoch'unda confirm kapalı; native beklerken Undo/Review/double
  confirm/back kilitli; sonuç gelince ayrı item sayıları; UNKNOWN veya belirsiz
  DB yazımında refresh sonrası da ortak kilit korunur. Belirsizlikte swipe
  kararları kapalı, ekrandan çıkış açıktır. TR/EN sonuçlar 320px/%200 PASS.
- İlk geliştirme analyze koşuları **FAIL** (DTO alan adı/const ve lint);
  düzeltildi, logları korunur. Assertion kaldırılmadı, skip eklenmedi; nihai
  analyze ve bütün testler PASS. Kaynak logları `build/eng21/`, verification
  logları `build/eng21-clean/`.
- Son kaynak/verification manifest farkı **0**. Altı korunan dosya (pubspec,
  lockfile, üç generated DB, frozen v1 schema) base ile normalize olarak aynı.
  ENG-20 parent hash farkı **0**, main temiz; `git diff --check` exit0. Native
  kaynak değişmedi; Kotlin paketi bu görevde tekrar çalıştırılmadı.
- APK artifact `build/artifacts/eng21-main-debug.apk`, SHA-256
  **65544e8fa68091a7664a6e24c4c75a2fcacdc2d6e3c13459490e00dcf2334986**.
  Telefona kurulmadı. Mevcut photo_manager KGP uyarısı sürer.
- Ürün taşıma kapısı **false**: Android ENG-19 gerçek sistem iptali/onayı ve
  lifecycle kabulü **NOT RUN**. iOS PhotoKit/Mac/Xcode/iPhone **BLOCKED**.
  Gerçek telefon kurulumu, fixture taşıması, insan TalkBack/VoiceOver, 50k
  profil ve CI **NOT RUN**. Kişisel galeriye erişim/taşıma yapılmadı.
  ENG-22 başlangıç recovery ve ENG-24 sonuç/geçmiş bu görevin kapsamı değildir;
  bu kanıt issue kapanışı veya üretim kapısını açma onayı değildir.

## 12 Aralık 2026 — ENG-20 iOS destek kapısı (native BLOCKED)

- PM sıradaki görevin geliştirilmesini istedi ve GitHub kapanışlarını kendisi
  yapacağını belirtti. `feature/eng-20`, `ae4dbe2` tabanı + önceki ENG-18/19'un
  51 yerel dosyası korunarak açıldı. Önceki ENG-19 worktree dosya hash farkı **0**.
  Commit/push/PR/merge/issue durumu değiştirilmedi. ENG-19 cihaz kabulü açık kalır.
- Mac/Xcode yok: roadmap'in Mac olmayan ortam için belirttiği Dart unsupported
  adaptör, composition ve native test planı hazırlandı. Swift, Info.plist,
  PhotoKit ve iPhone kabulü **BLOCKED**; iOS DONE/release-ready değildir.
- Kaynak worktree: Flutter 3.44.0 / Dart 3.12.0 / Windows. Pub get offline ve
  enforce-lockfile PASS (6,5 s), format 192 dosya PASS (2,6 s), analyze
  No issues PASS (50,2 s); odaklı platform paketi **35 PASS** (19,2 s).
  Paket **19 yeni ENG-20 + 16 mevcut Android kanal testidir**; full suite'e
  ayrıca eklenmez. Hatalı test gizlenmedi; bu kapsamda ilk kontroller PASS.
- Yeni testler: unsupported istek, geçmiş belirsizliği UNKNOWN tutan reconcile,
  immutable sonuç, opaque iOS referansı, tekrar, iOS'ta supported cevap veren
  mock kanala bile sıfır çağrı; web/desktop matrisi ve gerçek Riverpod platform
  seçimi. Override/fake testleri Windows host'udur; gerçek iOS testi değildir.
- Ayrı `eng-20-verification`: aynı base + commit öncesi 42 dosyalı
  Dart/ARB/Kotlin/XML kaynak snapshot'ı. Manifest `build/eng20/source-manifest.json`,
  SHA-256 **aec75a6b945a02aa8c6e4bb49d4d5bd327c6793908c3242288d51a4070f0ef3c**.
  Kaynak/verification farkı **0**. Yeni commit'in temiz checkout'ı değildir.
- Lockfile, pubspec, üç generated DB dosyası ve frozen schema içerikleri base
  ile aynı: **6 korunan dosya**. Android native dosyaları ENG-19 ile aynı,
  iOS Runner değişmez. Migration veya yeni dependency yok. Native taşıma,
  izin penceresi, ADB, telefon kurulumu veya galeri erişimi yapılmadı.
- Taze snapshot CONTRIBUTING sonuçları: pub get PASS / exit0 / 4,0 s;
  build_runner PASS / exit0 / 52,8 s; gen-l10n PASS / exit0 / 1,8 s;
  format **192 dosya, 0 değişiklik**, exit0 / 1,8 s; analyze **No issues found**,
  exit0 / 5,9 s; tüm host suite **592/592 PASS**, exit0 / 38,0 s; token check
  PASS / exit0 / 3,7 s. 592 = önceki 573 + 19 yeni test. Loglar kaynakta
  `build/eng20/`, verification'da `build/eng20-clean/` altında.
  Normal Android `flutter build apk --debug --no-pub --target lib/main.dart`
  **PASS / exit0 / 61,0 s** (Gradle 58,3 s). Artifact
  `build/artifacts/eng20-main-debug.apk`, SHA-256
  `76ab14c32195b813ed62a1ce5248205456170424f6268f8df7b17990e31a532b`;
  telefona kurulmadı. Mevcut photo_manager KGP uyarısı korunur. Kaynak ve
  verification `git diff --check` exit0; main temiz, önceki worktree değişmez.
  iOS imzasız/signing derlemesi ve gerçek iPhone **BLOCKED**; Android cihaz,
  web tarayıcı çalıştırması, TalkBack/VoiceOver, CI ve mağaza kabulü **NOT RUN**.
- [Sözleşme ve Apple kaynakları](ios-trash-validation.md),
  [dosyalar/teknik gerekçe/PR taslağı](eng-20-delivery.md).

## 12 Aralık 2026 — ENG-19 Android native köprü (yerel, kabul sürüyor)

Yeniden bağlantı oturumu: USB debug onayı sonrası cihaz `device`; kurulu
APK SHA-256 son probe artifact ile eşleşti. READ_MEDIA_IMAGES ve selected-media
izin bayrakları true. Aynı 100 sentetik fixture katalog/hash kontrolünden
geçerek yüklendi; native journal **0 kayıt / 0 unresolved**. Test edilmiş
kaynak manifestinde değişiklik yok. İlk sistem iptal adımı hâlâ kullanıcı
eylemini bekliyor; bu kontrol cihaz iptal/onay/busy kabulü olarak sayılmadı.
GitHub bağlantısı tekrar sorgulandı: connections boş, GitHub araçları yok,
CLI oturumsuz; kimliksiz public API 404. Yeni commit/push/issue kapanışı yok.

- `feature/eng-19`, base `ae4dbe213707f8680827b84ef7f55d8969ad856a` + ENG-18'in
  33 yerel dosyası korunarak açıldı. Commit/push/PR/merge/issue kapatma yapılmadı.
  `eng-19-verification`, aynı base üzerinde commit öncesi kaynak snapshot'ıdır;
  yeni yayımlanmış commit'in temiz checkout'ı olarak sunulmaz.
- Flutter 3.44.0 / Dart 3.12.0 / Windows. İlk analyze, debug harness'taki beş
  braces lint'i nedeniyle FAIL; düzeltildi. Kaynakta analyze PASS; sürümlü
  kanal paketi **16 PASS**, tam suite **573/573 PASS** (35,1 s); Kotlin ilk koşu
  **22/22 PASS** (24,3 s). İlk test APK derlemesi PASS (84,7 s).
- Taze snapshot CONTRIBUTING sırası: pub get offline/enforce-lockfile PASS
  8,8 s; build_runner PASS 79,6 s; gen-l10n PASS 2,6 s; format 188 dosya/
  0 değişiklik PASS 2,7 s; analyze No issues PASS 11,2 s; tam Flutter suite
  **573/573 PASS**, 51,9 s; token check PASS 5,7 s; normal APK PASS 66,5 s.
- 551 taban testine 16 kanal + 6 debug-controller testi eklenmiştir. Versiyon,
  operation/ref/batch/alias doğrulaması; exact sonuç coverage; doğrulanmamış
  success/cancel rejection; typed hata/eksik kanal; timeout'ta tek çağrı ve geç
  cevabı kabul etmeme; immutable input/output; fixture yüklemede native mutation
  olmaması; UNKNOWN ve reopening gate; açık reconcile ve opt-in recreation kapsanır.
- Native core; write-before-launch, tek aktif işlem, aynı kimlik/payload replay,
  restart, bozuk/yazılamayan journal, preflight all-or-none, cancel/onay +
  IS_TRASHED, partial UNKNOWN, stale callback, immutable terminal receipt ve
  read-only reconcile testleri içerir. İncelemede null/eski Activity kapanışının
  başka isteğin live lease'ini etkileyebilme köşesi bulundu; lease operationId
  sahibine bağlandı ve **3** regression testi eklendi. Son native
  `gradlew.bat :app:testDebugUnitTest --console=plain -Ptarget=lib/main.dart`
  **25/25 PASS**, exit0, 32,2 s (yeni core/lease20 + mevcut prototype5).
  Dart kaynakları bu düzeltmede değişmedi.
- Aynı son native kaynaklarla normal APK PASS / exit0 / 15,9 s; son debug probe
  APK PASS / exit0 / 22,0 s. Normal artifact SHA-256
  `70ec53752d4cb0da4dc52d8610c302143319009370f0c36117d6b41fbe05fdcd`,
  son probe artifact SHA-256
  `96f8c8723085f2c7cc046573ccd70b0cd0b46a8b82612198128c35791034395e`.
  photo_manager KGP ve Gradle deprecation uyarıları mevcut; paket/SDK yükseltmesi
  bu görevde yapılmadı.
- Son normalize 38 Dart/ARB/Kotlin/XML kaynak manifesti
  `build/eng19/source-manifest.json`, SHA-256
  **1a94e6613e2ea2b5155ea97db0182edfcea12a46d84bedabcfd74ca8cef30257**.
  Lockfile, üç generated DB dosyası ve frozen schema base ile aynı; migration yok.
- Samsung **SM-A336E / Android 16 / API 36**: kullanıcı USB debug iznini verdi.
  Eski ENG-06 unresolved=false kontrolünden sonra `adb install -r` PASS;
  uninstall/clear kullanılmadı. İlk test artifact SHA-256
  `b0054b2a7809272d70fa20ec17bc8477fbb5afc921490c1e5dd39dcb9904a7f1`.
  Capability=supported; private katalogla sabitlenen **100** sentetik 64×64 PNG'nin
  albüm/MIME/orijinal-byte hash kontrolü PASS. Kişisel albüm enumeration yok.
  Uygulama içi Keep fixtures sonrası journal kayıt sayısı **0**, unresolved **0**.
- Android sistem iptal/onay/busy, Activity recreation, işlem sonrası yeniden
  açılış ve sistem çöp kutusu gözlemi henüz **NOT RUN**. İlk sistem iptal adımı
  için kullanıcı yanıtı bekleniyor. API<30 cihaz, diğer üreticiler ve gerçek
  limited/revoked varyantları NOT RUN; unsupported unit/fake kapsamındadır.
  iOS **BLOCKED** (Mac/Xcode yok); CI, TalkBack, profil/50k ve mağaza kabulü NOT RUN.
- Son lease düzeltmesini taşıyan probe APK `adb install -r` PASS; Activity start
  exit0. Ön kontrol native journal **0 kayıt / 0 unresolved**. Hemen ardından
  cihaz USB'den ayrıldı; `adb devices -l` listesi boş. Son APK ekran kontrolü,
  sistem testi ve normal APK'ya dönüş bekliyor. Kullanıcıdan yeniden bağlantı
  istendi; cihazda veri temizliği/fixture silme yapılmadı.
- Ürün Review sistem aksiyonu kapalıdır; ENG-21/22 orkestrasyonu eklenmedi.
  Kalıcı silme/fallback/otomatik retry yok. Native receipt silinerek UNKNOWN
  gizlenmez. Test sonunda normal APK'ya dönüş ancak unresolved=0 kontrolüyle
  yapılır. [Sözleşme](android-trash-bridge.md), [teslim/PR taslağı](eng-19-delivery.md).

## ENG-01 · 4 Aralık 2026

- **Taban commit:** a8bf005
- **Ortam:** Windows 11 x64, Flutter 3.44.0, Dart 3.12.0, Android SDK API 36.
- **Test projesi:** Depo dışında Android hedefli geçici Flutter sayaç örneği. Depo bu commit'te ürün dokümantasyonu içeriyor.

| Komut | Durum | Sonuç |
|---|---|---|
| `git --version`, `flutter --version`, `dart --version` | **PASS** | Sürümler doğrulandı. |
| `flutter doctor -v`, `flutter devices` | Çalıştırıldı | Flutter ve Android SDK bulundu. Doctor, ek Android lisansları ve Windows masaüstü C++ araçları için uyarı verdi. |
| `flutter pub get` | **PASS** | Geçici örneğin bağımlılıkları çözüldü. |
| `flutter analyze --no-pub` | **PASS** | Analiz sorunu bulunmadı. |
| `flutter test --no-pub` | **PASS** | Sayaç widget testi geçti (1 test). |
| `gradlew.bat --version` | **PASS** | Gradle 9.1.0 ve Temurin 25.0.3 doğrulandı. |
| `flutter build apk --debug --no-pub` | **PASS** | Debug APK üretildi. `aapt dump badging` ile geçici örneğin paket kimliği doğrulandı. |
| `adb devices`, `adb install`, `adb shell am start -W`, UI Automator ve `adb shell input tap` | **PASS** | Samsung SM-A336E, Android 16 (API 36). APK kuruldu ve MainActivity açıldı. Sayaç ekranı ön planda doğrulandı. Düğmeye basıldığında sayaç 10 → 11 oldu. |
| Ürün uygulamasında analiz ve test | **NOT RUN** | Ürün Flutter projesi henüz oluşturulmadı. |
| iOS cihaz testi | **BLOCKED** | Windows ortamında Xcode ve iOS cihaz doğrulaması yapılamıyor. |

Geçici örneği yeniden oluşturmak için PowerShell'de aşağıdaki komutlar kullanılabilir. Çıktı dizini geçici bir konumdur.

```powershell
$smoke = Join-Path $env:TEMP ('gallery-cleaner-smoke-' + [guid]::NewGuid().ToString('N'))
flutter create --platforms=android --project-name gallery_cleaner_smoke $smoke
Set-Location -LiteralPath $smoke
flutter analyze
flutter test
flutter build apk --debug
adb devices
```

## ENG-02 · 4 Aralık 2026

- **Taban commit:** a8bf005
- **Ortam:** Windows 11 x64, Flutter 3.44.0, Dart 3.12.0, Temurin 25.0.3 ve Android SDK API 36.
- **Temiz kaynak kopyası:** Git'in gördüğü kaynak dosyaları geçici bir dizine kopyalandı. Testler bu dizinde yeni paket yapılandırmasıyla çalıştı.

| Komut veya kontrol | Durum | Sonuç |
|---|---|---|
| `flutter pub get` ve temiz kopyada `flutter pub get --enforce-lockfile` | **PASS** | Bağımlılıklar kuruldu. Temiz kopyada `pubspec.lock` değişmedi. |
| `dart format --output=none --set-exit-if-changed lib test` | **PASS** | İki Dart dosyası biçim kontrolünden geçti. |
| `flutter analyze --no-pub` | **PASS** | Temiz kaynak kopyasında sorun bulunmadı. |
| `flutter test --no-pub` | **PASS** | Başlangıç ekranı widget testi geçti (1 test). |
| `flutter build apk --debug --no-pub` ve `aapt dump badging` | **PASS** | Debug APK üretildi. Uygulama adı ve geçici Android kimliği doğrulandı. |
| `git check-ignore --verbose` ve `git ls-files` | **PASS** | Derleme çıktısı, yerel Android ayarları, örnek imzalama yolları ve ortam dosyaları yok sayılıyor. `pubspec.lock` Git kapsamına dahil. |
| Fiziksel Android cihazda ENG-02 ekranı | **NOT RUN** | Başlangıç ekranı widget testiyle, Android projesi debug APK derlemesiyle doğrulandı. |
| iOS derlemesi ve cihaz testi | **BLOCKED** | macOS ve Xcode gerekiyor. Runner yapılandırmasındaki geçici bundle ID dosya üzerinden doğrulandı. |

Android ve iOS uygulama kimlikleri geliştirmeye özel geçici değerlerdir. Yayın için ekip onaylı kimlikler kullanılmalıdır.

## ENG-03 · 4 Aralık 2026

- **Taban commit:** a8bf005. ENG-02 çalışma kopyasının kaynak dosyaları bu dala yerel olarak aktarıldı.
- **Ortam:** Windows 11 x64, Flutter 3.44.0, Dart 3.12.0, Android SDK API 36.
- **Bağımlılık:** flutter_riverpod 3.5.0. Pub.dev sürüm bilgisi, paket manifesti, değişiklik günlüğü ve MIT lisansı incelendi.

| Komut veya kontrol | Durum | Sonuç |
|---|---|---|
| `flutter pub get --enforce-lockfile` | **PASS** | Riverpod 3.5.0 kilit dosyasından çözüldü. |
| `dart format lib test`, `flutter analyze --no-pub` | **PASS** | Dokuz Dart dosyası biçimlendirildi. Analiz sorunu bulunmadı. |
| `flutter test --no-pub` | **PASS** | Üç widget testi geçti. Uygulama girişi örnek galeriyi gösterdi, override ekrandaki örnek sayısını değiştirdi ve hata durumu görüntülendi. |
| Dart VM üzerinde çekirdek ve galeri sözleşmeleri | **PASS** | Geçici saf Dart betiğinde galeri kaynağı, Result/Failure ve Clock Flutter motoru olmadan çalıştı. |
| `flutter build apk --debug --no-pub` ve `aapt dump badging` | **PASS** | Android debug APK üretildi. Geçici paket kimliği korundu ve medya okuma izni eklenmedi. |
| Fiziksel Android cihazda ENG-03 ekranı | **NOT RUN** | Örnek durumlar widget testinde doğrulandı. |
| iOS derlemesi ve cihaz testi | **BLOCKED** | macOS ve Xcode gerekiyor. |

## ENG-04 · 4 Aralık 2026

- **Taban:** f04f8e4. GitHub üzerindeki birleştirme tabanı 364ce47 aynı kaynak ağacını içeriyor.
- **Ortam:** Windows 11 x64, Flutter 3.44.0, Dart 3.12.0, Android SDK API 36.
- **Test verisi:** İki albüme dağıtılmış 10 sentetik medya kaydı. Aynı çekim zamanına sahip kayıtlar ve eksik metadata eklendi.

| Komut veya kontrol | Durum | Sonuç |
|---|---|---|
| `flutter pub get --offline --enforce-lockfile` | **PASS** | Mevcut kilit dosyasından bağımlılıklar kuruldu. |
| `dart format lib test`, `flutter analyze --no-pub` | **PASS** | 24 Dart dosyası kontrol edildi. Analiz sorunu bulunmadı. |
| `flutter test --no-pub` | **PASS** | 12 yeni domain ve sentetik kaynak testi ile 3 mevcut widget testi geçti. Kimlik eşitliği, nullable metadata, tarih sınırları, kararlı sayfalama, geçersiz cursor ve ayrı silme sonuçları doğrulandı. |
| Dart VM üzerinde modeller ve portlar | **PASS** | Sentetik galeri, oturum model ve portları Flutter motoru olmadan derlenip çalıştı. |
| `flutter build apk --debug --no-pub` ve `aapt dump badging` | **PASS** | APK üretildi. Geçici paket kimliği korundu ve medya okuma izni eklenmedi. |
| `adb -d install -r`, `adb -d shell am start -W` ve UI Automator | **PASS** | Galaxy Tab S9 FE+ (SM-X610), Android 16 (API 36). Debug APK USB üzerinden kuruldu. Gallery Cleaner başlığı ve Sample photos: 3 alanı tablette görüldü. |
| `flutter test -d <USB_DEVICE_ID> integration_test/eng04_device_test.dart --no-pub --reporter expanded` | **PASS** | Aynı tablette 12 domain ve sentetik kaynak testi ile 3 widget testi geçti (15/15). |
| iOS derlemesi ve cihaz testi | **BLOCKED** | macOS ve Xcode gerekiyor. |

### Fiziksel Android testinin kapsamı

9dc27bf commit kodu USB üzerinden Galaxy Tab S9 FE+ üzerinde doğrulandı. Cihaz koşusu için aynı commit geçici bir klasöre çıkarıldı. Flutter SDK içindeki integration_test paketiyle 15 mevcut test tek koşucuda toplandı ve test APK’sı ayrı bir geliştirme kimliğiyle kuruldu. Galeri verileri sentetikti.

## ENG-05 · 4 Aralık 2026

- **Issue:** #6. **Taban commit:** 084c388. **Dal:** feature/eng-05.
- **Ortam:** Windows x64, Flutter 3.44.0 (framework 559ffa3f75, ayrı SDK çalışma dizini), Dart 3.12.0; Java 21.0.9 (Android Studio JBR), AGP 9.0.1 / Gradle 9.1.0.
- **Bağımlılık:** photo_manager 3.12.0; resmi paket manifesti, Apache-2.0 lisansı, değişiklik günlüğü ve Android kaynakları incelendi. Komşu bağımlılıklar yükseltilmedi.
- **Fixture:** tools/create_eng05_fixtures.py ile üretilmiş 5 geometrik PNG; kişisel fotoğraf kullanılmadı.
- **Not:** Prototip lib/main_android_gallery_spike.dart ile açıkça başlatılır; normal uygulama girişi değişmedi.

| Komut veya kontrol | Durum | Sonuç |
|---|---|---|
| `flutter pub add photo_manager:3.12.0` | **PASS** | Pinli paket ve lockfile eklendi; diğer paketler korundu. |
| `flutter pub get --offline --enforce-lockfile` | **PASS** | Kilitli bağımlılıklar mevcut önbellekten çözüldü. |
| `dart format --output=none --set-exit-if-changed lib test` | **PASS** | 31 Dart dosyası, biçim farkı yok. |
| `flutter analyze --no-pub` | **PASS** | Analiz sorunu yok. |
| `flutter test --no-pub` | **PASS** | 31/31 test: 15 mevcut ve 16 yeni adaptör/widget testi. Native kanal testleri sadece log kapatma, izin, fixture albümü, sınırlı kayıt listesi ve thumbnail çağrılarına izin verir; beklenmeyen native çağrı test başarısızlığına yol açar. |
| `flutter build apk --debug --no-pub --target lib/main_android_gallery_spike.dart` | **PASS** | Debug APK üretildi (ilk Gradle koşusu 372 saniye). Eksik Build Tools 36.0.0, mevcut kabul edilmiş lisansla kuruldu. |
| Birleşik Android manifest incelemesi | **PASS** | Fotoğraf okuma + seçili medya izni mevcut; video/ses/konum/yazma veya geniş dosya erişim izni yok. READ_EXTERNAL_STORAGE maxSdkVersion=32. Önceki minSdk 24 / targetSdk 36 korundu. Debug INTERNET izni Flutter debug manifestinden gelir. |
| `python tools/create_eng05_fixtures.py build/eng05-fixtures`, `adb -d push`, medya tarama broadcast'i | **PASS** | İlk bağlı SM-A336E Android 16/API 36 cihazına yalnız 5 sentetik fixture eklendi. |
| `adb -d install -r`, `adb -d shell am start -W` | **PASS** | USB bağlantısı/onay engeli kullanıcı tarafından giderildikten sonra debug APK SM-A336E Android 16/API 36 cihazına kuruldu ve prototip açıldı. |
| Gerçek cihazda tam fotoğraf erişimi | **PASS** | Ekranda authorized ve 5 fixture etiketi görüldü; yalnız sentetik kareli thumbnail'ların görsel kontrolü yapıldı. Ekran görüntüsü build klasöründe kaldı, Git'e eklenmedi. |
| Gerçek sistem penceresinden Reddet | **PASS** | permission_deny_button resource-id ile seçildi; ekran denied / No photos loaded gösterdi, çökme olmadı. İlk koordinat denemesinde tam erişim görüldüğünden o deneme reddetme kanıtı sayılmadı; doğru sistem düğmesiyle yeniden doğrulandı. |
| Android seçili fotoğraf erişimi | **PASS** | Kullanıcı sistem seçicisinde yalnız iki sentetik fixture seçti. Ekran limited / Accessible fixtures: 2 ve fixture_1/2 etiketlerini gösterdi. READ_MEDIA_IMAGES=false ve READ_MEDIA_VISUAL_USER_SELECTED=true bayrakları doğrulandı. Kişisel medya etiketleri toplanmadı. |
| İzinleri ADB ile kaldırıp yeniden açma | **PASS** | Yalnız geliştirme uygulamasının fotoğraf izinleri kaldırıldı; açılışta denied ve boş görünüm doğrulandı. Bu kontrol Android ayar ekranından iptal testinin yerine sayılmadı. |
| Android ayar ekranından izin iptali ve dönüş | **PASS** | Kullanıcı fotoğraf iznini Android uygulama ayarlarından kaldırdı. SM-A336E Android 16/API 36 cihazında READ_MEDIA_IMAGES=false ve READ_MEDIA_VISUAL_USER_SELECTED=false doğrulandı. Zaten açık prototip denied / No photos loaded gösterdi; önceki fixture etiketleri ve thumbnail listesi yoktu. UI Automator assertion'ları bu durumu ve Refresh sonrasında da denied kaldığını, otomatik izin penceresi açılmadığını doğruladı. Doğrulanan uygulama kodu: 7c0514d. |
| Android 11–12 / 13 / 14–15 cihaz matrisi | **NOT RUN** | Bu sürümlerde erişilebilir test cihazı henüz doğrulanmadı; API 36 kanıtı bunların yerine geçmez. |
| iOS derlemesi / cihaz testi | **BLOCKED** | Windows ortamı; bu Android prototipinin kapsamı dışında. |

### Düzeltilen ilk koşu hataları

İlk yeni test koşusu iki test dosyasında derleme hatasıyla başarısız oldu: void lifecycle çağrısına await ve mevcut olmayan test yardımcısı kullanımı. Düzeltildi. Statik analiz daha sonra gereksiz typed_data importunu bildirdi; Windows satır sonu farkı nedeniyle ilk kaldırma denemesi etkisiz kaldı, import düzeltilerek analiz ve tüm testler yeniden geçirildi. Başarısız ilk koşular gizlenmedi.

### Risk ve geri dönüş

İzin penceresi davranışı OEM/OS sürümüne bağlıdır. Prototip yalnız fixture albümünü ve beş sentetik dosya etiketini işler; üretim galerisi, MediaId/volume mapping ve üretim sayfalaması bu görevde eklenmedi. Ayarlardan dönüşte provider geçersiz kılınır; eski sonuçlar ve thumbnail'lar atılır. Native hata içeriği loglanmaz. Mevcut projede android.builtInKotlin=false kullanıldığından Flutter gelecekteki KGP uyumluluğuna dair uyarı verdi; derleme başarılı, Kotlin geçişi bu göreve eklenmedi. Normal giriş dosyasıyla çalıştırmak mevcut sentetik başlangıç ekranını açar; gerekirse ENG-05 commit'i geri alınabilir. Cihaz fixture'ları otomatik silinmez.

### Son cihaz kabulü

4 Aralık 2026 tarihinde kullanıcı Android ayarlarından fotoğraf iznini kaldırdıktan sonra gerçek cihaz kontrolü tamamlandı. `adb -d shell dumpsys package test.gallerycleaner.gallery_cleaner` ile yalnız fotoğraf izin bayrakları, UI Automator ile yalnız prototipin erişilebilirlik etiketleri kontrol edildi. Dönüşte ve Refresh sonrasında denied durumu, eski fixture listesinin yokluğu ve otomatik izin penceresi açılmaması assertion ile PASS. Kod değişmediği için önceki 31/31 otomatik test ve debug APK sonuçları geçerlidir; bu belge güncellemesinde test paketi yeniden çalıştırılmadı. Android 11–15 NOT RUN ve iOS BLOCKED sınırları korunur.

## ENG-06 · 4 Aralık 2026

- **Issue:** #7. **Dal:** feature/eng-06. **Taban:** origin/main, 084c388; ENG-05 PR #36 merge edilmeden bağımsız spike hazırlandı.
- **Ortam:** Windows x64; Flutter 3.44.0 / Dart 3.12.0, Java 21.0.9 (Android Studio JBR), AGP 9.0.1 / Gradle 9.1.0.
- **Veri:** tools/create_eng06_fixture.py ile üretilen tek geometrik PNG. Gerçek kişisel fotoğraf kullanılmaz.
- **Yeni Dart bağımlılığı:** Yok. Kotlin birim testleri için JUnit 4.13.2 testImplementation eklendi.
- **Giriş:** lib/main_android_trash_spike.dart; normal uygulama ve ENG-05 dalı değiştirilmedi.

| Komut / kontrol | Durum | Sonuç |
|---|---|---|
| `flutter pub get --offline --enforce-lockfile` | **PASS** | Main tabanındaki lockfile korundu; yeni Dart paketi yok. |
| `flutter analyze --no-pub` | **PASS** | İlk koşudaki iki curly-braces uyarısı giderildi; analiz temiz. |
| `flutter test --no-pub` | **PASS** | Son tam koşuda 28/28 test geçti (15 mevcut + 13 yeni). Zaman aşımı, geç callback, uygulama onayı, tekrar istek engeli ve salt okunur reconciliation doğrulandı. |
| `flutter build apk --debug --no-pub --target lib/main_android_trash_spike.dart` | **PASS** | İlk debug APK 49,6 saniyede üretildi. Yinelenen native callback korumasından sonra 30,8 saniyelik derleme de başarılı. |
| `android/gradlew.bat :app:testDebugUnitTest --console=plain` | **PASS** | TrashProbePolicyTest: 5 test, 0 hata/başarısızlık. Approval + IS_TRASHED kombinasyonları, URI ve operationId sınırları doğrulandı. |
| Kaynak incelemesi | **PASS** | Yalnız sabit fixture sorgusu, createTrashRequest(..., true), dar doğrulama sorgusu. Kalıcı silme, File.delete, ContentResolver.delete, keyfî URI girdisi ve medya logu yok. |
| `python tools/create_eng06_fixture.py build/eng06-fixture` | **PASS** | EXIF içermeyen tek geometrik PNG üretildi; var olan dizin ezilmedi. |
| Gerçek cihazda kurulum ve izinsiz başlangıç | **PASS** | USB onayı sonrasında debug APK SM-A336E / Android 16 cihazına kuruldu. Başlangıçta status=permissionDenied, verified=false; trash düğmesi devre dışı. Tek sentetik PNG ayrı fixture klasörüne eklendi. Kurulum sürerken erken UI dump denemesi XML parse hatası verdi; kurulum tamamlandıktan sonraki kontrol başarılı. |
| Gerçek cihazda sistem iptali | **PASS** | SM-A336E / Android 16: kullanıcı Android sistem penceresinde İptal seçti. Uygulama status=cancelled ve verified=true gösterdi; native IS_TRASHED=false kontrolü fixture’ın korunduğunu doğruladı. Yeni istek yalnız tekrar açık onay ile başlatılabilir. |
| Gerçek cihazda sistem onayı ve IS_TRASHED | **PASS** | Kullanıcı yalnız sentetik eng06_fixture.png için uygulama ve Android sistem onayını verdi. SM-A336E / Android 16: status=success, verified=true; native IS_TRASHED=true sorgusu doğruladı. Yeni trash isteği düğmesi devre dışı. Kişisel medya kullanılmadı. |
| Tamamlanan işlemden sonra soğuk başlangıç | **PASS** | adb force-stop ve am start -W sonrası status=success, verified=true korundu; yeni trash isteği kapalı. İlk erken UI kontrolü etiket döndürmedi; ekran hazır olunca tekrar kontrol doğrulandı. Bu test, sistem penceresi açıkken process death testinin yerine geçmez. |
| Process death / Activity recreation sırasında gerçek cihaz kurtarma | **NOT RUN** | Journal ve UNKNOWN engeli kodda mevcut; gerçek callback kaybı senaryosu henüz cihazda denenmedi. Saf politika ve kanal testleri cihaz lifecycle kanıtı yerine geçmez. |
| Diğer Android sürümleri / OEM matrisi | **NOT RUN** | Fiziksel kontrol yalnız SM-A336E / Android 16 ile sınırlı. |
| iOS | **BLOCKED** | Android-only spike; Windows ortamı. |

İlk analiz koşusu blok parantezi uyarıları nedeniyle başarısız sayıldı ve düzeltildi. Gradle, mevcut builtInKotlin=false / newDsl=false ayarları ve Kotlin plugin uyumu için deprecation uyarıları veriyor; derleme ve native testler başarılı. Bu görevde Gradle/Kotlin migrasyonu yapılmadı.

Üretim Drift operasyon günlüğü, modern Activity Result entegrasyonu, toplu silme ve tam kurtarma bu prototipin kapsamı değildir. Native journal sistem penceresinden önce commit edilir; belirsiz sonuç yeni istekleri bloke eder. Debug-only tek fixture prototipi üretim güvenlik veya platform kapsama garantisi olarak sunulmaz. Ayrıntılı manuel test ve geri dönüş sınırları: [android-trash.md](spikes/android-trash.md).

## ENG-05 + ENG-06 main entegrasyonu · 7 Aralık 2026

- **Yetki / kapsam:** Kullanıcı iki tamamlanmış prototipi main'e birleştirmeyi ve issue'ları kapatmayı açıkça istedi. ENG-05 kaynak ucu 94f062e (PR #36), ENG-06 kaynak ucu fca678f; entegrasyon tabanı 084c388.
- **Çalışma alanı:** integration/eng05-eng06 dalı ayrı git worktree içinde hazırlandı. Asıl çalışma alanındaki docs/ux-01 dalı, commit edilmemiş UX taslağı ve onun test-evidence.md değişikliği korunuyor; bu entegrasyona dahil edilmedi.
- **Birleştirme:** Yalnız README.md ve docs/test-evidence.md içinde append/append çakışması çıktı; iki dalın eklediği bölümler de korundu. Manifestin aynı izinleri otomatik birleşti; Dart/native kaynak kodu değiştirilmedi.
- **Ortam:** Windows, Flutter 3.44.0 / Dart 3.12.0, Android Studio JBR Java 21.0.9, mevcut AGP 9.0.1 / Gradle 9.1.0.

| Komut / kontrol | Durum | Sonuç |
|---|---|---|
| flutter pub get --offline --enforce-lockfile | **PASS** | ENG-05'in kilit dosyasıyla kuruldu; flutter_riverpod 3.5.0 ve photo_manager 3.12.0 korundu. Entegrasyon yeni paket/sürüm getirmedi. |
| dart format --output=none --set-exit-if-changed lib test | **PASS** | 38 Dart dosyası, değişiklik gerekmiyor. |
| flutter analyze --no-pub | **PASS** | Sorun bulunmadı; 28,5 saniye. |
| flutter test --no-pub --reporter expanded | **PASS** | 44/44 Flutter testi geçti; ENG-05 ve ENG-06 testleri aynı kaynak ağacında birlikte çalıştı. |
| flutter build apk --debug --no-pub --target lib/main.dart | **PASS** | Normal giriş APK'sı üretildi; Gradle 57,1 saniye. |
| flutter build apk --debug --no-pub --target lib/main_android_gallery_spike.dart | **PASS** | Galeri prototipi APK'sı üretildi; Gradle 17,2 saniye. |
| flutter build apk --debug --no-pub --target lib/main_android_trash_spike.dart | **PASS** | Güvenli trash prototipi APK'sı üretildi; Gradle 14,4 saniye. |
| android/gradlew.bat :app:testDebugUnitTest --console=plain | **PASS** | BUILD SUCCESSFUL; TrashProbePolicyTest XML sonucu 5 test, 0 failure/error/skipped. |
| Kaynak ve bağımlılık bütünlüğü | **PASS** | İki dalın toplam 25 doküman dışı dosya girdisi kaynak dallarla birebir aynı. Tekrarlı ortak manifest girdisi de iki dala karşı doğrulandı; kapsam dışı kod değişikliği yok. |
| Kaynak ve derlenmiş merged manifest kontrolü | **PASS** | READ_EXTERNAL_STORAGE (maxSdk 32), READ_MEDIA_IMAGES ve READ_MEDIA_VISUAL_USER_SELECTED birer kez var. Yeni medya/broad-write/location izni yok. |
| Native callback kod incelemesi | **PASS** | ENG-06 kodları 6061/6062; photo_manager izinleri 3001/3002, ilgili plugin sistem işlem kodları 40069/40070/40071. MainActivity yalnız kendi kodlarını tüketir, diğerlerini super'a iletir. Bu kaynak incelemesi gerçek cihaz testi değildir. |
| git diff --cached --check | **PASS** | Çakışma çözümü ve staged kaynaklarda whitespace sorunu yok. Son doküman kaydı ayrıca kontrol edilir. |
| GitHub CI | **NOT RUN** | Depoda .github/workflows bulunmuyor. PR #36 ucu için combined status listesi ve pull_request workflow run listesi boş. Main'de zorunlu check/branch protection görünmüyor; CI yeşil diye sunulmadı. Workflow listeleme genel fetch isteği desteklenmedi; özel commit-status/workflow-run araçlarıyla kontrol edildi. |
| Birleşik APK ile yeni fiziksel Android testi | **BLOCKED** | ADB bağlantı listesi boş; bu oturumda cihaz kurulumu, izin akışı veya trash işlemi çalıştırılmadı. 4 Aralık tek dal cihaz kanıtları yukarıda korunur; birleşik APK cihaz testi olarak yeniden etiketlenmez. |
| Diğer Android sürümleri/OEM, işlem sırasında process death | **NOT RUN** | Önceki prototip sınırları devam ediyor; üretim kapsam garantisi yok. |
| iOS | **NOT RUN** | Android prototip entegrasyonu. Bu Windows oturumunda iOS derlemesi/cihaz testi yapılmadı. iOS fizibilitesi #8 ve native köprü #21 @ozgurdagli'dadır; iPhone mevcudiyeti test başarısı değildir. |

Gradle/Kotlin ve photo_manager built-in Kotlin uyumu için mevcut deprecation uyarıları devam ediyor; bu koşulda üç APK ve native testler başarılı. Paket/Gradle migrasyonu bu entegrasyonda yapılmadı. Otomatik silme/kalıcı silme fallback'i eklenmedi; fixture dışı medya kullanılmadı. Normal uygulama hâlâ örnek galeri girişini kullanır; prototipler ayrı debug target'lardır, üretim özelliklerinin tamamlandığı iddia edilmez.

## ENG-08 · 7 Aralık 2026

- **Issue:** #9. **Dal:** feature/eng-08. **Taban:** 93af3405f49deb90400ecf248c259236f355f0db. Bu bölüm ENG-08 Android kaynaklarıyla yapılan kontrolleri kaydeder; teslim commit'i Git geçmişi ve ilgili PR üzerinden izlenir.
- **Kapsam:** Android izin portu/adaptörü, Riverpod lifecycle controller, davranış kapısı ve ayrı teknik test girişi. Normal giriş, ENG-05/06, native kod, manifest ve bağımlılıklar değiştirilmedi.
- **Ortam:** Windows; Flutter 3.44.0 / Dart 3.12.0, mevcut photo_manager 3.12.0 ve flutter_riverpod 3.5.0. Java 21 (Android Studio JBR).
- **Ürün sınırı:** #46 tasarım kapısı ve #47/#48 ortak UI tamamlanmadan üretim ekranı/TR-EN metinleri teslim edilmiş sayılmaz. #9 açık kalır. iOS davranışı doğrulanmadı.

| Komut / kontrol | Durum | Sonuç |
|---|---|---|
| dart format --output=none --set-exit-if-changed lib test | **PASS** | 49 Dart dosyası, 0 değişiklik. |
| flutter pub get --offline --enforce-lockfile | **PASS** | Mevcut lockfile ile kuruldu; yeni paket/sürüm yok. |
| flutter analyze --no-pub | **PASS** | Son tam koşuda sorun yok; 11,7 saniye. |
| flutter test --no-pub --reporter expanded | **PASS** | 84/84 test; 44 mevcut + 40 yeni. Yeni testler: controller 18, adapter 11, widget 11. |
| Küçük ekran / büyük yazı / semantics | **PASS** | 320x700, text scale 2; teknik ekranın durum etiketleri ve erişilebilir aksiyonlar widget testinde doğrulandı. Bu onaylı ürün UI kabulü değildir. |
| python tools/create_eng05_fixtures.py build/eng08-fixtures; adb push ve medya tarama | **PASS** | Beş geometrik PNG üretildi; cihazda önceden bulunmayan GalleryCleaner_ENG08_Fixtures albümüne eklendi. Mevcut medya ezilmedi; medya sorgusu yapılmadı. |
| flutter build apk --debug --no-pub --target lib/main_permission_probe.dart | **PASS** | Debug APK: Gradle 35,0 saniye. Mevcut photo_manager/KGP uyum uyarısı devam ediyor. |
| adb install -r; am start -W | **PASS** | SM-A336E, Android 16/API 36. Streamed install Success ve Activity Status ok; veri sıfırlanmadı. Kurulumdan sonra ADB bağlantısı kesildi; kullanıcı ENG-08 ekranının açık olduğunu doğruladı. İzin senaryoları aşağıda ayrı kaydedilir. |
| Gerçek sistem penceresinde reddetme | **PASS — kullanıcı gözlemi** | Kullanıcı Request photo access ile sistem penceresini açtı, İzin verme seçti ve Permission: denied kaldığını bildirdi. ADB bağlantısı yok; bağımsız UI assertion/permission flag kanıtı yok. |
| Tekrarlı ret sonrası yeniden istek | **PASS — kullanıcı + ADB teşhisi** | Kullanıcı sonraki istekte popup açılmadığını bildirdi. İlk ADB sorgusunda USER_FIXED=false idi; sonraki tekrar denemelerinden sonra her iki fotoğraf izninde granted=false ve USER_SET/USER_FIXED doğrulandı. GrantPermissionsActivity çok kısa açılıp uygulamaya denied dönüyordu; bu geçici activity görünümü izin diyaloğu gösterildiğinin kanıtı sayılmadı. Uygulama otomatik retry yapmıyor. |
| adb shell pm clear-permission-flags (yalnız geliştirme paketi, iki fotoğraf izni, user-set/user-fixed) | **PASS** | Gerçek limited testini tekrar açabilmek için yalnız test uygulamasının ret karar bayrakları temizlendi; granted=false ön koşulu kontrol edildi. Fotoğraf izni verilmedi, uygulama verisi silinmedi. Ardından yalnız kendi Request photo access düğmesi tetiklendi; sistem seçimi kullanıcıya bırakıldı. Üretim uygulamasında bu komut yok. |
| Gerçek limited / selected access | **PASS — kullanıcı + ADB** | Temiz sistem isteğinde Sınırlı erişime izin ver seçeneği görsel olarak doğrulandı. Kullanıcı yalnız iki fixture seçti. Uygulama Permission: limited, Foreground: true, Action in flight: false, Synthetic access marker ve Limited access: selected photos only etiketlerini gösterdi; Full photo permission granted yoktu. READ_MEDIA_IMAGES=false / READ_MEDIA_VISUAL_USER_SELECTED=true doğrulandı. Ekran medya sorgulamadığı için seçili dosya sayısı kullanıcı gözlemidir; uygulama sayım kanıtı değildir. |
| Gerçek seçili erişimi genişletme | **PASS — kullanıcı + ADB** | Kullanıcı Manage selected photos yoluyla yalnız bir ek fixture seçip döndü. Uygulama limited, Foreground: true ve Action in flight: false; selected-only açıklaması ve marker korundu, full metni yoktu. READ_MEDIA_IMAGES=false / READ_MEDIA_VISUAL_USER_SELECTED=true doğrulandı. Seçilen adet kullanıcı gözlemidir; medya sorgulanmadı. |
| Ayarlardan iptal ve dönüş | **PASS — gerçek Android ayarı + ADB assertion** | ENG-08 Open app settings düğmesinden uygulama ayarları açıldı. Gallery Cleaner kimliği doğrulanarak İzinler → Fotoğraflar ve videolar → İzin verme seçildi. İki fotoğraf izni false oldu. Uygulama tekrar açıldığında Permission: denied, Foreground: true, Action in flight: false ve kapalı gate görüldü; Synthetic access marker/full metni yoktu. Son doğrulama pm revoke yerine gerçek Android ayar UI'siyle yapıldı. |
| Gerçek sistem izin penceresinde kapı | **PASS** | Yalnız kendi test ekranı üzerindeki GrantPermissionsActivity görüntüsünde permission unknown, Foreground: false, Action in flight: true ve kapalı gate görüldü; aksiyon düğmeleri kapalıydı. Medya/picker görüntüsü alınmadı. |
| Home / aynı süreçte resume | **PASS — denied senaryosu** | İlk limited denemesi ön plan koşulu sağlanmadığı için komut göndermeden durdu; limited Home testi NOT RUN kalır. Son denied koşusunda KEYCODE_HOME ile arka plana alınıp am start -W ile dönüldü; süreç kimliğinin değişmediği doğrulandı. Tekrar denied/kapalı gate, marker yokluğu ve iki false izin bayrağı assertion ile PASS; otomatik izin penceresi açılmadı. |
| Refresh permission sonrası güvenli durum | **PASS — ADB assertion** | Kendi test ekranındaki Refresh permission düğmesine basıldı. Denied, foreground=true, actionInFlight=false, kapalı gate ve iki izin false korundu; marker/full metni ve otomatik izin penceresi yok. |
| Geçici cihaz güç ayarını geri yükleme | **PASS** | Kilit engelinde eski stay_on_while_plugged_in değeri kaydedilip USB test süresince 2 yapıldı. Kullanıcı güvenli kilidi açtı; kimlik doğrulama aşılmadı. Son komutun finally bloğunda önceki değer geri yazılıp eşitliği doğrulandı. |
| Diff ve kapsam kontrolü | **PASS** | git diff --check temiz; 12 yeni dosyada trailing whitespace yok. pubspec/lockfile, android ve normal lib/main.dart değişmedi. Geçici build test yardımcıları/görüntüler Git dışında. |
| Gerçek full erişim | **PASS — kullanıcı + izin bayrakları** | Kullanıcı ayarlardan tam erişim verip döndü; Permission: authorized, Full photo permission granted ve Synthetic access marker etiketlerini doğruladı. Bağlantı geri gelince dar ADB sorgusu READ_MEDIA_IMAGES=true ve READ_MEDIA_VISUAL_USER_SELECTED=true, USER_FIXED=false gösterdi. Ekran etiketleri kullanıcı gözlemidir; ön planda sistem izin activity'si görüldüğü için UI dump yapılmadı. |
| Diğer Android API/OEM matrisi | **NOT RUN** | Bu oturumdaki tek telefon kontrolü diğer sürümlerin yerine geçmez. |
| iOS build/device | **BLOCKED / ERTELENDİ — PM kararı** | 7 Aralık 2026: iOS izin geliştirmesi ve gerçek cihaz doğrulaması @cerentolunay sorumluluğunda. PM, Mac erişimi olmadığını doğruladı; Mac/Xcode ortamı sağlanana kadar ertelendi. Mevcut iOS izin adaptörü unsupported; yalnız test eksik değil, iOS implementasyonu da bekliyor. Ortam/fizibilite #8, izin entegrasyonu #9 altında takip edilir. |
| Üretim UI / gerçek galeri entegrasyonu | **NOT RUN** | Ürün UI #46/#47/#48 bekler; gerçek galeri cache ve permission revision entegrasyonu ENG-09 teslimidir. |

### İlk başarısız koşular ve düzeltmeler

1. İlk controller/adapter koşusu 28 PASS / 1 FAIL: pinli plugin presentLimited içinde dart:io Platform kontrolü Windows'ta native picker çağrısını atladı. Üretim default'u aynı bırakılarak dar picker callback'i enjekte edilebilir yapıldı; test image-only argüman ve limited ön koşulunu doğrular. Gerçek Android picker testi ayrı tutuldu.
2. İlk widget dahil koşu 39 PASS / 1 FAIL: büyük yazıda lazy ListView içindeki izin kapısı mount edilmiyor, ilk check başlamıyordu. Kapı her zaman mount edilen dış katmana alındı; erişilebilir etiketler scroll ile kontrol edildi.
3. Sonraki odak koşusu 39 PASS / 1 FAIL: testin SemanticsHandle temizliği framework kontrolünden sonra kalıyordu. try/finally ile açık dispose düzeltildi. Önce odak test, ardından analiz ve tam 84 test geçti.


### Manuel denemelerdeki uyuşmazlıklar ve tekrar doğrulama

İlk ret sonrasında sistem penceresinin açılmaması ve ayarlarda seçili fotoğraf seçeneğinin bulunamaması limited başarısı sayılmadı. Bazı kontrol anlarında izin activity'si ön planda değildi; sistem/picker içeriği okunmadı. USER_FIXED nedeniyle çok kısa görünen GrantPermissionsActivity ardından ekran denied'a dönüyordu. Teste özel ret bayrağı temizliği yapıldı.

Bir ilk limited bildirimi ADB'de authorized, READ_MEDIA_IMAGES=true ve full metni ile uyuşmadı; limited kabul edilmedi. Yalnız geliştirme uygulamasının READ_MEDIA_IMAGES ve READ_MEDIA_VISUAL_USER_SELECTED izinleri pm revoke ile kaldırılıp user-set/user-fixed temizlendi. Yeni sistem isteği, fotoğraf seçicisi olmadığı doğrulanmış GrantPermissionsActivity üzerinde görüntülendi: cihazın etiketi Sınırlı erişime izin ver idi. Kullanıcı bu yoldan iki fixture seçtikten sonra limited + false/true bayrakları doğrulandı. Uygulama verisi veya medya silinmedi; sistemde izin seçimini kullanıcı yaptı. Üretim kodu ret bayraklarını temizlemez.

Yalnız izin diyaloğu ve kendi teknik ekranının geçici görüntüleri build dizininde kaldı, Git'e dahil edilmez. Sistem seçicisinin galeri içeriği/medya etiketleri toplanmadı.


Son iptal denemesinde kullanıcı auth bildirdiğinde ADB de authorized ve iki grant=true gösterdi; bu durum izin kaybına rağmen stale grant hatası sayılmadı, sistemde izin hâlâ açıktı. Ekran kilidi yüzünden bazı güvenli ön koşul kontrolleri giriş göndermeden durdu; kullanıcı kilidi açınca devam edildi. İlk settings açılış kontrolü geçiş tamamlanmadan, ilk deny kontrolü ise Samsung'un uzun sayfa başlığı nedeniyle durdu. Bunlar yerel test yardımcısında bekleme/başlık eşleşmesiyle giderildi; uygulama kaynak kodu değiştirilmedi. Son tekrar, gerçek Android ayar UI'sindeki İzin verme seçimi + false/false izin bayrağı + denied ekranı + Refresh + aynı süreçte Home/dönüş assertion'larıyla geçti.

### Güvenlik ve entegrasyon sınırı

Test ekranı medya/albüm sorgulamaz, thumbnail okumaz ve silme API'si içermez. Synthetic access marker yalnız sentetik metindir; kaybolması gerçek galeri cache temizliği kanıtı değildir. ENG-09 galeri okuyucuları permission grant + revision değişimini izleyip kendi eski async sonuç/cache'ini atmalıdır. İzin hatalarında native mesaj/medya kimliği/path loglanmaz; sistem picker içeriği dump edilmez. Geçmiş native testler bu değişiklik için yeniden çalıştırılmış sayılmadı.

Ayrıntılı sözleşme, resmi kaynaklar ve manuel senaryolar: [permission-lifecycle.md](spikes/permission-lifecycle.md).

### iOS erteleme kararı · 7 Aralık 2026

PM, iOS izin geliştirmesi ve cihaz doğrulamasını kendisinin (@cerentolunay) yapacağını, Mac erişimi olmadığını ve bu işi sonraya bırakmak istediğini belirtti. Güncel sorumluluk ve blocker yukarıdaki iOS satırına işlendi; önceki tarihlerde @ozgurdagli'ya ait kayıtlar geçmiş planı gösterir. Mac/Xcode ve gerçek iPhone erişimi sağlanınca #8 ortam/fizibilite ve #9 iOS izin adaptörü/testleri devam eder. Üretim UI tasarım kapısı ayrıca açıktır; Android sonuçları iOS kanıtı değildir.

Bu planlama düzenlemesinde uygulama/test kaynakları değişmedi. Yeni analyze, test, APK veya cihaz koşusu **NOT RUN**; önceki 84/84 test ve Android cihaz kanıtları geçerlidir. Doküman farkları ve whitespace ayrıca kontrol edildi. Ayrıntılı devam adımları [izin belgesinde](spikes/permission-lifecycle.md#ios-devam-işi--7-aralık-2026).

### ENG-08 Android teslim kontrolü · 7 Aralık 2026

Kullanıcı ENG-08 Android çalışmasının commit/push ile ortak repoya teslimini onayladı. ENG-09 #10, @ozgurdagli sorumluluğunda kalır; bu teslimde o göreve geçilmedi.

Yalnız ilgili 14 dosya stage edildi. git checkout-index --all --prefix=TEMP_SNAPSHOT/ ile stage edilmiş tüm kaynaklardan boş bir geçici dizine temiz kopya çıkarıldı; önceki build çıktıları, yerel kontrol yardımcıları ve cihaz görüntüleri kopyaya dahil edilmedi. CONTRIBUTING.md doğrulama adımları bu kopyada uygulandı.

| Komut / kontrol | Durum | Gerçek sonuç |
|---|---|---|
| flutter pub get --offline --enforce-lockfile | **PASS** | Mevcut önbellek ve lockfile ile kuruldu; bağımlılık yükseltmesi yok. |
| dart format --output=none --set-exit-if-changed lib test | **PASS** | 49 dosya; 0 değişiklik. |
| flutter analyze --no-pub | **PASS** | Sorun bulunmadı; 31,8 saniye. |
| flutter test --no-pub --reporter expanded | **PASS** | Temiz kopyada 84/84 test; exit 0, All tests passed. |
| Kaynak / bağımlılık bütünlüğü | **PASS** | 49 Dart kaynağı/testi + pubspec.yaml/lock olmak üzere 51 dosyanın satır sonları normalize edilmiş SHA-256 özeti çalışma ağacı ve temiz kopyada aynı: c5bf190e0a3493a4305bb43ab4ccde3dcdf2bf1c7b597d463e6ef0f8619723cc. |
| git diff --cached --check ve kapsam incelemesi | **PASS** | 14 ilgili dosya; yeni native kod, paket, normal uygulama girişi veya ENG-09 değişikliği yok. Geçici araç/görüntüler dışarıda. |
| Bu teslimde yeni APK/native veya cihaz koşusu | **NOT RUN** | Uygulama/test kaynakları önceki başarılı APK ve fixture cihaz testinden sonra değişmedi; yukarıdaki gerçek cihaz kanıtı korundu. |

Bu Android altyapısı teslimidir. Ürün UI #46/#47/#48 bekler; iOS izin geliştirmesi ve native doğrulaması Mac/Xcode erişimi olmadığı için PM sorumluluğunda ertelenmiştir. #9 tamamen bitti diye kapatılmaz. Son kaynak commit'i ve inceleme bağlantısı Git geçmişi/PR ve issue #9 üzerinden takip edilir.

## UX-01–03 · 7 Aralık 2026

- **Taban commit** `93af340`. Flutter kodu ve bağımlılıklar tasarım çalışmasında değişmedi.
- **Artefaktlar** [UI/UX spesifikasyonu](design/UI_UX_DESIGN_SPEC.md), [referanslar](design/references.md), [akış envanteri](design/flows.md), [wireframe export](design/wireframes/index.html).
- **Tasarım sahibi** Özgür (@ozgurdagli). Teknik reviewer ve A yönü onayı bekliyor.

| Kontrol | Yöntem ve sonuç |
|---|---|
| UX-01 kaynak incelemesi | **PASS.** Dört resmi ürün/platform kaynağı açıldı. Gözlem, çıkarım ve kullanıcı hipotezleri ayrı kaydedildi. Unslop, yerleşim ve metin inceleme referansı olarak işlendi. |
| UX-02 izlenebilirlik | **PASS.** FR-01–FR-10 ve NFR-01–NFR-03 toplam 13 satır. İzin kaybı, çift onay, sistem iptali ve UNKNOWN yolu akış metni üzerinden gözden geçirildi. |
| Belge bütünlüğü | **PASS.** 14 bölüm, 50 yerel Markdown bağlantısı ve parçalı hedefler, strict UTF-8 ve satır sonu boşluğu denetlendi. |
| UX-03 tarayıcı yerleşimi | **PASS.** 9 ana ekran, 23 kritik durum, 3 alternatif. Edge ile 320 ve 768 CSS px iframe’lerde %100 ve %200 kök yazı boyutu denendi. TR/EN frame’ler açıldı. Yinelenen ID, kırık HTML bağlantısı, yatay taşma ve 48 CSS px altı çizilmiş eylem yüksekliği bulunmadı. |
| Cihaz ve kullanıcı doğrulaması | **NOT RUN.** TalkBack/VoiceOver, gerçek güvenli alan, dokunma davranışı, kullanıcı oturumları ve Flutter testleri çalıştırılmadı. |

## UX-04 · 7 Aralık 2026

- **Taban** `93af340`. UX-01–03 taslaklarının çalışma kopyası üzerinden UX-04 belgeleri hazırlandı.
- **Artefaktlar** [Spesifikasyon](design/UI_UX_DESIGN_SPEC.md), [temalar](design/tokens/theme.json), [kontrast](design/tokens/contrast.md), [bileşenler](design/components/index.html).

| Kontrol | Yöntem ve sonuç |
|---|---|
| Token kontrastı | **PASS.** WCAG 2.2 sRGB formülüyle iki temada 24 metin karşılaştırması, en düşük 5.96:1. Sekiz kontrol/odak karşılaştırması, en düşük 5.07:1. |
| Bileşen yerleşimi | **PASS.** Edge’de iki tema ve yedi bileşen ailesi. 320/768 CSS px ve %100/%200 kök yazı boyutunda 14 bileşen frame’i kontrol edildi. Dar ekranda uzun filtre metni satıra alındı. Son kontrolde yatay taşma, kırık bağlantı veya 48 CSS px altı çizilmiş kontrol alanı bulunmadı. |
| Belge bütünlüğü | **PASS.** UTF-8, yerel dosya ve anchor bağlantıları, JSON ve açık/koyu renklerin tarayıcı önizlemesiyle eşleşmesi kontrol edildi. |
| Native ve kullanıcı doğrulaması | **NOT RUN.** Flutter testleri, gerçek cihaz dokunma alanı, TalkBack/VoiceOver, haptics, swipe eşikleri, reduced motion ve kullanıcı testi bu taslakta ölçülmedi. |

## UX-05 · 7 Aralık 2026

- **Taban** `93af340`. UX-01–04 taslaklarının çalışma kopyası temel alındı.
- **Artefaktlar** [Yüksek doğruluklu önizleme](design/high-fidelity/index.html#swp), [ekran spesifikasyonları](design/screens.md) ve [TR/EN metinleri](design/copy.md).
- **Fotoğraf** Yerleşik imagegen ile üretilen sentetik kıyı görseli. Kişisel medya kullanılmadı.

| Kontrol | Yöntem ve sonuç |
|---|---|
| Ekran kapsamı | **PASS.** Dokuz ana ekran ve 30 durum. Screen ID, başlık, bağlantı hedefi, sistem sınır frame’i ve karar kilidi kontrol edildi. 101 yerel belge bağlantısı doğrulandı. |
| Tarayıcı | **PASS.** Edge’de 320 ve 768 CSS px, %100 ve %200 yazı, iki dil ve iki tema. 624 render kontrol edildi. %200 dar görünümde aday satırı taşması giderildi, yeniden kontrolde yatay taşma görülmedi. |
| Fiziksel Android tarayıcısı | **PASS.** Galaxy Tab S9 FE+ (SM-X610), Android 16. HTML ve sentetik görsel tablet Chrome’a USB üzerinden sunuldu. Hedef sekme ve ekran bağlantısı doğrulandı. |
| Native ve kullanıcı doğrulaması | **NOT RUN.** Flutter derleme/test, TalkBack/VoiceOver, iOS cihaz ve kullanıcı testi bu tasarım koşusuna dahil değildi. |

## UX-06 · 7 Aralık 2026

- **Taban** `93af340`. UX-01–05 taslakları çalışma kopyasında korundu.
- **Teslim** [Tıklanabilir export](design/prototype/index.html), [akış haritası](design/prototype/README.md) ve [statik alternatif](design/high-fidelity/index.html#swp).
- **Veri** Önceki tasarım için üretilen görsel ve altı sentetik medya kaydı. Gerçek galeri veya native işlem çağrısı yok.

| Kontrol | Yöntem ve sonuç |
|---|---|
| Durum ve güvenlik | **PASS.** Tam/seçili/reddedilmiş izin, boş filtre, sağ/sol ve eşik altı kaydırma, Undo, favori koruması, duraklat/devam, çıkarma, toplu iptal, açık onay sınırı, kısmi ve belirsiz sonuç ve salt okunur recovery modelde kontrol edildi. Busy sırasında ikinci karar veya sistem isteği kabul edilmedi. İki recovery sorgusu yeni istek oluşturmadı. |
| Tıklanabilir akış | **PASS.** Edge’de 320/768 CSS px, %100/%200 yazı boyutu, TR/EN ve açık/koyu temayla dört tarayıcı senaryosu geçti. Sentetik pointer hareketi, Undo, duraklat/devam, öğe çıkarma, ayrı uygulama ve sistem iptali ve kesintiden recovery denendi. Dar ekrandaki filtre seçicisi taşması giderildi. |
| Export ve tablet | **PASS.** Yerel dosya adresinden başlangıç ekranı ve Başla eylemi yüklendi. Galaxy Tab S9 FE+ Chrome’da prototip USB üzerinden açıldı ve hedef sekme doğrulandı. |
| Bekleyen doğrulamalar | **NOT RUN.** Ekip için kalıcı yayın URL’si, baştan sona fiziksel tablet etkileşimi, iOS, ekran okuyucu ve katılımcılı kullanılabilirlik testi. |

## UX-07 · 7 Aralık 2026

- **Taban** `93af340` ve UX-06 prototip kopyası.
- **Kapsam** [Doğrulama raporu](design/validation.md), [prototip](design/prototype/index.html), [metin envanteri](design/copy.md).
- **PASS** Edge’de sekiz senaryo, 456 dokunma hedefi ölçümü, en düşük 8,02:1 metin kontrastı, odağa dönüş, kalıcı durum bölgesi, safe area ve reduced motion. UX-06 odak ve durum sorunları önce/sonra gözlendi.
- **PASS** Fiziksel Galaxy Tab S9 FE+ üzerinde Chrome ve USB ile Türkçe prototip doğrulandı. 753 × 1063 CSS px görünümde kaydırma, Enter, Undo, filtre odağı, aday çıkarma, onay iptali ve Chrome status rolü geçti.
- **NOT RUN** TalkBack kullanıcı tercihiyle kapalı kaldı. Native güvenli alan ve sistem yazı ölçeği ölçülmedi.
- **NOT RUN** Katılımcı sayısı 0. VoiceOver, iOS cihaz ve Flutter üretim arayüzü doğrulaması çalıştırılmadı.

### UX-07 · Ardışık üç aday regresyonu

**PASS**. Galaxy Tab S9 FE+ ve Chrome üzerinde gerçek tablet dokunma girişleri USB ile gönderildi. Önce üçüncü örneğin favori koruması yeniden üretildi. Ardından tam ve kısıtlı erişimde üç ardışık sola kaydırma üç ayrı sentetik kaydı aday listesine ekledi. Favori ve bilinmeyen favori koruması korundu. İnceleme listesi doğrulandı. Sistem isteği gönderilmedi.

## UX-07–09 · 8 Aralık 2026

- **PASS** Masaüstü Edge kontrolünde yedi farklı sentetik görsel yüklendi. Üç ardışık uygun öğe aday oldu, favori koruması ve İngilizce açılış metni doğrulandı.
- **PASS** UX-08 ve UX-09 paketlerinde 14 spec bölümü ve 142 yerel belge bağlantısı kontrol edildi.
- **NOT RUN** Yeni görseller ve favori açıklaması için tablet testi; tablet şu an kullanıcı yanında değil. Önceki fiziksel cihaz testleri kendi tarihlerinde kayıtlıdır.
- **Review pending** UX-09 için tasarım sahibi yön onayı, Tech Lead ataması ve incelemesi, PR ve main birleşmesi bekliyor. Spec 0.6 Draft tutuldu.

## Güncel kod ve UX entegrasyonu · 8 Aralık 2026

- main 93af340 ile ENG-08 e237801 ve UX-01–09 taslakları çakışmasız birleştirildi.
- PASS: kilitli paket kurulumu, Dart format ve statik analiz. İlk offline paket çözümlemesi cache eksikliği nedeniyle başarısızdı; normal pub get ile kuruldu.
- PASS: prototip modelinde üç ardışık uygun aday, favori engeli, boş review engeli, tek sistem isteği, başarı/iptal/kısmi/UNKNOWN ve read-only recovery.
- PASS: yedi yerel fotoğraf yüklemesi ve iki dil, iki tema, iki metin ölçeğinde 72 ekran render kontrolü. Koşucu docs/design/checks.html içindedir.
- Android tablette yeni fotoğraf ve favori açıklaması test edilecek. TalkBack/VoiceOver ve katılımcılı test NOT RUN.
- UX-09 teknik reviewer ve gerçek onay alanı bekliyor. Kullanıcı şimdilik test notuyla kaydetmeyi istedi.

- PASS: Flutter testleri ve Android debug APK derlemesi tamamlandı. Derleme 326 saniye sürdü. photo_manager KGP ve SDK XML sürüm uyarıları verdi. Android tablette test edilecek.

## ENG-09 — Galeri repository ve metadata · 8 Aralık 2026

- Taban: main `0b8f6de614b2204b4d8d0f8f2734016a2e6afd2a`; dal `feature/eng-09`; uygulama bu kayıtta henüz commit edilmedi. Yalnız sentetik otomatik test verisi kullanıldı; gerçek kişisel medya okunmadı.
- PASS: `flutter pub get --enforce-lockfile`. Mevcut lockfile korundu; yeni bağımlılık eklenmedi.
- PASS: `flutter test --no-pub --reporter expanded`: **124/124 test**, 40 yeni ENG-09 testi. Beş fotoğraf mapping'i, boş galeri, eksik metadata, desteklenmeyen favori, fotoğraf olmayan/trash kaydı, tarih aralığı, cursor, kısa native sayfa, izin ret/revocation, eski yanıt, background/foreground, limited aynı enum/yeni revision, thumbnail iptali, abonelik kapanışı ve ekran durumları kapsandı.
- İlk koşular: derlemede eksik `supportsFavorites` argümanı ve constructor/callback düzenlemeleri düzeltildi. Sonraki testte API 28 favori bilgisi yanlışlıkla false dönüyordu; null eşleştirmesi düzeltildi. Flutter test platformunun Android varsayılanına ilişkin hatalı test varsayımı kaldırıldı; Windows guard için açık platform override testi eklendi. Widget testinin seçtiği fake kayıtlarda eksik byte verisi yoktu; null metadata fixture'ı açıkça oluşturuldu. Önceki FAIL sonuçları son 124/124 PASS koşusundan ayrıdır.
- NOT RUN: fiziksel Android tablette beş üretilmiş fotoğrafın gerçek plugin üzerinden gösterilmesi; native SQL sıralaması, favori güncellemesi, limited seçim değişimi, thumbnail decode ve cihazda izin iptali. Kullanıcının son cihaz bilgisi: tablet yanında değil. Cihaz bağlıymış gibi veya otomatik testler cihaz testiymiş gibi raporlanmadı.
- BLOCKED: iOS adaptörü/build/cihaz; bu Windows ortamında Mac/Xcode ve bağlı iOS test ortamına erişim yok, ENG-07/08 PM ertelemesi sürüyor. #46 kaydındaki iPhone mevcudiyeti tek başına build/test erişimi sayılmaz.
- Üretim UI ve UX-09 teknik onayı ayrı kapılardır. ENG-09 issue kapatılmadı; PR taslağı ve manuel kabul adımları `docs/spikes/gallery-repository.md` içinde. İlk yerel teslimde GitHub'a commit/push/PR/merge yapılmadı; kullanıcı sonraki mesajında commit/push için açık yetki verdi.

- PASS: `dart format --output=none --set-exit-if-changed lib test`: 58 dosya, 0 değişiklik. `flutter analyze --no-pub`: No issues found. Son test koşusu 124/124 PASS; SDK ve albüm sorgusu sırasında grant kaybında sonraki native okumanın başlamaması için iki ek regresyon testi eklendi. İlk SDK regresyon koşusu FAIL idi; ara erişim kontrolü tamamlanıp son koşuda PASS oldu.
- PASS: `flutter build apk --debug --no-pub --target lib/main_gallery_repository_probe.dart`: ilk derleme 67,3 saniye, son kaynaklarla tekrar derleme 19,9 saniye. APK: `build/app/outputs/flutter-apk/app-debug.apk`. Java native-access ve photo_manager KGP gelecek uyumluluk uyarıları var; derleme exit 0. Bu APK fiziksel cihaza kurulmadı.
- PASS: tracked ve yeni dosyalarda `git diff --check` / `git diff --no-index --check`; whitespace hatası yok. Dosya sonu LF/CRLF uyarıları Git'in Windows dönüşüm ayarıdır. İncelemede DB/schema/native silme/lockfile ve normal uygulama girişinde değişiklik olmadığı doğrulandı.

## UX-09 ürün kararı ve gerçek onay · 8 Aralık 2026

- Kullanıcı sade/kolay arayüzü, izin sonrası cihaz galerisinden fotoğraf okumayı ve UX-09 → UI-01 → UI-02 → UI-03 → ilgili ENG → UI-04 sırasını onayladı.
- Reviewer sorusuna kullanıcı kendisini atayıp açık onay verdi; tasarım sahibi ve teknik reviewer @ozgurdagli olarak kaydedildi. Aynı kişi olması açık kullanıcı kararıdır; ikinci insan veya GitHub review yapılmış gibi sunulmadı.
- Spec 0.7 onay kaydı review.md içinde; önceki PR #52/main paket bilgileri düzeltildi, ENG-09 PR #53 bağlantısı eklendi. Cihaz ve katılımcılı testler açık kaldı; UI-01/UI-02/UI-04/ENG görevlerine teslim edildi.
- PASS: değişen üç tasarım belgesinde 76 yerel dosya bağlantısı çözüldü, eksik yok. Token JSON parse edildi (0.2; değerler korunarak approved durumu atandı, tasarım paketi 0.7). Üretim Flutter kodu değişmediği için Flutter testleri bu doküman değişikliği için yeniden çalıştırılmadı. Yeni cihaz testi NOT RUN.

## UI-01 — Flutter tasarım sistemi ve l10n · 8 Aralık 2026

- Taban: onaylı UX-09 PR #54 / main `e3a17d53626994cb91b860695bcb27a1fe79a2f4`; dal `feature/ui-01`; spec 0.7 ve token 0.2. Kullanıcının sade/fotoğraf odaklı arayüz ve izin sonrası gerçek galeri gereksinimi korundu. Ürün ekranları UI-02/UI-03/ENG bağlantılarıyla tamamlanacak; bu kayıt tüm uygulama veya galeri entegrasyonu tamamlandı demek değildir.
- PASS: SDK 3.44 l10n seçenekleri ve dialog animationStyle API yerel kaynaklardan, l10n ve ThemeExtension resmi belgelerden doğrulandı. Canlı dokümandaki daha yeni SDK göçü bu projeye uygulanmadı. `flutter pub get` ile flutter_localizations ve kilitli intl 0.20.2 yalnız transitive yerine direct main oldu; paket sürümleri yükselmedi.
- PASS: `flutter gen-l10n`; `dart run tools/generate_design_tokens.dart --check`; `flutter analyze --no-pub` — No issues found.
- PASS: `flutter test --no-pub --reporter expanded` — **108/108**, 24 yeni UI-01 testi. Bu dalda 84 mevcut test +24 yeni test vardır; ENG-09 PR #53 ayrı dalda olduğundan onun 40 yeni testi bu sayıya dahil değildir.
- Kapsam: token kaynak tutarlılığı, light/dark metin rol kontrastları (test edilen çiftler >=4.5), palette interpolation, TR/EN plural/tarih/typed placeholder, en az 48 logical px eylem, busy tekrar engeli, devre dışı neden ve semantik, keyboard focus dış halka, pressed feedback, 320 logical px/%100–%200 yazı/iki tema/iki dilde sekiz dar ekran kombinasyonu, bozuk/yenilenen görsel, boş toplam, onay/iptal callback ve reduced motion.
- PASS: 40 ARB mesajı manifest ile birebir eşleşti; copy.md kaynak anahtarları bulundu. Favori metninde kalp/yıldız açıklaması korundu. Geliştirme örnek metinleri UI-01 kökeniyle ayrı işaretlendi.
- İlk koşular: eksik ARB klasörü nedeniyle ilk pub get/codegen FAIL; klasör ve kaynaklar oluşturuldu. Lint uyarıları giderildi. İlk bileşen testinde focus ring helper bağlanmadığı için odak kontrolü FAIL; helper bağlandı. SemanticsHandle test sonunda geç kapandığı için FAIL; try/finally ile aynı widget testi içinde kapatıldı. Son tam koşu 108/108 PASS. Bu düzeltmeler gizlenmedi.
- NOT RUN: fiziksel Android tablet, TalkBack, VoiceOver, sistem safe area ve katılımcılı test; sentetik widget kontrolleri cihaz kabulü sayılmaz. iOS build/native bu Windows ortamında BLOCKED. Tema/dil tercihi kalıcı kaydı ENG-25/#26 kapsamıdır.
- Tasarım/Screen ID/component ve ARB eşlemesi `docs/design/ui-01.md` ve `l10n-key-map.json` içinde. UI-01 kod PR incelemesi, UX-09 tasarım onayından ayrıdır.
- PASS: `flutter pub get --enforce-lockfile`, token üretici --check ve `dart format --output=none --set-exit-if-changed lib test tools/generate_design_tokens.dart`: 60 Dart dosyası, 0 değişiklik. Diff incelemesinde yeni native/DB/galeri erişimi veya silme çağrısı bulunmadı; locale/theme kalıcılığı eklenmedi.
- PASS: `flutter build apk --debug --no-pub --target lib/main_design_system.dart` — 9,1 saniye; önizleme APK `build/artifacts/ui01-design-system-debug.apk`. Normal `--target lib/main.dart` APK — 27,1 saniye, `build/app/outputs/flutter-apk/app-debug.apk`. APK'lar cihaza kurulmadı. Java native-access ve photo_manager KGP uyarıları sürüyor. İlk build komutu PowerShell ErrorActionPreference=Stop ayarının Java stderr uyarısını durdurması nedeniyle exit 1 oldu; build komutunda Continue kullanılarak iki gerçek derleme exit 0 tamamlandı.

## UI-02 — GoRouter, açılış ve geri davranışları · 8 Aralık 2026

- Taban: UI-01 `7787ba792a0a5b4505f04a3b94e7739f2c82613a` / PR #55; dal `feature/ui-02`. Onaylı tasarım spec 0.7 / main UX-09 PR #54. UI-01 henüz merge edilmediği için UI-02 PR tabanı feature/ui-01; kullanıcı değişiklikleri ezilmedi, main veya UI-01 koduna doğrudan push yapılmadı.
- PASS: resmi pub API metadata ve kurulu kaynak üzerinden GoRouter 18.2.0 Flutter >=3.44/Dart ^3.12 uyumu doğrulandı, sürüm sabitlendi. Yeni transitive logging 1.3.0 ve SDK flutter_web_plugins dışında mevcut paket sürümü değişmedi.
- PASS: `flutter gen-l10n`; `flutter analyze --no-pub`: No issues found. `flutter test --no-pub --reporter expanded`: **152/152**, UI-01 tabanındaki 108 teste 44 UI-02 testi eklendi. Üç eski sample-count uygulama smoke testi yeni startup/permission davranışını doğrulayacak şekilde güncellendi. ENG-09 PR #53'ün ayrı dal testleri bu sayıya dahil değil.
- Kapsam: ilk/normal açılış ve hata/retry, full/limited/denied/restricted izin, kullanıcı aksiyonu olmadan request sıfır, settings yönetimi, route/deep-link ve eksik/yanlış session ID, read-only result, pause başarısı/hatası ve sistem geri, review geri, session-to-session pause, pending/UNKNOWN yeni edit engeli, stale load/resume/pause, aynı grant/yeni revision, confirmation önizlemesinde devre dışı onay ve izin iptalinde modal kapanışı, 320 logical px büyük TR yazı, reduced motion route sayfaları.
- Son incelemede hızlı A→B→C session hedefleri sırasında halen gösterilen session exit guard'ının küçük metadata cache'inden çıkarılmaması ve completed işlem snapshot'ının resume'u yanlışlıkla engellememesi eklendi; iki regresyon son 152/152 koşusuna dahil.
- Önceki FAIL/düzeltmeler: analizde yeni kod süslü parantez/import uyarıları giderildi. İlk route testlerinde açılış kontrolü deep link'i kaybediyordu; senkron global redirect ve async route-level admission ayrıldı. Imperative push için görünür hedef GoRouter.state ile kontrol edildi. Aynı URL'yi erken kabul eden başlangıç dönüşü kaldırıldı. Pause whenComplete callback'inin kendi Future'ını döndürerek oluşturduğu döngü void temizliğe çevrildi. Ara tanılama satırında sözdizimi hatası ve ortak helper import konumu düzeltildi; tüm geçici tanılama logları kaldırıldı. Son tam koşu PASS; önceki başarısız koşular sonucun yerine sunulmadı.
- PASS: Android `flutter build apk --debug --no-pub --target lib/main.dart`: ilk 45,1 saniye, son kaynaklarla 13,1 saniye. APK build/app/outputs/flutter-apk/app-debug.apk. Java native-access ve photo_manager KGP gelecek uyumluluk uyarıları var, exit 0. Cihaza kurulmadı.
- NOT RUN: fiziksel Android tablet/USB izin ve geri davranışı, TalkBack, VoiceOver ve native iOS kenar gesture. iOS build/native bu Windows ortamında BLOCKED. PopScope async pause için iOS swipe-back'i engelleyebilir; görünür geri alternatifi var, widget testi native iOS PASS demek değildir.
- Açık entegrasyon: MemoryLaunchStateSource yalnız süreç içinde çalışır; kalıcı welcome ENG-25/#26, session discovery/resume ENG-23/#24, CleaningRepository ENG-14/#15, pending işlem ENG-21/#22 ve recovery ENG-22/#23 ile bağlanır. Üretim session repository varsayılan null; sahte fotoğraf/sayaç/session yok. Home/özellik ekranları açık yer tutucu, confirmation onayı devre dışı, navigation hiçbir native silme isteği başlatmıyor.
- Route/Screen ID, durumlar, portlar, resmi kaynaklar ve cihaz adımları docs/design/ui-02.md içinde. UI-02 otomatik merge/issue kapanışı yapılmadı; somut PR incelemesine teslim edilir.

## UI-02 son doğrulama ve yalnız çöp kutusu kararı · 9 Aralık 2026

- Kullanıcı açıkça kalıcı silme yerine sistem çöp kutusuna taşıma istedi. FR-06, teknik tasarım, TrashGateway yorum sözleşmesi ve spec 0.8/trash-policy.md güncellendi; 0.7 görsel token/yerleşim tabanı korundu. Android fixture prototipindeki createTrashRequest(..., true) ve IS_TRASHED doğrulaması kaynak/resmi API ile karşılaştırıldı; yeni native işlev eklenmedi veya kalıcı silme fallback'i açılmadı.
- TR/EN aday eylemi çöp kutusuna aday yap olarak netleştirildi. Açılış ve onay önizlemesi kalıcı silme yapılmadığını açıklar; saklama/geri yükleme kuralları cihaz galerisine bırakılır, koşulsuz geri yükleme veya anlık alan kazanımı vaat edilmez. Gerçek review işlem onayı UI-02'de hâlâ devre dışıdır.
- PASS: `flutter analyze --no-pub` — No issues found. `flutter test --no-pub --reporter expanded` — **154/154**. UI-01 tabanına göre 46 yeni test; 9 Aralıkta iki dilde çöp kutusu ve saklama açıklaması testi eklendi, mevcut confirmation testi politika metnini de doğruluyor. Önceki 152/152 kaydı önceki kaynak sürümüne aittir.
- PASS: `flutter build apk --debug --no-pub --target lib/main.dart` — 39,4 saniye, exit 0. APK build/app/outputs/flutter-apk/app-debug.apk. Java native-access/photo_manager KGP ve SDK XML 3/4 uyumluluk uyarıları var; yeni cihaz kurulumu/testi yapılmadı.
- PASS: kilitli pub get, format 69 Dart dosyası/0 değişiklik, 77 ARB anahtarının manifest eşleşmesi ve copy.md kaynak referansları. Generator --check temiz Windows checkout'undaki LF/CRLF karşılaştırmasını normalize eden düzeltmeyle PASS; tasarım token değerleri değişmedi. Önceki yanlış stale sonucu satır sonu farkıydı. Son belge kontrolünde README için boş parent path sorunu kontrol komutunda düzeltildi; uygulama kodu etkilenmedi.
- Fiziksel Android tablet ve iOS testleri yapılmadı. Çöp kutusunu boşaltma/kalıcı silme uygulama kapsamı dışındadır; doğrulanmamış platformda taşıma kapalı kalır. UI-02 PR'ı UI-01 PR #55 üzerinde incelenecek; bu kayıt otomatik merge veya issue kapanışı değildir.

## Android birleşik cihaz regresyonu · 9 Aralık 2026

- Kapsam: main e3a17d5, ENG-09 c00da7d, UI-01 7787ba7, UI-02 cd95e09; integration/android-regression. README çakışması her iki açıklama korunarak çözüldü; diğer worktree değişiklikleri korunur.
- PASS: 195/195 birim/widget; 5/5 Kotlin politika testi; statik analiz, gen-l10n ve token --check.
- PASS: Samsung Galaxy Tab S9 FE+ SM-X610, Android 16/API 36 üzerinde 4/4 gerçek galeri testi. Beş farklı sentetik PNG'nin metadata, resolve, thumbnail decode, 2/2/1 cursor, boş tarih filtresi, eski izin revision'ının reddedilmesi ve gerçek provider ekranında beş görsel doğrulandı.
- PASS: aynı tablette 9/9 UI testi: gerçek izinli açılış ve TR/EN × açık/koyu × normal/2× yazıda kaydırılan bileşenler. Gerçek izinler ADB ile kapatıldıktan sonra 1/1 ret testi; kendiliğinden sistem izni istenmedi, home'a geçilmedi. Bu hazırlık gerçek native izin penceresi kabulü sayılmadı.
- PASS: kullanıcı native fotoğraf erişim penceresinde seçim yaptı; beş farklı fixture gösterildi. Android READ_MEDIA_IMAGES=true bildirdiği için bu adım full erişim olarak kaydedildi, limited diye sunulmadı. Düzeltilen ×/· metadata ayraçları tablet ekranında kontrol edildi.
- PASS: yalnız üretilmiş bir ENG-05 fixture'ın is_favorite değeri 0→1 değişince açık ekrandaki ilgili satır Favorite: yes oldu; native değişiklik bildirimi ve yeniden sorgu gözlendi. Aynı test bayrağı tekrar 0'a döndürüldü; kişisel medya değiştirilmedi.
- PASS: kullanıcının ayrıca onayladığı tek ENG-06 fixture ile uygulama içi Keep fixture sonrası ready; sistem İptal sonrası cancelled/verified=true; kullanıcı sistem taşımasını onayladıktan sonra success/verified=true (IS_TRASHED=1). Reconcile without retry ve uygulamayı force-stop/yeniden açma sonrası success korundu. Yeni native istek gönderilmedi, journal/veri sıfırlanmadı; fixture sistem çöp kutusunda bırakıldı. Kullanıcının kişisel çöp kutusu arayüzü incelenmedi.
- Cihaz testleri için SDK integration_test dev bağımlılığı eklendi; production paket sürümleri değişmedi. Dart fixture üreticisi Python gerektirmiyor ve mevcut çıktıyı ezmiyor. tools/device_ui.ps1 yalnız geliştirme uygulaması foreground iken uygulama etiketlerini/screenshot'ı okur; başka uygulamanın ekranını incelemez.
- İlk test hazırlık hataları, test sonunda SDK'nın uygulamayı kaldırması, sürekli animasyon bekleyişi ve USB kopması ayrı kaydedildi. Son geçerli koşular yukarıdaki PASS sayılarıdır. --no-uninstall tekrarlanabilir komutlara eklendi; pending trash sırasında kurulum/kaldırma/veri sıfırlama yapılmaz. Ayrıntı ve komutlar docs/android-device-regression.md içinde.
- NOT RUN/BLOCKED: TalkBack kullanıcının tercihiyle kapalı; VoiceOver, katılımcılı UX ve iOS native/build bu teslimde yapılmadı. iOS ve gelecekteki UI/ENG görevleri tamamlandı diye kapatılmaz. Normal uygulama Home/sonraki özellikleri UI-02'de açık stub; tam ürün değildir.
- Son UI tekrar koşusu: 9/9 PASS; her birleşimde gerçek locale, Theme.brightness ve MediaQuery textScaler ayrıca kontrol edildi. Test fixture favori bayrağı geri yüklendi.
- Limited seçim NOT RUN: ADB ile hazırlanan limited durumundan Manage selected photos, picker göstermeden authorized durumuna döndü. Kullanıcı sistem ayarlarında da sınırlı seçimi doğrulayamadı. Bu durum başarı olarak kaydedilmez; ENG-08/#9 ve iOS kabulü açık kalır. Kalıcı gerçek limited grant, seçim değişimi ve --dart-define=EXPECT_LIMITED=true koşusu sonraki cihaz kabulüdür.
- PASS: son normal main.dart Android debug APK yeniden derlenip aynı geliştirme kimliğiyle install -r kuruldu. Türkçe welcome/çöp kutusu politikası → Devam → Home → Ayarlar → Android geri → Home fiziksel cihazda kontrol edildi. İlk ara APK kopyası bulunamadı; gerçek main hedefi yeniden build/kurulumla doğrulandı. İlk ekran sorgusu activity foreground olmadan güvenlik guard'ında durdu; app foreground olduktan sonra kontrol ve fixture içermeyen welcome screenshot'ı alındı.
- Test için değiştirilen USB'de ekranı açık tutma ayarı başlangıçtaki 0 değerine geri alındı; sistem font scale ve night mode değiştirilmedi. Uygulama verisi/journal korunur; beş ENG-05 test görseli ve çöp kutusundaki tek ENG-06 fixture otomatik silinmedi.
## ENG-10 — Albüm ve tarih filtreleri · 9 Aralık 2026

- Taban: main 1cc9f5bed26c43a24a99f3eccc32d9b4dbad54f7; ayrı feature/eng-10 worktree. Ön kontrol: açık PR veya origin'de olmayan commit yoktu. Eski UX worktree'leri önceki taslakları içeriyor; aynı dosyaların güncel halleri main'de, tekil eksik dosya yok. Kullanıcı taslakları ezilmedi veya geriye doğru yeniden push edilmedi. README'deki eski merge/test durumu bu teslimde düzeltildi.
- Kapsam: FIL / FIL-EMPTY, spec 0.8 / token 0.2. Açık all-accessible seçeneği, gerçek repository'den albümler, ay/yıl ve gün aralığı, local calendar → UTC [start,end), null tarih kuralı ve değer eşitliği. Uygula ilk en fazla 50 fotoğrafı salt okunur gösterir. Pagination ENG-11, start/session ENG-14 ve swipe ENG-15; yeni oturum veya galeriye yazma taklit edilmedi. Native SQL ve paket/lock sürümleri değişmedi.
- PASS: flutter pub get --enforce-lockfile; flutter gen-l10n; flutter analyze --no-pub (No issues found, exit 0); dart format --output=none --set-exit-if-changed lib test integration_test (83 dosya, 0 değişiklik); dart run tools/generate_design_tokens.dart --check; 97 TR/EN/manifest anahtarı ve copy eşleşmesi; git diff --check.
- PASS: flutter test test --no-pub --reporter expanded — **222/222**, exit 0. Önceki 195 teste 10 domain + 17 ekran testi eklendi. Gece yarısı, UTC+3, ay/yıl sonu/artık gün, modellenen 23/25 saatlik DST sınırı, unknown tarih, deterministik tie-breaker, boş/kayıp albüm, null cursor, eski filter/permission cevabı, retry, gerçek SDK picker giriş/iptali, limited aynı-enum/yeni revision, 320px/2× TR/EN açık/koyu kapsandı. Bunlar fiziksel timezone/limited testi iddiası değildir.
- PASS: flutter build apk --debug --no-pub --target lib/main.dart — 46,7 saniye, exit 0. APK build/app/outputs/flutter-apk/app-debug.apk; bu teslimde cihaza kurulmadı. Java native-access ve photo_manager KGP uyarıları sürüyor; sürüm yükseltmesi kapsam dışında. Analiz/test paralel başlangıcında Flutter startup lock bekledi ve sonra exit 0 tamamlandı; bekleme hata sayılmadı.
- İlk FAIL/düzeltmeler: testte void reset için await ve kurulu SDK'da olmayan tooltip getter kullanımı düzeltildi. Ay menüsünde henüz üretilmemiş satıra .last uygulama yerine gerçek scroll finder'ı kullanıldı; loading metin yerine semantik etiketi doğrulandı ve handle test içinde kapatıldı. Kaydırma sonrası bir kare beklenerek görünmeyen düğmeye dokunma uyarıları giderildi, dokunuş kaçırmaları fail yapıldı. Büyük yazı için dropdown yüksekliği esnekleştirildi. Son manuel manifest karşılaştırması yeni anahtarların yanlış JSON bölümüne eklendiğini buldu; messages bölümüne taşınıp 97/97 kontrolü geçirildi. Son 222/222 ve temiz analiz önceki başarısız koşulardan ayrıdır.
- NOT RUN: bu yeni ekranın fiziksel Android albüm/tarih/geri, landscape ve gerçek sınırlı seçim kabulü; adb devices listesi boştu. Önceki ENG-09 cihaz sonuçları ENG-10 ekranının testi sayılmaz. Tablet tekrar bağlandığında yalnız üretilmiş fixture albümüyle docs/design/eng-10-filters.md kontrol listesi uygulanmalı. Kurulum gerekirse veri/journal korunmalı; pending native işlem varken kurulum/veri sıfırlama yapılmamalı.
- BLOCKED/NOT RUN: iOS build/native Windows ortamında BLOCKED; TalkBack/VoiceOver ve katılımcılı UX bu turda NOT RUN. ENG-08/#9 gerçek limited seçim ve iOS kabulü açık kalır.
- Kod ve otomatik kontroller incelemeye hazır; ENG-10 fiziksel tablet adımı tamamlanmış gibi gösterilmez. ENG-11'e bu turda geçilmedi. Tasarım/veri/durum sözleşmesi, resmi Dart/Flutter kaynakları ve gerçek cihaz adımları docs/design/eng-10-filters.md içinde.
- ENG-10 kod kabulü tamamlandı; fiziksel kontrol yapılmış gibi sayılmadan UI-04/#50 son kabulüne devredildi. Tablet için filtre senaryoları bu kayda ve issue #50'ye bağlandı; gerçek limited seçim #9'da kalır. Kod merge'i release veya iOS/native cihaz kabulü değildir.

## ENG-11 — Sayfalama ve thumbnail belleği · 9 Aralık 2026

- Taban: main `25f02039bc9315bc25d855cdfd851c1efa539738`; dal `feature/eng-11`, ayrı worktree. Bu kayıt **commit edilmemiş yerel değişiklikler** içindir. Paket/lockfile, DB şeması, native yazma ve Home/UI-03 değiştirilmedi. Spec 0.8 / token 0.2; FIL, PHO, MSG ve BTN bileşenleri; beş yeni TR/EN mesajı. Teknik sözleşme ve PR açıklaması [eng-11-paging.md](design/eng-11-paging.md) içinde.
- Ortam: Windows/PowerShell; Flutter **3.44.0**, Dart **3.12.0**, Android Studio JBR. Fiziksel **Samsung SM-A336E, Android 16 / API 36**. Seri numarası, VM servis erişim adresi, medya kimliği veya yolu rapora alınmadı. Cihazda bu koşu için kullanıcı tarafından **tam fotoğraf erişimi** verildi; limited testi olarak sayılmadı.
- PASS: `flutter pub get --enforce-lockfile`; bağımlılık sürümleri değişmedi. `flutter gen-l10n`; `dart run tools/generate_design_tokens.dart --check`. ARB TR/EN ve manifest **102/102** mesajla eşleşti, manifestteki copyKey kaynakları ve beş yeni metin copy.md içinde doğrulandı.
- PASS: `dart format --output=none --set-exit-if-changed lib test integration_test test_driver tools/generate_design_tokens.dart` — **93 dosya, 0 değişiklik**. `flutter analyze --no-pub` — **No issues found, 10,6 saniye**. `flutter test --no-pub test --reporter expanded` — **249/249, yaklaşık 8 saniye**. Önceki 222 teste 27 yeni kontrol eklendi; son küçük düzeltmelerden sonra tam suite tekrar geçti. Yerel loglar `build/eng11-delivery-analyze.log` ve `build/eng11-delivery-tests.log` içinde, Git dışında tutuldu.
- PASS: `flutter build apk --debug --no-pub --target lib/main.dart` — **33,2 saniye, exit 0**; normal giriş APK'sı `build/app/outputs/flutter-apk/app-debug.apk`. photo_manager Kotlin Gradle Plugin/Java native-access uyarıları var; hata veya paket yükseltmesi yok. Son normal APK'yı telefona geri kurma denemesi bağlantı olmadığı için **kurulumdan önce durduruldu**. Kullanıcı daha sonra **“Şimdilik kurma”** dedi; normal APK kurulumu ertelendi (**NOT RUN**), yeni cihaz komutu çalıştırılmadı. Native suite sonrası journal tekrar okuması da **NOT RUN**. Testler sırasında uninstall fallback veya başarısız kurulum logu yok.
- Unit kapsamı: 50.000 kaydı 1.000 sayfada okuyup en fazla 150 metadata tutma; lazy okuma; single-flight; aynı cursor ile açık retry; kimlik dedup; eski pencereden dönen öğeyi, tekrarlayan cursor'ı ve fazla büyük sayfayı reddetme; ilk hatada otomatik retry olmaması; dispose/background/aynı limited enum ile izin revizyonu/galeri değişimi sonrası eski sonucu atma. Native adaptörün üretilmiş cursor ile önceki sayfaları yeniden taramaması ve kaybolan cursor'ı reddetmesi mock testleriyle doğrulandı.
- Thumbnail kapsamı: 4 MiB/48 kayıt LRU, 2 aktif/12 pending sınırı, aynı ID+boyut için devam eden isteğin paylaşılması, boyut basamakları, büyük cevap ve büyük backing-buffer view davranışı, hata sonrası açık retry, scope dispose/queued işlerin iptali ve geç cevabın cache'e alınmaması.
- Widget kapsamı: mevcut filtre ekranında devam/hata/tekrar dene; görünen satırlar + sonraki üç önizlemenin sınırlı isteği; izin kaybında görünüm/cache temizliği; geç append'in görünmemesi. Yeni sayfa hatası **320 logical px / %200 yazı / TR / koyu tema / reduced motion** ile taşmadan gösterildi; tekrar deneme eylemi >=48 logical px, enabled/button/focus/tap semantics ile doğrulandı. Mevcut FIL testlerinin TR/EN, açık/koyu ve büyük yazı kontrolleri de son tam suite içinde geçti. Sayfa hatası live region olarak işaretlendi. Bunlar gerçek TalkBack/VoiceOver oturumu değildir.

### Fiziksel cihazda profil belleği — PASS

Gerçek komut: `flutter drive --profile --no-pub --keep-app-running --profile-memory=build/eng11-devtools-host-memory.json --driver=test_driver/eng11_memory_driver.dart --target=integration_test/eng11_memory_test.dart -d DEVICE_ID` — **exit 0**. Profil APK derlemesi **23,0 saniye / 24,1 MB**. Kaynak, her sayfada üretilen sentetik metadata ve 64 KiB byte tamponlarıdır; fotoğraf decode veya cihaz galerisi okuması yoktur. Host VM Service üzerinden her kontrol noktasında `getAllocationProfile(gc:true)` ve `getMemoryUsage` alındı; toplam süreç RAM'i veya kesintisiz peak ölçümü değildir.

| Okunan kayıt | Tutulan metadata / canlı MediaRef | Cache kayıt / byte | GC sonrası Dart heap byte |
|---|---:|---:|---:|
| 50 | 50 / 50 | 3 / 196.608 | 7.383.472 |
| 5.000 | 150 / 150 | 48 / 3.145.728 | 10.339.856 |
| 25.000 | 150 / 150 | 48 / 3.145.728 | 10.338.448 |
| 50.000 | 150 / 150 | 48 / 3.145.728 | 10.339.952 |

- 5.000–50.000 aralığında tutulan veri ve heap doğrusal büyümedi. Bu örnek thumbnail tamponunda **48 kayıt limiti önce dolduğu için 3 MiB** tutuldu; 4 MiB üst sınırının sınır/eviction davranışı ayrıca unit testte doğrulandı.
- Sayısal sonuçlar [eng-11-memory.json](evidence/eng-11-memory.json) içinde. Yerel host raporu `build/eng11_memory_summary.json`; DevTools uyumlu bellek kaydı **19.157 byte / 3 periyodik sample**. Ayrıntılı VM kontrol noktaları dört adettir; iki örnekleme yöntemi birbirinin yerine sayılmadı.
- Bu profil koşusundan sonra eklenen fazla büyük sayfayı erken reddetme koruması ve hata duyurusu son 249 test/analiz koşusunda doğrulandı; normal sayfalama/bellek yolu değiştirilmedi.

### Fiziksel cihazda native fixture — PASS

Gerçek komut: `flutter test integration_test/android_gallery_test.dart --no-pub --no-uninstall -d DEVICE_ID --reporter expanded` — **4/4, yaklaşık 5 saniye, exit 0**. Debug derlemesi **27,3 saniye**. Yalnız mevcut `GalleryCleaner_ENG05_Fixtures` albümündeki beş üretilmiş 256×256 görsel kullanıldı:

1. Metadata/resolve ve beş farklı decode edilebilir thumbnail; dosya boyutu/orijinal okuma yok.
2. Native cursor devamı **2 + 2 + 1**, toplam beş benzersiz öğe; gelecek tarih filtresi boş. Bu koşu yeni keyset SQL yolunu gerçek Android MediaStore üzerinde çalıştırdı.
3. Uygulama izin revizyonu suspend/resume olduğunda eski reader reddedildi, yeni reader okuyabildi. Sistemden izni gerçekten geri alma testi olarak sayılmadı.
4. Ayrı repository probe ekranında provider üzerinden beş görsel gösterildi.

Kurulum öncesi yalnız uygulamanın test journal'ı okunarak `pending=false / status=success` doğrulandı; mevcut ENG-06 geçmişi korundu. `--keep-app-running` ve `--no-uninstall` kullanıldı; uninstall, veri sıfırlama, fotoğraf ekleme/silme veya sistem trash çağrısı yapılmadı. USB sırasında geçici açık kalma ayarı her koşunun `finally` bloğunda önceki değerine döndürüldü ve eşleşmesi doğrulandı. Fotoğraf izni ADB ile değiştirilmedi; kullanıcı verdi.

### İlk başarısız koşular ve sınırlar

- İlk offline pub get eksik GoRouter cache'i nedeniyle FAIL; kilit dosyası zorlanarak normal pub get PASS. İlk test derlemelerinde generic `Failed` tipi ve `ScrollCacheExtent` için eksik rendering import'u düzeltildi. İlk analizdeki lint/deprecated kullanım uyarıları giderildi.
- Yeni widget retry testinde varsayılan İngilizce metin yanlışlıkla `Retry` aranıyordu; gerçek `Try again` metni ve görünür düğmeye kaydırma kullanılarak düzeltildi. Assertion kaldırılmadı. Windows PowerShell→Python metin aktarımında yeni Türkçe karakterlerin `?` olması tespit edildi; UTF-8 kaynaklar düzeltilip l10n yeniden üretildi. Son tam test/analiz bunlardan sonra geçti.
- İlk cihaz profil koşusu **FAIL / SocketException**: cihazdan host'a yönlendirilmiş VM servis adresine erişilmeye çalışılıyordu. VM istemcisi host driver'a taşındı; ikinci profil koşusu PASS. İlk başarısız log `build/eng11-profile.log`, başarılı koşu `build/eng11-profile-host.log`; başarısızlık gizlenmedi.
- İlk ek manifest kontrolü tüm ARB adlarının copy.md içinde aynen bulunmasını varsaydı ve FAIL oldu. Manifestin `copyKey` eşlemesi kullanılarak doğru kontrol yapıldı: **102/102 PASS**, ürün kaynaklarında bu nedenle değişiklik gerekmedi.
- **NOT RUN:** gerçek 50.000 fotoğraflı galeri, yeni FIL devam düğmesinin >50 gerçek fixture ile fiziksel UI turu, native/decoded-image toplam peak RAM, frame timing ve uzun oturum; ENG-28 performans çalışmasında ayrıca ölçülmeli. Beş native fixture sonucu sentetik 50k profilinden ayrı tutuldu. Gerçek limited picker/reselection #9, TalkBack/VoiceOver, fiziksel büyük yazı ve landscape, katılımcılı UX kabulü bu turda yapılmadı.
- **BLOCKED:** iOS build/native doğrulaması, bu Windows ortamında Mac/Xcode erişimi olmadığı için. iPhone sahipliği tek başına native build kanıtı değildir.
- CONTRIBUTING.md akışıyla dal, kapsam, lockfile, format/analiz/test ve diff kontrolü doğrulandı. Worktree main tabanından temiz oluşturuldu; son değişiklikler için ikinci bağımsız checkout koşusu **NOT RUN**. Commit/push/PR/CI/ikinci geliştirici incelemesi henüz yapılmadı; issue #12 açık tutulur. Bu sonuç release, tüm galeri performansı veya iOS kabulü değildir.

### ENG-11 son kod incelemesi · 10 Aralık 2026

- Ek kaynak incelemesinde, dördüncü sayfa eklenirken ilk 50 metadata bırakıldığı halde sayısal scroll offset'inin korunması nedeniyle yeni fotoğrafların çoğunun yukarıda kalabildiği bulundu. Lazy, centered sliver yapısıyla her başarılı devam okumasının ilk yeni fotoğrafı görünür alanın başına alındı. Önceki fotoğraflar yukarıda kalır; yükseklik tahmini ve tüm satırları oluşturma yoktur.
- Kaydırma anchor'ı kendi okuma kapsamına bağlandı. Galeri yeniden okununca aynı medya yeni ilk sayfada bulunsa da eski anchor geçersizleşir; filtre/izin değişimi, baştan yükle ve geç async tamamlanma korumaları vardır. Ek kaynak incelemesinde bu düzeltmelerden sonra açık kod blocker'ı bulunmadı. Bu, Özgür'ün/Tech Lead'in PR onayı yerine geçmez.
- İki yeni widget regresyonu: dördüncü sayfada **Photo 151 anında görünür**, Photo 150 yukarıda ve Photo 200/footer aşağıda erişilebilir; baştan yükle Photo 1'e döner. İkinci test, eski anchor yeni ilk 50 metadata içinde kalsa bile galeri yenilenmesinin ekranı başlangıca döndürdüğünü kontrol eder.
- İlk regresyon koşularında lazy satırların yüklenme sonrası boy değişimi nedeniyle görünmeyen düğmeye dokunma **FAIL** oldu. Yardımcı, gerçek kaydırma hareketleri ve `hitTestable()` bekleyişiyle düzeltildi. İlk 250'lik tam koşu, yardımcı Photo 1'i 1000 px adımla geçtiği için **249 PASS / 1 FAIL** verdi; ilk satır kontrolü için 100 px adım seçildi. Assertion veya hit-test uyarısı kaldırılmadı. Loglar `build/eng11-anchor-before.log`, `eng11-anchor-after*.log`, `eng11-anchor-final-tests.log`, `eng11-anchor-scope*.log` içinde.
- Son gerçek komutlar: `dart format --output=none --set-exit-if-changed lib test integration_test test_driver tools/generate_design_tokens.dart` — **93 dosya / 0 değişiklik**; `flutter analyze --no-pub` — **No issues found / 9,0 saniye**; `flutter test --no-pub test --reporter expanded` — **251/251 / yaklaşık 9 saniye**. Tabanın 222 testine toplam **29 yeni test** eklendi. Son loglar `build/eng11-complete-analyze.log` ve `build/eng11-complete-tests.log`.
- Son kodla `flutter build apk --debug --no-pub --target lib/main.dart` — **24,1 saniye / exit 0**. Log `build/eng11-complete-build.log`; APK `build/app/outputs/flutter-apk/app-debug.apk`. `git diff --check` PASS; pubspec/lockfile ve Android/iOS native dosyalarında diff yok. APK cihaza kurulmadı.
- 9 Aralık sentetik fiziksel profil ve dört native fixture sonucu, o tarihte ölçülen gerçek sonuçlar olarak yukarıda korunur; repository/thumbnail/bellek kodu bu son UI düzeltmesinde değiştirilmedi. Yeni centered sliver ekranının fiziksel cihaz turu **NOT RUN**. Kullanıcının “Şimdilik kurma” kararı nedeniyle cihaza yeniden kurulum yapılmadı; iOS ve gerçek büyük galeri sınırları devam eder.

### ENG-11 teslim ve kapanış kararı · 10 Aralık 2026

PM, kapanış için gerekli teslim adımlarının tamamlanmasını, gereksiz telefon kurulumunun yapılmamasını ve sonraki issue'ya geçilmesini açıkça istedi. Bu talep ENG-11 commit/push, PR üzerinden teslim ve merge/kapanış yetkisidir. Mevcut 4/4 native fixture ve fiziksel sentetik profil kabul kanıtı korundu; son salt okunur sliver düzeltmesi için 251/251 otomatik kontrol ve kaynak incelemesiyle kod kabulü yapıldı. İkinci geliştiricinin manuel onayı yapılmış gibi gösterilmez; PM bu teslimle kapanış istedi.

Son sliver'ın fiziksel UI turu, TalkBack/VoiceOver ve büyük yazı/landscape kabulü UI-04/#50'nin açık son cihaz kabulünde; gerçek büyük galeri/native-decoder peak RAM/frame timing/uzun oturum ENG-28/#29 kapsamında kalır. iOS doğrulaması #8/#21, limited picker #9 kapsamında açık kalır. Bunlar PASS'a çevrilmedi; ENG-11 kod kapanışı release veya tüm cihaz kabulü değildir. Yeni normal APK kurulumu gerekmediği için yapılmaz.

Temiz checkout doğrulaması **PASS**: uygulama commit'i `cfe63d97278d70e9320babfda454498e090a8758`, ayrı detached `eng-11-verification` worktree'si. `flutter pub get --enforce-lockfile` PASS; format **93 dosya / 0 değişiklik**, `flutter analyze --no-pub` **No issues found / 10,0 saniye**, `flutter test --no-pub test --reporter expanded` **251/251 / yaklaşık 13 saniye**. Son `git status --short` boş; lockfile/codegen diff'i yok. Yerel loglar `build/eng11-clean-pub.log`, `eng11-clean-analyze.log`, `eng11-clean-tests.log`. Bu kayıt önceki “ikinci checkout NOT RUN” anlık durumunu günceller. Ayrı checkout'ta Android build/device testi tekrar edilmedi; aynı kodun yukarıdaki APK/native/profil kanıtları kullanılır. Repository'de CI workflow henüz yoktur (ENG-29 kapsamı); CI PASS iddiası yapılmaz.

## ENG-12 — Drift bağlantı altyapısı · 10 Aralık 2026

- Önceki görev ENG-11, [PR #59](https://github.com/cerentolunay/gallery-cleaner/pull/59) ile main `05c40ad462ae739758688fcf362770dc2b99761e` içine merge edildi ve #12 completed kapandı. Ana proje klasöründeki temiz main de fast-forward güncellendi. ENG-12/#13 ayrı `feature/eng-12` worktree'sinde, bu main tabanından başladı. Bu bölüm henüz commit edilmemiş ENG-12 kodu içindir.
- Kapsam ve dosyalar: [database-bootstrap.md](database-bootstrap.md). Executor enjeksiyonlu Drift, app-scope sahipliği ve dispose, FK etkinleştirme/doğrulama, desteklenmeyen migration reddi, Android özel bootstrap dizini ve backup kuralları. Ürün tabloları ENG-13'tedir; boş bootstrap dosyası ayrı adla açılarak ilk ürün şeması sürüm1 korunur. Domain/UI/native galeri/silme API'si değiştirilmedi.
- Ortam: aynı Flutter **3.44.0 / Dart3.12.0**, Windows/JBR/Android SDK. Pinler resmî metadata ve yerel kaynakla kontrol edildi; `flutter pub get` **PASS**. drift/drift_dev **2.36.0**, drift_flutter **0.3.1**, path_provider **2.1.6**, build_runner **2.15.1**. Flutter `meta1.18.0` pinini koruyan analyzer **13.0.0** çözüldü. sqlite3 **Dart paketi3.5.2**; bu engine sürümü değildir. Eski lockfile ile karşılaştırmada **mevcut sürümlerden 0 değişiklik, 60 yeni paket**, override yok. Doğrudan paket LICENSE kontrolleri MIT/BSD-3-Clause; eski SDK paketleri yükseltilmedi.
- PASS: `dart run build_runner build` — ilk koşu **53 saniye**, config sonrası **13 saniye**. Yalnız yeni Drift generated dosyası oluşturuldu; `--delete-conflicting-outputs` veya elle generated düzenleme yapılmadı. `build.yaml` resmî `generate_manager:false` seçeneğini kullanır.
- PASS: son format **101 dosya / 0 değişiklik**; `flutter analyze --no-pub` — **No issues found / 11,6 saniye**. `flutter test --no-pub test --reporter expanded` — **265/265 / yaklaşık 19 saniye**. Önceki 251 teste **14 yeni test** eklendi; `build/eng12-delivery-analyze.log` ve `eng12-delivery-tests.log` içinde gerçek loglar korunur. İlk tam koşu da 265/265 PASS; son test sahiplik düzeltmesinden sonra tekrar doğrulandı.
- PASS: son `flutter pub get --enforce-lockfile`, `dart run tools/generate_design_tokens.dart --check` ve `git diff --check`. Runtime backup/restore, fiziksel Android DB açılışı, CI ve ikinci checkout bu statik kontrollerin yerine sayılmadı. ENG-12 kodu henüz commit/push/PR edilmedi.
- Yeni sekiz DB testi: ürün tablosu olmaması; TEMP sentetik insert/join/read; ilk sorgudan önce FK=1; orphan kaydının SQLite787 ile reddi ve boş tablo; iki bağlantıda FK/izolasyon; close sonrası sorgu reddi; dosyada close/reopen/persistence; v2 fixture'ı v1 ile açma reddinde sürüm/kayıtların korunması. Fixture şeması yalnız testlerde, bilinen dosya/sidecar temizliği nonrecursive; veri reset/fallback yok.
- Üç provider testi: okunmadan executor açılmaması, scope içinde tek sahiplik, dispose sonrası kapalı bağlantı; bağımsız memory scope'ları; doğrulanmamış host opener'ının kalıcı dosya açmadan reddi. Üç backup kontrolü: manifestte iki policy referansı ve legacy/cloud/device-transfer içinde gerçek DB dizininin tamamının dışlanması. PowerShell XML parse kontrolü de PASS. Gerçek backup/restore taşıması değildir.
- PASS: `flutter build apk --debug --no-pub --target integration_test/android_database_test.dart` — ilk **64,5 saniye**, son test temizliği sonrası **13,6 saniye**. Son artifact `build/artifacts/eng12-database-probe-debug.apk`; arm64-v8a/armeabi-v7a/x86_64 için libsqlite3.so paketlendiği ZIP metadata kontrolüyle doğrulandı. Native kütüphanenin Android'de yüklenip DB açması henüz bu derlemeden çıkarılamaz.
- PASS: `flutter build apk --debug --no-pub --target lib/main.dart` — **27,3 saniye**, normal giriş derlenir. Sonraki değişiklik yalnız testlerin bağlantı sahipliği/çift close temizliğidir; ürün kodu aynı kaldı. photo_manager KGP/Java native-access uyarıları sürer; build hatası yok.
- İlk analiz **FAIL**: boş şema için generator'ın ürettiği manager sınıfında kullanılmayan `_db` warning'i vardı. Generated dosya/lint bastırılmadı; desteklenen manager üretim ayarı kapatıldı, kod yeniden üretildi ve analiz PASS oldu. In-memory paralel bağlantı testindeki Drift debug çoklu-instance uyarısı beklenen bağımsız memory bağlantılarından gelir; test başarısızlığı değildir ve gizlenmedi.
- Ek kaynak incelemesinde ürün kodu için blocker bulunmadı. Integration testinde container dispose + elle close nedeniyle çift kapatma tespit edildi; test doğrudan bağlantı sahipliğiyle her bağlantıyı bir kez kapatacak şekilde düzeltildi. Provider testleri de dispose'ı elle close ile maskelemeden doğrular. Son 265/265 bu düzeltmelerden sonradır.
- İlk cihaz hazırlığında ADB `unauthorized` olduğu için DB açılışı **NOT RUN** idi; kullanıcı USB iznini verdikten sonra aşağıdaki gerçek koşu **PASS** oldu. Bu önceki durum cihaz başarısı sayılmadı. Android backup/restore transport ve ikinci bağımsız ENG-12 checkout koşusu halen **NOT RUN**.
- **BLOCKED:** iOS build/native/backup exclusion doğrulaması, Windows ortamında Mac/Xcode erişimi yok. Bu yüzden kalıcı varsayılan opener Android dışını dosya oluşturmadan reddeder; çapraz platform in-memory başarı iOS kabulü sayılmaz.

### ENG-12 gerçek Android DB testi · 10 Aralık 2026

- Kullanıcı USB hata ayıklama iznini verdi. **Samsung SM-A336E / Android16 / API36**: ADB yetkili, kendi ENG-06 journal'ında pending=false/status=success doğrulandı; cihaz kimliği ve journal içeriği loglanmadı. Galeri/fotoğraf izni istenmedi, medya okunmadı veya taşınmadı.
- Kurulum: `adb -d install -r build/artifacts/eng12-database-probe-debug.apk` — **Success**. Önceki son integration APK kullanıldı; uninstall/clear/fallback çalıştırılmadı. APK kurulduktan sonra journal eşitliği tekrar doğrulandı. `adb -d shell am start -S -n test.gallerycleaner.gallery_cleaner/.MainActivity` ile yalnız test girişi açıldı.
- Yalnız kendi uygulama PID'sinin logundan VM portu özel olarak alındı ve `adb -d forward tcp:0 tcp:VM_PORT` ile yönlendirildi. `flutter drive --no-pub --driver=test_driver/eng12_database_driver.dart --target=integration_test/android_database_test.dart --use-existing-app=PRIVATE_FORWARDED_VM_URL --keep-app-running -d DEVICE_ID` — **exit0 / All tests passed. / 8,5 saniye**. Yeni host driver sonucu toplar; APK'yı yeniden kurmaz. VM adresi/cihaz kimliği kanıta yazılmadı; `build/eng12-device-drive.log` içindeki geçici VM adresi koşudan sonra redakte edildi.
- Gerçek varsayılan opener/native SQLite ile özel bootstrap DB açıldı, sabit sentetik fixture yazıldı ve bağlantı kapatıldı. İkinci bağımsız bağlantıda aynı değer okundu, her iki bağlantıda FK ayarı1 doğrulandı ve her bağlantı bir kez kapandı. **1/1 integration senaryosu PASS**. Cihazda orphan/787 enforcement veya process-death yapılmadı; orphan reddinin kanıtı yukarıdaki host testleridir.
- Son kontrol: özel DB dosyası mevcut, önceki ENG-06 journal'ı tamamen aynı. Yalnız bu koşunun port forward'ı kaldırıldı; geçici USB'de açık kalma ayarı eski değerine döndürüldü ve eşleşme doğrulandı. Sentetik tablo/kayıt ayrı bootstrap DB'de bırakıldı; ürün DB'sine veya medyaya dokunulmadı. Normal uygulama yeniden kurulmadı.
- Son host driver eklendikten sonra `dart format --output=none --set-exit-if-changed lib test integration_test test_driver tools/generate_design_tokens.dart` — **102 dosya / 0 değişiklik**; `flutter analyze --no-pub` — **No issues found / 8,8 saniye / exit0** (`build/eng12-device-final-analyze.log`). Ürün/test hedef kodu değişmediği için önceki son **265/265** host koşusu geçerlidir; gereksiz tam tekrar yapılmadı. Son `git diff --check` PASS.
- Cihaz kabulü tamamlandı; ENG-12 kodu ve kanıtı halen yerelde, commit/push/PR yok. #13 teslim ve yayın onayı öncesinde kapatılmadı. Backup transport ve iOS sınırları yukarıdaki gibi sürer.

### ENG-12 teslim onayı · 10 Aralık 2026

PM, cihaz kabulü ve yerel sonuçları gördükten sonra “teslim edebiliriz eksik yoksa” diyerek commit/push, PR, merge ve #13 kapanışını onayladı. Tekrar kaynak/diff incelemesinde açık kod blocker'ı bulunmadı; bu inceleme ikinci geliştiricinin insan onayı olarak gösterilmez. Teslimden önce bağımsız temiz checkout doğrulaması yapılır ve gerçek sonucu ayrıca kaydedilir. Telefon testi zaten PASS olduğundan yeni kurulum veya galeri işlemi gerekmez. iOS ve backup transport sınırları korunur.

### ENG-12 bağımsız temiz checkout ve PR teslimi · 10 Aralık 2026

- Uygulama commit'i **`5cbfc5a404c7594ec803c799477ee61fb15b98f2`**, ayrı detached `eng-12-verification` worktree'si. `flutter pub get --enforce-lockfile` PASS; `dart run build_runner build` **37 saniye / PASS**; format **102 dosya / 0 değişiklik**, `flutter analyze --no-pub` **No issues found / 6,1 saniye**, `flutter test --no-pub test --reporter expanded` **265/265 / yaklaşık12 saniye**.
- Kod üretimi sonrası lockfile/üretim kodu/generated içerik diff'i yok. Generated dosyanın HEAD ve yeniden üretilmiş filtrelenmiş blob hash'i aynı (`3ee506b3725eeaeb54d883f68378545e69de6c83`); yalnız LF/CRLF index stat farkı stage refresh ile eşitlendi, staged diff boş ve son `git status --short` temiz. Generated içerik elle düzenlenmedi.
- İlk kontrol betiği token adımında PowerShell `NativeCommandError` ile durdu: Dart'ın stderr'e yazdığı `Running build hooks...` bilgilendirmesi `$ErrorActionPreference='Stop'` tarafından hata sayıldı. Öncesindeki analiz ve 265 test PASS idi. Token komutu gerçek subprocess çıkış koduyla yeniden çalıştırıldı: **exit0 / PASS**; ürün/test assertion değişikliği yapılmadı. İlk wrapper hatası gizlenmedi. Son diff kontrolleri PASS.
- Yerel temiz-checkout logları: `build/eng12-clean-pub.log`, `eng12-clean-codegen.log`, `eng12-clean-format.log`, `eng12-clean-analyze.log`, `eng12-clean-tests.log`, `eng12-clean-tokens-recheck.log`. Bu doğrulama önceki bağımsız checkout NOT RUN durumunu günceller. Aynı ürün kodunun mevcut Android build ve 1/1 fiziksel DB kanıtı kullanılır; cihaz testi/kurulum tekrar edilmedi.
- `feature/eng-12` GitHub'a push edildi ve [PR #60](https://github.com/cerentolunay/gallery-cleaner/pull/60) main'e açıldı; Closes #13, komut/cihaz sonuçları, risk ve rollback açıklamada. Bu son takip yalnız belge/roadmap teslim kaydıdır. Repository'de henüz CI workflow yok (ENG-29); GitHub CI PASS iddiası yapılmaz. İnsan ikinci geliştirici onayı yerine PM'nin açık teslim/merge yetkisiyle ilerlenir. iOS BLOCKED, gerçek backup transport/process-death NOT RUN kalır.

## ENG-13 — Ürün şeması ve migration altyapısı · 10 Aralık 2026

- Kullanıcı sıradaki issue'nun uygulanmasını ve PR açılmasını istedi: **ENG-13/#14**. Bu görev commit/push/PR yetkisiyle, main `f06ae856c420c1796e7f3fa2cbe420ec89f5e76b` tabanından ayrı `feature/eng-13` worktree'sinde yürütülür. Merge/issue kapanışı istenmedi; inceleme PR üzerinden yapılır. Önceki kullanıcı değişikliklerine dokunulmadı.
- Kapsam: [database-schema.md](database-schema.md). Kanonik yedi tablo, PK/unique/FK ve RESTRICT, sıralama/durum indeksleri, nullable metadata/kararlar, null volume normalizasyonu ve epoch-ms UTC. Ürün dosyası `gallery_cleaner.sqlite`; eski `eng12_bootstrap.sqlite` dosyasının sınıfı ayrı BootstrapDatabase'e taşındı. Provider artık ürün opener'ını kullanır; normal UI henüz DB'yi tüketmez. Domain/use case/native medya davranışı değiştirilmedi.
- Aynı Flutter **3.44.0 / Dart3.12.0**, drift/drift_dev **2.36.0** ve mevcut lockfile. `flutter pub get --enforce-lockfile` **PASS**; pubspec/lockfile veya Android/iOS native dosyalarında değişiklik yok. Yeni paket/override gerekmedi.
- `dart run build_runner build` **PASS**: ilk41 saniye; composite SQL FK için SessionItems import/doc referansı tamamlandıktan sonra son10 saniye, warning yok. Generated kod elle düzenlenmedi ve `--delete-conflicting-outputs` kullanılmadı. Resmî `drift_dev schema dump` ve `schema generate` exit0 ile ilk frozen v1 JSON ve iki test helper dosyası üretildi.
- İlk DB test koşusu **FAIL: 22 PASS / 1 test dosyası derleme hatası**. Drift'in `isNull` SQL fonksiyonu matcher ile çakıştı; test import'unda `hide isNull` kullanılarak giderildi. Assertion, test veya lint kaldırılmadı. Sonraki typed/constraint koşusu **15/15 PASS** (3,4 saniye). Loglar `build/eng13-db-tests-first.log` ve `eng13-typed-constraints.log`; ilk başarısızlık korunur. Bağımsız memory bağlantılarındaki Drift debug çoklu-instance uyarısı önceki testler gibi gizlenmedi.
- Son `flutter analyze --no-pub` — **No issues found / 8,5 saniye / exit0**. `flutter test --no-pub test --reporter expanded` — **285/285 / yaklaşık12 saniye / exit0**. Tabanın265 testine **20 yeni test**: 8 constraint/rollback +7 typed schema/UTC/metadata/index +5 frozen-v1/veri koruma testi. Loglar `build/eng13-analyze-final-source.log` ve `eng13-tests-final-source.log`.
- Frozen baseline testleri: fresh schema ile exported v1 eşleşmesi; mevcut v1 fixture'ının korunduğu v1→v1 kontrolü (upgrade değildir); beklenmedik kolonun SchemaMismatch ile yakalanması; ürünv2 fixture'ının v1 açılışında reddi sonrası user_version2 ve ayarının korunması; aynı dizindeki ayrı bootstrap/ürün dosyalarında bootstrap fixture/SQL/sürümünün korunması. Temp cleanup yalnız bilinen DB/sidecar dosyaları ve boş dizin; recursive silme yok.
- `flutter build apk --debug --no-pub --target lib/main.dart` — **PASS / Gradle57,8 saniye / komut60,0 saniye**; `build/artifacts/eng13-main-debug.apk` korundu. İlk product integration build **PASS / komut19,2 saniye**. Test fixture'larını her koşuda unique kimlikle üretip yalnız o satırları temizleyen son test hedefi tekrar derlendi: **PASS / komut11,2 saniye**, `build/artifacts/eng13-product-database-debug.apk`. Ürün kodu main build sonrasında değişmedi. Bilinen photo_manager KGP/Java native-access uyarıları sürer; build hatası yok.
- Ek kaynak incelemelerinde açık blocker bulunmadı. Bu, ikinci geliştiricinin insan PR onayı değildir. Gerçek cihaz sonucu, frozen export tekrar üretilebilirliği ve bağımsız temiz checkout sonucu tamamlandığında aşağıda ayrıca kaydedilir.
- **NOT RUN:** gerçek backup transport, process-death, uzun oturum/performans ve son ürün akışları. **BLOCKED:** iOS build/native/backup doğrulaması (Mac/Xcode yok); Android dışı kalıcı opener kapalı kalır. Host/frozen-v1 başarıları iOS veya gerçek backup kabulü sayılmaz.

### ENG-13 fiziksel Android ürün DB kabulü · 10 Aralık 2026

- Samsung **SM-A336E / Android16 / API36**; ADB authorized, journal pending=false/status=success. `adb install -r build/artifacts/eng13-product-database-debug.apk` Success; uninstall/clear/fallback yok. Test yalnız kendi uygulama VM servisine bağlanır ve sentetik DB kayıtları kullanır; fotoğraf izni/galeri/native taşıma çağrısı yok.
- İlk cihaz koşusu **FAIL / driver exit1 / 8,7 saniye**. Unique constraint gerçekten reddedildi; test yanlışlıkla doğrudan SqliteException/yalnızPK1555 bekliyordu. Gerçek background isolate hatası DriftRemoteException içinde SqliteException2067 idi; tekrar denemede aynı event ve aynı sequence iki ayrı unique kısıta çarpıyordu. Test, yalnız event PK'sini ihlal edecek farklı sequence ile ve resmi `remoteCause` API'sinde kesin SqliteException1555 beklentisiyle düzeltildi. Assertion kaldırılmadı veya genel “bir hata oldu” beklentisine gevşetilmedi; ürün kodu değişmedi. İlk redakte log `build/eng13-device-drive-first.log` içinde korundu.
- Düzeltilmiş test APK build **PASS / komut10,6 saniye**. `flutter drive --no-pub --driver=test_driver/eng13_database_driver.dart --target=integration_test/android_product_database_test.dart --use-existing-app=PRIVATE_FORWARDED_VM_URL --keep-app-running -d DEVICE_ID` — **exit0 / All tests passed. / 8,2 saniye**, **1/1 integration PASS**. Başarılı log `build/eng13-device-drive.log`; geçici VM URL'si redakte edildi.
- Aggregate rapor `build/eng13-device-response.json`: schemaVersion1, tables7, duplicateRejected/rollbackVerified/reopened/foreignKeys/fixtureCleaned **true**. Duplicate event transaction'ı event/decision/cursor/revision değişikliklerini geri aldı; sonraki başarılı transaction close/reopen sonrası korundu. Bütün FK kontrolü temiz; zaman UTC/milisaniye olarak okundu. Sonunda yalnız bu koşunun ürettiği event/item/session/media DB satırları child-first transaction ile temizlendi ve yoklukları doğrulandı; medya dosyası silinmedi.
- Son kontrol: ürün DB dosyası mevcut, ENG-06 journal'ı aynı; önceki bootstrap DB ve sidecar varlık/içerik hash'leri değişmedi (yalnız bool raporlandı). Teste ait forward kaldırıldı; geçici USB'de ekran açık kalma ayarı geri alındı ve eşleşme doğrulandı. Normal APK yeniden kurulmadı; başarılı cihaz adımı için başka manuel fotoğraf seçimi gerekmedi.

### ENG-13 son üretilebilirlik kapısı · 10 Aralık 2026

- Son kaynakla format kontrolü **120 dosya / 0 değişiklik**, son analiz **No issues found / 6,9 saniye / exit0**. Cihaz testi düzeltmesi yalnız integration hedefinin kesin hata beklentisidir; ürün kodu ve 285/285 host test kapsamı değişmedi. Bootstrap regresyon dosyası sınıfıyla uyumlu `bootstrap_database_test.dart` adına taşındı; sekiz eski test korundu.
- V1 şeması frozen dosyanın üzerine yazmadan `build/schema-reproduction` içine yeniden export edildi: **exit0 / 7,0 saniye**, JSON içerikleri eşit. Helper'lar `build/helper-reproduction` içine yeniden üretildi: **exit0 / 1,2 saniye**; format sonrası iki dosya frozen helper'larla aynı. Token kontrolü **exit0**; `git diff --check` PASS. Loglar `build/eng13-schema-reproduction.log`, `eng13-helper-reproduction.log`, `eng13-format-check.log`, `eng13-tokens.log`, `eng13-analyze-delivery.log`.
- Kod/kanıt commit'inden sonra bağımsız temiz checkout komutları tekrar doğrulanır; gerçek sonucu ve PR bağlantısı teslim kaydına eklenir. CI/native iOS/backup NOT RUN veya BLOCKED sınırları yukarıdaki gibi korunur.

### ENG-13 temiz checkout ve PR teslimi · 10 Aralık 2026

- Uygulama commit'i **`c8cf5d253cc4890cfd8be012bd057f130039cb2f`**, ayrı detached `eng-13-verification` worktree'si. Kilitli pub get **PASS**; codegen **38 saniye / PASS**; format **120 dosya / 0 değişiklik**; analyze **No issues found / 4,8 saniye**; tam test **285/285 / yaklaşık12 saniye** (komut27,8 saniye); token kontrolü **exit0**.
- Generated AppDatabase/BootstrapDatabase dosyalarının HEAD ve yeniden üretilmiş filtrelenmiş blob hash'leri aynı. LF/CRLF index stat bilgisi yalnız bu iki eşit generated dosyada refresh edildi; staged/unstaged diff yok, son `git status --short` temiz. Lockfile değişmedi. Temiz checkout logları `build/eng13-clean-{pub,codegen,format,analyze,tests,tokens}.log` içinde. Aynı ürün kodunun mevcut Android build/cihaz sonuçları kullanıldı; gereksiz yeniden kurulum veya test tekrarı yapılmadı.
- `feature/eng-13` push edildi, [PR #61](https://github.com/cerentolunay/gallery-cleaner/pull/61) main'e açıldı: Closes #14, teknik gerekçe, gerçek testler, sınırlar ve rollback hazır. Bu takip yalnız üç teslim belgesidir; ürün/test kodunu değiştirmez. Kullanıcı PR istediği için PR ve #14 incelemeye açık bırakılır; merge/kapanış yapılmaz. CI workflow henüz yok (ENG-29), CI PASS/insan ikinci geliştirici onayı iddia edilmez. Sonraki ENG-14'e bu turda geçilmedi.


### ENG-14 oturum uygulaması ve Android kabulü · 10 Aralık 2026

- Dal `feature/eng-14`, bağımlı taban `feature/eng-13` / `491d5005f8ae25de8b0f973c3c19693b0b30d1c1`. ENG-13 PR #61 açık; bu teslim main'e merge değildir. [Uygulama sözleşmesi](cleaning-sessions.md) ve [doğrulama kapsamı/komutları](eng14-validation.md).
- Flutter **3.44.0 / Dart3.12.0**. `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs` ve `flutter gen-l10n` **exit0**. Pinned build_runner bu eski flag'in yok sayıldığını bildirdi; temiz checkout komutu flag olmadan kullanılır. Ürün frozen v1, AppDatabase/BootstrapDatabase generated içerikleri ve pubspec.lock tabanla aynı. Yeni staging schema/connection ayrı dosyadır.
- İlk analiz **FAIL**: 10 stil uyarısı; yeni integration dosyası eklendikten sonra 2 ek braces uyarısı. Düzeltilmiş `flutter analyze --no-pub`: **No issues found / exit0 / 3,2 saniye**. Format teslim kontrolü bir değişen eski filtre testi beklentisinin biçimini yakaladı; dosya formatlandı. Son değişiklik yapmayan kontrol temiz checkout'ta yinelenir.
- İlk focused koşuda DB/controller **76 PASS**, 50k fixture yaklaşık4s; widget koşusu beklemede kaldığı için durduruldu, bu koşu tam PASS sayılmadı. Widget testindeki kontrol edilen Future ve ProviderContainer testin fakeAsync alanının dışında oluşturulmuştu; kurulum test gövdesine taşındı. İlk widget koşuları **6 FAIL**, ardından **3 FAIL**: yanlış sabit TR etiketleri mevcut ARB'ye uyarlandı; semantics handle test bitmeden finally ile kapatıldı. Gerçek ürün açığı da düzeltildi: ekran kaldırılınca iptal yalnız provider autoDispose zamanını bekliyordu, FilterScreen.dispose artık hazırlığa anında iptal gönderir. Assertion kaldırılmadı.
- Tam regresyonda **368 PASS / 1 FAIL**: eski ENG-10 testi kaldırılan “Photo review will be available...” metnini bekliyordu. Yeni gerçek Devam aksiyonunu doğrulayacak şekilde güncellendi. Ardından `flutter test --no-pub --reporter=expanded` **369/369 PASS / yaklaşık14s**. Son eklenen review→home regresyonu dahil router paketi ayrıca **47/47 PASS / 7,5s**. Final toplamı temiz checkout kaydında verilir. Token kontrolü `dart run tools/generate_design_tokens.dart --check` **exit0**.
- `flutter build apk --debug --no-pub --target integration_test/android_session_snapshot_test.dart` **PASS / 53,2s**, normal `--target lib/main.dart` **PASS / 24,3s**. Mevcut photo_manager KGP gelecek uyumluluk uyarısı sürüyor; paket/native/Gradle sürümü değiştirilmedi.
- Fiziksel **Samsung SM-A336E / Android16 / API36**. Journal pending=false/status=success ön kontrolünden sonra `adb install -r` ile test APK **Success**. Galeri izni/kişisel fotoğraf/native taşıma çağrısı yok. `flutter drive --no-pub --driver=test_driver/eng14_session_driver.dart --target=integration_test/android_session_snapshot_test.dart --use-existing-app=PRIVATE_OWN_VM_URL --keep-app-running -d DEVICE_ID` **exit0 / All tests passed / 14,7s / 1 integration PASS**.
- Aggregate `build/eng14-device-response.json`: syntheticOnly, paged, deduplicated, stableOrder, cancelledWithoutCommit, stagingCleanup, lifecycle, reopened, foreignKeys, fixtureCleaned **true**, snapshotItems=123. Kaynak sayfalarındaki örtüşmeler tekilleştirildi; kayıt sırası/cursor ve pause/review/resume/returnToActive close/reopen sonrası korundu. İptalde ürün kaydı oluşmadı; fixture satırları yalnız kendi kimlikleriyle temizlendi.
- Native journal ve önceki bootstrap DB/sidecar parmak izleri aynı. Teste ait forward kaldırıldı, geçici USB awake ayarı eski değerine döndü. Normal APK `adb install -r` ile **Success**, uninstall/clear yok. İlk anlık launch kontrolü false nedeniyle cihaz harness'i genel **exit1** verdi; integration sonucu PASS kaldı. Ayrı `adb shell am start -W -S -n PACKAGE/.MainActivity` **Status:ok / exit0**, ardından süreç iki saniye sonra da canlı ve journal aynı: normal uygulama geri yüklendi. Own-window görsel/UI metni ayrıca doğrulanmadı; bu kontrol native cihaz testine ek başarı olarak yazılmadı. VM URL'si logdan redakte edildi.
- TR/EN, 320×640/%200 metin, reduced motion ve iptal semantiği widget testleriyle; startup gerçek composition ile iki DB opener çağrısı **0**. TalkBack/VoiceOver, gerçek50k cihaz benchmark, process-death kurtarma ve backup transport **NOT RUN**. iOS **BLOCKED** (Mac/Xcode yok); Home#49/swipeENG-15/startuprecoveryENG-23 kapsam dışında. GitHub CI workflow'u henüz yok (ENG-29); CI veya insan reviewer onayı iddia edilmez.


### ENG-14 temiz checkout ve PR teslimi · 10 Aralık 2026

- Kaynak commit **`96034a6f1fbec4ea6ddece952a974b658e0d8d58`**, ayrı detached `eng-14-verification` worktree. `flutter pub get` **exit0 / 3,3s**; `dart run build_runner build` **exit0 / 48,2s**; `flutter gen-l10n` **exit0**; format **133 dosya / 0 değişiklik / exit0**; analyze **No issues found / 4,3s / exit0**.
- `flutter test --no-pub --reporter=expanded` **370/370 PASS**; suite yaklaşık15s, komut31,6s. `dart run tools/generate_design_tokens.dart --check` **exit0**. Üç DB generated dosyası ve lockfile'ın yeniden üretilmiş Git blob'ları HEAD ile aynı. Sadece bu eşit generated dosyaların LF/CRLF stat bilgisi refresh edildi; son staged/unstaged diff ve `git status --short` temiz. Loglar verification worktree `build/eng14-clean/` altında.
- [PR #62](https://github.com/cerentolunay/gallery-cleaner/pull/62) açıldı; base `feature/eng-13`, parent PR #61 hâlâ açık. GitHub karşılaştırması mergeable=true; bu merge yetkisi veya bağımlılığın tamamlandığı anlamına gelmez. Önce #61 main'e girmeli, ardından #62 main'e retarget/diff kontrolü gerekir. Issue #15 **IN REVIEW**, açık bırakıldı. İnsan reviewer, CI, native iOS veya tamamlanmamış Home/swipe kabulü iddia edilmez.
- Bu teslim takip commit'i yalnız changelog/roadmap/kanıt belgesidir; test edilen ürün/test kaynakları değişmedi. Normal uygulama telefona geri kurulu; ayrı normal UI görsel incelemesi yapılmadı. ENG-15'e kendiliğinden geçilmedi.

## Android filtre/limited kabulü ve UX temizliği · 9–11 Aralık 2026

- 9 Aralık / main 25f0203: yedi portrait + yedi gerçek sistem font 2.0/landscape + bir native limited tek-fixture koşusu, toplam 15/15 PASS. Host 222/222 PASS. Normal route/native repository, yerel gün/ay, boş gelecek aralığı, temizleme/iptal, gerçek görüntüler ve TR/EN açık/koyu doğrulandı. Native test kaydı kullanım sınırında yarıda kaldığı için bu sonuçlar önceki oturumda push edilmemişti; loglar korunmuştu.
- Kullanıcı gerçek sistem reddi, limited tek fotoğraf seçimi ve üretim Settings→Permission→Manage yolu ile 1→5 genişletmeyi yaptı. READ_MEDIA_IMAGES=false/VISUAL_USER_SELECTED=true ve normal uygulamada beş sonuç aynı süreçte doğrulandı. Gerçek Home/resume aynı süreçte eski filtre önizlemesini temizledi. Kullanıcı uygulama ayarlarından İzin verme seçince iki izin false ve güvenli permission ekranı görüldü. Son beş-fixture limited tercihi kullanıcı tarafından geri verildi; 11 Aralıkta yeni native koşu bu erişimi de tekrar doğruladı.
- Kullanıcının açık kaldırma yetkisiyle dokuz tamamlanmış UX worktree ve yerel dal kaldırıldı. Tüm HEAD'lerin main atası olduğu ve güncel dosyaların main'de bulunduğu doğrulandı. Kirli/untracked 122 yerel taslak önce ZIP'e alındı; her arşiv girdisi SHA-256 ile kontrol edildi. İlk ZIP assembly ve Windows uzun yol helper sorunları düzeltildi; doğrulama olmadan dosya silinmedi. Arşiv yerelde tutuldu, repository'ye eklenmedi. UX-01–09 #38–46 zaten CLOSED; author cerentolunay ve assignee boş olduğu 11 Aralıkta tekrar doğrulandı.
- 11 Aralıkta origin/main f06ae856c420c1796e7f3fa2cbe420ec89f5e76b (ENG-11/12) test dalına ff alındı. ENG-13/14 açık PR'larına dokunulmadı. Kilitli pub get PASS; flutter analyze --no-pub No issues found; flutter test test --no-pub --reporter expanded 265/265 PASS / 18 saniye / exit0. Yeni source için eski 222 sayısı kullanılmadı.
- flutter test integration_test/android_filter_test.dart -d DEVICE_ID --no-uninstall --dart-define=EXPECT_LIMITED=true --dart-define=EXPECT_LARGE_TEXT=true --dart-define=EXPECT_LANDSCAPE=true --reporter expanded: Galaxy Tab S9 FE+ SM-X610 / Android16 API36, güncel kaynakta 7/7 PASS / 52 saniye / exit0. Yön ve gerçek textScaler assertion ile kontrol edildi. İlk build 312,2 saniye: Android SDK Platform35 yeni bağımlılık için kuruldu, lisans önceden kabul edilmişti. Java native-access, SDK XML3/4 ve photo_manager KGP uyarıları mevcut; başarısız build olarak sunulmadı.
- Test yalnız tek eşsiz sentetik fixture albümünün fotoğraf/thumbnail'larını okur; albüm yoksa veya beklenti uyuşmazsa durur, tüm galeriye fallback yoktur. Fotoğraf kimliği/yolu, gerçek kişisel medya ve çöp kutusu dökümü loglanmadı. Runtime ürün/native/DB/paket kodu değiştirilmedi; yeni dosya tekrarlanabilir device testidir. İlk test derlemesindeki generic Success<AssetPage> ve flow-control lint düzenlendi; son analiz/native koşu temizdir.
- Kurulum --no-uninstall/install -r ile ve journal pending=false/status=success doğrulamasıyla yapıldı. Native trash tekrar gönderilmedi, veri/journal sıfırlanmadı. Finally font_scale1.0, rotation0/accelerometer0, stay_on_while_plugged_in0 başlangıç değerlerini geri aldı. TalkBack kullanıcının isteğiyle kapalı; iOS/VoiceOver/katılımcılı ve tüm MVP son UI matrisi NOT RUN.
- Android filtre checkpoint'i tamamlandı; #11 zaten CLOSED kalır. #50 tüm ürünün final UI kabulü, #9 iOS adaptör/native kapsamı nedeniyle OPEN kalır. Bu testler henüz uygulanmamış Home/oturum/swipe/review/result/history özelliklerini veya ENG-11'in büyük galeri performansını tamamlanmış saymaz. Ayrıntılar docs/android-filter-acceptance.md ve docs/design/implementation-review.md içindedir.
Son normal uygulama doğrulaması (11 Aralık): main.dart debug APK 29,5 saniyede exit0 derlendi ve journal doğrulaması sonrası install -r ile kuruldu. Normal Türkçe UI'da yalnız fixture albümü seçilip beş sonuç görüldü. Gerçek Android Home→uygulama dönüşü aynı process içinde eski önizlemeyi kaldırdı ve güvenli Home'a döndü. Son değerler: stay_on_while_plugged_in=0, font_scale=1.0, accelerometer_rotation=0, user_rotation=0. Native journal ve kullanıcı limited tercihi korundu. Tablet için gereken bu tur işlemler tamamlandı.

## ENG-13/14 güncel main entegrasyonu · 11 Aralık 2026

- Kullanıcının kalan tamamlanmış işleri push/merge etme yetkisiyle PR #61 ve #62 incelendi. Entegrasyon dalı, ENG-14 başı bc554cb26c9e929dc11f4d35e3d073c39e5cdbad ile main 59afb3631aec69583491dc72f7f736d4e62d3039 birleşimidir; ENG-13 başı 491d5005f8ae25de8b0f973c3c19693b0b30d1c1 atadır. Yalnız test-evidence.md ekleme çakışması vardı; iki tarafın kanıtları korunarak çözüldü. Ürün kaynaklarında çakışma veya elle uyarlama gerekmedi.
- Snapshot staging/atomic publish, iptal/commit yarışı, permission fence, revision kontrollü lifecycle, migration veri koruması ve lazy DB composition incelendi; açık blocker bulunmadı. Bu kod incelemesi bağımsız insan reviewer onayı olarak gösterilmez.
- Kilitli pub get PASS; build_runner 65 saniye/PASS; gen-l10n PASS. Format 134 dosya/0 değişiklik; analyze No issues found/36 saniye; flutter test test --no-pub --reporter expanded 370/370 PASS/24 saniye. Token kontrolü exit0. Yeniden üretilen üç Drift dosyasında yalnız LF/CRLF stat yenilemesi vardı; içerik ve lockfile farkı yok. git diff --check PASS.
- Birleşik normal Android debug APK PASS, Gradle 80,2 saniye. Bilinen photo_manager KGP ve Java native-access uyarıları sürer. Yerel loglar integration-{pub-get,codegen,analyze,tests,apk}.log (ignore). Bu tur cihaz kurulumu/galeri/çöp kutusu işlemi yapılmadı; yukarıdaki aynı kaynak için ENG-13 ve ENG-14 sentetik fiziksel Android kabul kanıtları geçerlidir.
- Ayrı PR başları korunur; ENG-14 PR tabanı main'e alınır ve birleşik teslim merge commit ile sunulur. Merge sonrası #14/#15 kapanır. iOS BLOCKED; TalkBack/VoiceOver, gerçek büyük galeri performansı, backup transport ve process-death kurtarma NOT RUN kalır. Swipe/karar/recovery/soğuk açılış oturum keşfi bu teslimin kapsamı değildir.
## UI-03 Home, gerçek oturum kartı ve devam akışı · 11 Aralık 2026

- Kullanıcının “kalan görevlerden devam” talebiyle önce PR #64 main'e merge edildi (90259f3); özgün #61/#62 de MERGED, #14/#15 CLOSED doğrulandı. Güncel temiz main'den ayrı feature/ui-03 dalı açıldı. Tasarım spec 0.8/token 0.2, HOM/HOM-RESUME; kapsam ve frame/port eşlemesi docs/design/ui-03.md.
- Üretim Home artık yer tutucu değildir: filtreye tek giriş, gerçek SessionController.position kartı, active/paused/review, salt okunur pending/result, limited/permission-lost, yükleme/hata/açık retry, geçmiş/ayarlar route'ları. Yeni süreç içi kayıt yalnız ID referansıdır; ikinci oturum modeli veya sentetik üretim sayacı yok. Bilinmeyen cursor tahmin edilmez. Galeri sayımı yapılmadan “galeride sıfır fotoğraf” denmez; fotoğrafsız filtre FIL-EMPTY'de kalır. Cold-start discovery ENG-23, recovery discovery ENG-21, kalıcı onboarding/ayar ENG-25 açık.
- Başarılı snapshot commit ve route pause kartı yeniler; aynı ID tekrar pause olduğunda yeni DB okuması vardır. Çift start/resume ve permission/referans/route değişimi sonrası geç resume engellenir. UI SQL/native çağırmaz; karar/native trash veya kalıcı silme eklenmedi.
- İlk mevcut test koşusu 51 PASS/4 FAIL: eski resume testleri yalnız launch ID'si veriyor, DB fixture'ı vermiyordu. Yeni gerçek kart missing kaydı doğru biçimde kapattığından testlere açık paused session fixture'ı eklendi; güvenlik assertion'ları kaldırılmadı. Yeni Home ilk koşusu 67 PASS/5 FAIL: görünür yükleme metni eklendi, kaydırma sonrası layout pump düzeltildi; ikinci koşuda 71 PASS/4 FAIL yalnız SemanticsHandle'ın test bitmeden dispose edilmemesiydi, yaşam döngüsü düzeltildi. İlk analizde unused/deprecated/brace uyarıları ve native testte nullable-volume/Drift matcher import çakışması düzeltildi; bu aşamalar gizlenmedi.
- Son host kaynak: flutter analyze --no-pub **No issues found/5,6 saniye**; flutter test test --no-pub --reporter expanded **397/397 PASS/23 saniye**. Taban370 +27 yeni anlamlı test; gerçek in-memory SQLite oluştur→route pause→Home→resume, eski async yanıt, izin kaybı, kimlik uyuşmazlığı, read-only, TR/EN × açık/koyu × 320px/%200/reduced motion, semantik eylem ve çift giriş. Native hedef eklendikten sonra son analiz **No issues found/5,0 saniye**; ürün/host test kodu değişmedi. Loglar ui03-{regression,home-tests,home-tests-2,analyze-clean,full-tests,device-analyze-clean}.log (ignore).
- Son gen-l10n PASS; format **140 dosya/0 değişiklik**; token kontrolü exit0. Yeni paket/override/native/Drift schema değişikliği yok. Mevcut kilitli bağımlılıklar kullanıldı; l10n-key-map yeni ARB mesajlarını kapsar. Tam host koşusu kaynak üretiminden sonra yapılmıştı; sonraki aynı üretim içerik değişikliği yapmadı.
- Fiziksel **Galaxy Tab S9 FE+ SM-X610 / Android16 API36**: mevcut limited beş sentetik ENG-05 fixture izni, öncesinde journal pending=false/status=success. `flutter test integration_test/android_home_test.dart -d DEVICE_ID --no-uninstall --dart-define=EXPECT_LIMITED=true --dart-define=EXPECT_LARGE_TEXT=true --dart-define=EXPECT_LANDSCAPE=true --reporter expanded` **2/2 PASS/16 saniye/exit0**, APK build28,3 saniye/install7,2 saniye. EN/açık ve TR/koyu gerçek sistem font2.0/yatay ölçümler assertion ile doğrulandı. Üretim route/controller/native gallery ve disk SQLite üzerinden fixture filtre→snapshot commit→pause→Home kartı→resume→pause geçti; gerçek count5/ordinal1 ve DB paused durum/position kontrol edildi.
- Test yalnız tek eşsiz fixture albümünü sorgular; tüm fotoğraflara fallback, kişisel medya, kimlik/yol/native hata logu yok. Oluşturduğu session/item satırları ve yalnız test öncesi var olmayan fixture parent'ları transaction ile temizlendi; önceden var olan parent'lar/başka oturumlar korunur. FK kontrolü temiz; decision_event/trash_operation test oturumu için0. Native trash isteği yok. Journal tam içerik hash'i test sonrası eşit; XML/URI yazdırılmadı. Font1.0, rotation0/accelerometer0, USB awake0 başlangıç değerlerine finally ile döndü ve eşitlik doğrulandı.
- iOS build/native/VoiceOver **BLOCKED** (Mac/Xcode yok); TalkBack kullanıcı tercihiyle kapalı, donanım klavyesi, katılımcılı UX, 50k performans ve süreç öldürme/kurtarma **NOT RUN**. UI-04/#50 ve parent#37 kapanmaz; SWP/REV/RES/HIS nihai ürün ekranları veya tam MVP/release kabulü iddia edilmez. Yerel analiz/test başarısı GitHub CI veya bağımsız insan reviewer onayı değildir.
- Normal lib/main.dart debug APK **PASS/Gradle30,8 saniye**, journal hash eşitliği kontrolünden sonra **adb install -r Success** ile geri kuruldu. Türkçe normal uygulamada welcome→Home geçişi ve limited kapsam etiketi/Yeni oturum/Geçmiş/Ayarlar elle doğrulandı; yalnız app foreground helper ile ekran görüntüsü yerelde incelendi (build/ui03-home-normal.png, ignore). Sayaç/oturum uydurulmadı; sistem fotoğraf seçimi veya native taşıma açılmadı. Son ekran ayarları tekrar başlangıçla eşit.

### UI-03 bağımsız temiz checkout ve teslim · 11 Aralık 2026

- Uygulama commit'i 91e7344, geçici detached worktree: kilitli pub get PASS; build_runner51 saniye/PASS; gen-l10n PASS; format140 dosya/0 değişiklik; analyze No issues found/5,0 saniye; tam host397/397 PASS/25 saniye; token exit0. Lockfile, generated/l10n ve ürün kaynak içerik farkı yok; üç Drift dosyasının yalnız LF/CRLF stat farkı index refresh ile temizlendi. Staged/unstaged diff ve son status boş.
- Bağımsız loglar build/ui03-clean-{pub,codegen,l10n,format,analyze,tests,tokens}.log içine korundu. Temizliği doğrulanan geçici verification worktree kaldırıldı; kullanıcının başka worktree'leri değiştirilmedi. Bu son takip yalnız teslim belgesidir; test edilen ürün/host/native hedef kodu değişmedi.
- Normal uygulama açılışı sonrasında journal hash'i tekrar aynı ve pending=false. Tablet normal Türkçe Home'da; mevcut limited erişim ve başlangıç ayarları korundu. Ayrı bir native onay/çöp kutusu işlemi yapılmadı.
- UI-03 main PR'ı Closes #49 ile teslim edilir. PM'nin mevcut commit/push/merge yetkisi kullanılır; bağımsız insan review veya GitHub CI PASS iddiası yoktur. #37/#50 ve iOS/ENG-23 sınırları açık kalır.
## ENG-15 · Gerçek fotoğraf ekranı ve özel kaydırma · 11 Aralık 2026

- Kullanıcı sıralı hedef listesini kabul edip ENG-15/#16'ya başlamayı istedi. Güncel main271a768/UI-03 PR#65 tabanından ayrı feature/eng-15 worktree açıldı; başka çalışma ağacı değiştirilmedi. Issue, AGENTS, README, teknik tasarım, ADR004/005, spec0.8/token0.2 ve kurulu SDK kaynakları incelendi. Resmî GestureDetector/AnimationController/Image.memory kaynakları docs/design/eng-15-swipe.md içinde.
- SwipeScreen gerçek SessionPosition ve güncel gallery.resolve metadata'sını okur; snapshot'taki eski favori yerine güncel true/null koruması uygulanır. Yalnız boyutlu thumbnail, contain fit, gerçek ordinal+1/toplam, loading/error/missing/limited/permission-lost/read-only durumları var. Permission/library epoch eski frame'i kaldırır; recovery durumunda fotoğraf içeriği okunmaz. Fotoğraf kimliği/album native ID/yol ekranda veya logda yok.
- PhotoCard özel yatay GestureDetector/Stack/Transform/AnimationController kullanır. %25 veya aynı yönde %10+800 logical px/s token eşiği, yatay baskınlık,160ms snap-back/180ms kabul, reduced motion0ms. Buton/custom semantic action/klavye aynı callback yolunu kullanır. Animasyon bitmeden callback yok; pending sırasında ikinci giriş yok. Başarılı aynı identity yeni fotoğraf gelene kadar kilitli; başarısız callback aynı kartı geri getirir. Üç ayrı fotoğraf arka arkaya sola kaydırılabilirliği fake owner ile doğrulandı.
- Kapsam ENG-15 sunumudur: üretimde onDecision=null, gerçek karar kaydı/ilerleme yok ve kararların kullanılamadığı açık. Fake callback yalnız testte; karar motoru ENG-16, Undo ENG-17, review ENG-18. Undo/review yerleri kapalı; sahte başarı, sahte skip veya native taşıma yok. Cold-start discovery ENG-23 olarak kalır. Tam MVP/UI-04/#50 ve parent#37 tamamlanmış sayılmaz.
- İlk analizde CustomSemanticsAction importu ve brace/unnecessary/deprecated SDK uyarıları düzeltildi. İlk 20 kart testi PASS; klavye testi sonrasında gerçek focus+Enter aktivasyonu assertion'ıyla güçlendirildi ve son tam koşuda PASS. Semantics dispatch, deprecated pipelineOwner yerine node.owner API'sine taşındı. İlk özellik koşusu39 PASS/1 FAIL: eski Home testi kısa stub'a göre aşağıdaki Return to home'u doğrudan arıyordu. AppBar Back kontrolüne ve sabit100ms beklemek yerine bounded gerçek SQLite/UI tamamlanmasına uyarlandı. Assertion/kapsam kaldırılmadı; aynı gerçek create→pause→Home→resume korunur. Snapshot-only test galerisi varsayılan okumayı hâlâ reddeder; yalnız Home fixture'ı yeni fotoğraf okumasına açıkça izin verir.
- İncelemede decode hatalı bytes cache'deyken salt provider invalidation'ın aynı bytes'ı döndürebildiği bulundu. ThumbnailLoader.evictCached yalnız istenen tamamlanmış encoded girdiyi düşürür, byte bütçesini ve Flutter decoded eviction callback'ini günceller; pending single-flight/diğer cache korunur. SWP explicit retry önce bu girdiyi kaldırır, sonra yeniden okur; iki regresyon testi bozuk→sağlam görüntü ve diğer cache girdisinin korunduğunu doğrular. İlk retry analizindeki son brace lint'i de giderildi.
- Son `flutter analyze --no-pub` **No issues found/5,1 saniye**; `flutter test test --no-pub --reporter expanded` **438/438 PASS/23 saniye**. UI-03 taban397 +41 yeni test:21 PhotoCard/gesture/keyboard/custom semantics/single-flight/race/reduced motion,19 fotoğraf ekranı/permission/favorite/preview/safe retry/TR-EN-tema-küçük ekran,1 cache eviction. Önceki ara tam436/436 koşusu retry düzeltmesinden öncedir; son sayı438'dir. Loglar eng15-{analyze-first,analyze-tests,analyze-tests-2,analyze-final,analyze-clean,card-tests,feature-tests,full-tests,full-tests-final}.log (ignore).
- İlk fiziksel koşu **1 PASS/2 FAIL**: iki gerçek akış Welcome Continue/Devam'ı font2.0/yatay görünümde lazy listede build edilmeden aradı; snapshot/çöp kutusu aşamasına ulaşmadı. Üç renkli kart gesture testi PASS idi. Ortak fixture helper Welcome ve Home start'ı mevcut reveal/scroll yordamıyla görünür yapacak şekilde düzeltildi; filtre veya kabul assertion'ı kaldırılmadı. İlk log eng15-device.log korunur.
- Son `flutter test integration_test/android_swipe_test.dart -d DEVICE_ID --no-uninstall --dart-define=EXPECT_LIMITED=true --dart-define=EXPECT_LARGE_TEXT=true --dart-define=EXPECT_LANDSCAPE=true --reporter expanded` **3/3 PASS/26 saniye/exit0**. **Galaxy Tab S9 FE+ SM-X610 / Android16 API36**, mevcut limited beş sentetik ENG-05 fotoğrafı, gerçek sistem font2.0/yatay. Build25,4 saniye/install5,2 saniye. EN/açık ve TR/koyu: gerçek native gallery/disk SQLite snapshot→SWP fotoğrafı/progress/contain/callback-null→pause→Home→resume→pause. Üçüncü test yalnız kırmızı/yeşil/mavi PNG'li test harness'ında üç ardışık sol karar, korunan sol snap-back ve Tut callback'ini doğrular; bunlar üretim kararı değildir. Native trash çağrısı0, test session'larında decision_event/trash_operation0; fixture cleanup ve FK kontrolü PASS.
- Format **148 dosya/0 değişiklik**, gen-l10n ve token kontrolü PASS. Kilitli pub get PASS; yeni paket/lockfile/native/Drift schema değişikliği yok. photo_manager KGP ve Java native-access build uyarıları sürer. Üretim native kalıcı silme/çöp kutusuna taşıma değiştirilmedi. Testlerde yalnız fixture metadata/görsel ve kendi DB kayıtları kullanıldı; önce var olan parent/başka oturumlar korunur. Journal karşılaştırması yalnız hash/bool ile yapılır, XML/URI yazdırılmaz. Ayarlar finally ile başlangıca döner; normal APK ve son eşitlik doğrulaması aşağıda kaydedilir.
- TalkBack kullanıcı tercihiyle kapalı; host semantik testi sesli okuma kabulü değildir. Gerçek donanım klavyesi/VoiceOver/iOS build-native cihaz kabulü, süreç öldürme/kurtarma, uzun oturum/50k performans ve zoom bu teslimde NOT RUN/BLOCKED veya sonraki kapsamdır. Windows'ta Mac/Xcode yok; iOS kapısı açık kalır. GitHub CI veya bağımsız insan review sonucu iddia edilmez; mevcut PM commit/push/merge yetkisiyle teslim edilir. Rollback kodu geri alır, kullanıcı DB veya medya silmez.
### ENG-15 normal APK geri yükleme · 11 Aralık 2026

Normal lib/main.dart debug build PASS/Gradle30,7 saniye; journal hash'i aynıyken
adb install -r Success ile geri kuruldu. Türkçe welcome→Home elle doğrulandı.
Testteki fotoğraf/karar harness'ı normal pakette açılmaz. Kullanıcı limited erişimi
ve özel DB/journal korunur. Font1.0, user_rotation0, accelerometer_rotation0,
stay_on_while_plugged_in0 başlangıçla eşit doğrulandı. Native taşıma yapılmadı.
Son kaynak incelemesinde global Home resume hatasının yeni fotoğraf ekranında
pause hatası olarak gösterilebildiği görüldü. SWP yalnız kendi pauseFailed
mesajını gösterir; eski resumeFailed taşınmaz. Bir regresyon widget testi eklendi.
Önceki438 tam test/3 native sonuçları bu küçük hata sunumu düzeltmesinden önceki
kaynağa aittir; final temiz checkout sonucu aşağıda ayrıca kaydedilir. Native
fotoğraf/gesture/DB davranışı ve paket/şema değişmedi.
### ENG-15 final temiz checkout · 11 Aralık 2026

- ce8cbfa bağımsız detached checkout: kilitli pub get PASS, build_runner55 saniye, gen-l10n/format148-0/analyze4,8 saniye/438 test28 saniye/token exit0 PASS; lockfile/generated içerik farkı yok. Üç generated dosyanın yalnız LF/CRLF stat farkı refresh edildi; temiz status doğrulandı.
- Son hata sunumu commit'i **eb318d7** aynı temiz checkout'a alındı. Manifest/lockfile değişmedi. Yeniden codegen16 saniye, gen-l10n PASS, format148 dosya/0 değişiklik, analyze **No issues found/5,1 saniye**, tam host **439/439 PASS/24 saniye**, token exit0. Generated/ürün/lockfile diff'i ve status boş. Taban397 +42 test:21 kart,20 ekran,1 cache. Önceki438 sayısı tarihsel ara koşudur.
- Token komutu Dart'ın stderr'deki “Running build hooks...” bilgisini PowerShell NativeCommandError etiketiyle logladı; gerçek subprocess exit0 ve token check başarılıydı. Wrapper mesajı gizlenmedi, başarısız test olarak da sunulmadı. Loglar build/eng15-clean-*.log içine korundu; yalnız oluşturduğumuz temiz verification worktree kaldırıldı.
- 3/3 native kabul ce8cbfa ürün kodundadır. Son eb318d7 farkı yalnız eski resume hata mesajının SWP'de gösterilmemesi ve onun regresyon testidir; fotoğraf/gesture/DB/native/paket davranışı değişmediğinden native fixture koşusu tekrar edilmedi. Son kaynak normal APK ayrıca **PASS/Gradle14,8 saniye** derlendi ve journal eşitliği sonrası **install -r Success** ile tablette güncellendi. Veriler sıfırlanmadı, native taşıma yapılmadı.
- Son teslim takibi yalnız belge/roadmap güncellemesidir; test edilen ürün/host/native hedef kaynak değişmez. PR Closes #16 ile mevcut PM push/merge yetkisi kapsamında sunulur. ENG-16 ve UI-04/iOS sınırları açık kalır; GitHub CI veya bağımsız insan reviewer onayı iddia edilmez.

## ENG-16 · Atomik karar motoru · 11 Aralık 2026

- Kullanıcı sıradaki çalışmaya başlamayı istedi; ENG-16/#17 seçildi, kapsam/dosyalar/riskler bildirildi. Asıl repo temiz main'i yalnız fast-forward ile **f06ae85→927425f** güncellendi; ayrı `feature/eng-16` worktree açıldı. Yerel eski ENG-15 dalı korunur. Bu çalışma **commit öncesi**; base **927425f3431f4588dc45d39e6a7e4e2d2fb818af**. Commit/push/PR/issue kapatma veya ENG-17'ye geçiş yapılmadı.
- Test edilen Dart/ARB değişiklik manifesti `build/eng16/source-manifest.json`, SHA-256 **3073ed70d2e09195494870202d82e65aa4891ef2a2c29222e0eb4b46d177f7d8**. [Karar sözleşmesi](decision-engine.md) ve [PR taslağı](eng-16-delivery.md). Source manifest commit yerine geçmez; docs takipleri bu kod hash'ini değiştirmez.
- Event, session_item ve cursor/revision/son REVIEW geçişi tek transaction; her DB çağrısı await edilir. Favori bilgisi transaction öncesi fresh resolve ile doğrulanır. Permission revision/read scope fence'leri ve ACTIVE/current tuple/revision CAS korunur. Same event+payload receipt replay, farklı payload/revision eventConflict. Native trash/kalıcı silme portu yok. Unknown storage sonucu aynı command'la yalnız açık retry alır; otomatik tekrar yok.
- İlk analizlerde brace lint'leri (ilk koşuda6, sonraki ek testlerde1+1) ve bir unnecessary import **FAIL** verdi; düzeltildi. İlk odaklı paket **47/47 PASS**. Kayıp commit acknowledgement testi dahil repo paketi **21 PASS** iken ek UI akışları ilk denemede **2 FAIL**: lazy retry kontrolü henüz build edilmediği için bulunamadı. Ekranın sınırlı kontrolleri eager scroll içinde sunuldu; hata/uncertain sonucu live-region ile görünür kılındı. Assertion kaldırılmadı.
- İkinci UI paketi **22 PASS / 2 FAIL**: son Keep test adımı, sonraki thumbnail decode tamamlanmadan disabled butona basıyordu. Test helper, bounded gerçek decoded/actionable durumunu bekleyecek şekilde düzeltildi; event/cursor/karar assertion'ları korunur. Son üretim controller→ekran→SQLite TR/EN paketi **2/2 PASS**. Önceki ENG-15 permission denied→regrant regresyonu artık **PASS**; library-refresh kontrolü de PASS. Yalnız test callback'i verilen senaryolar üretim DB kaydı diye sunulmaz.
- Son `flutter analyze --no-pub`: **No issues found / exit0 / 3,7s komut (2,4s analyzer)**. `flutter test --no-pub --reporter=expanded`: **471/471 PASS / 20,0s komut / yaklaşık16s suite**. Taban439 +32: repo23, controller5, izin/galeri regresyonu2, gerçek UI→SQLite TR/EN2. `dart run tools/generate_design_tokens.dart --check` **exit0 / 2,9s**. Çalışma logları `build/eng16/` altında, önceki FAIL logları korunur.
- Ek testler: event tekrarında erişim artık yokken receipt, payload/revision collision, iki aynı/farklı ID concurrent çağrı, altı non-ACTIVE durum, fresh favorite true/null, tam platform-volume-native tuple, missing/revoked/late resolve, event sonrası item ve cursor yazı hatasında rollback, canonical parent'ın korunması, session update sonrasında izin fence'inde bütün rollback, commit olmuş fakat cevabı kaybolmuş event'in tek kalması, fiziksel fixture dosyasında close/reopen. Global tek yazım kilidi, belirsiz sonucun aynı command ile explicit retry'ı, exception privacy, izin kapısı ve eski başarılı position'ın tekrar yazılmaması da kapsanır.
- `flutter build apk --debug --no-pub --target integration_test/android_decision_test.dart` **exit0 / 62,7s**; normal `--target lib/main.dart` **exit0 / 23,8s**. Artifact'lar `build/artifacts/eng16-{decision,main}-debug.apk`. Mevcut photo_manager KGP uyarısı sürüyor; package/Gradle/native sürümü değiştirilmedi. `integration_test/android_home_test.dart` eski callback-null beklentisi, gerçek karar portunun bağlı olduğunu doğrulayacak şekilde güncellendi; o eski native hedef bu oturumda çalıştırılmadı.
- Fiziksel Android **NOT RUN**: bağlantı için kullanıcıya soru iletildi, preflight `adb devices` bağlı cihaz sayısı **0 / exit0**. Seri numarası yazdırılmadı. Kurulum/native test/normal APK restore bu oturumda yapılmadı. Hazır yeni hedef yalnız kendi cache temp DB dosyasını ve programatik renkli PNG kullanır; private ürün DB'sini ve galeriyi kullanmaz. Güvenli replace-install + normal restore harness'i build altında hazır, **NOT RUN**. Native journal/kişisel galeri hakkında bu oturumda yeni başarı iddia edilmez.
- iOS **BLOCKED**: Mac/Xcode yok. TalkBack/VoiceOver insan incelemesi, profil frame timing/uzun oturum, process-death recovery ve CI **NOT RUN**. Undo/review/startup keşfi sonraki ENG kapsamlarıdır. İnsan reviewer veya mağaza/yayın kabulü iddia edilmez.

### ENG-16 · Ayrı checkout'ta commit öncesi kaynak doğrulaması

- Temiz base `927425f` üzerinden ayrı detached `eng-16-verification` açıldı. Mevcut dalın değişen/eklenen dosyaları güvenli kök doğrulamasıyla kopyalandı; 21 Dart/ARB dosyasının normalize UTF-8 SHA-256 manifesti yukarıdaki hash ile eşleşti. Bu, yeni bir commit'in temiz Git checkout'ı değildir: **commit öncesi base + dosya manifesti snapshot doğrulamasıdır**. Kaynak ve verification ağaçlarında manifest farkı **0**; bu sınır gizlenmedi.
- CONTRIBUTING sırası: `flutter pub get` **exit0 / 2,8s**; `dart run build_runner build` **exit0 / 73,0s**; `flutter gen-l10n` **exit0 / 2,1s**; `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` **160 dosya / 0 değişiklik / exit0 / 1,6s**; `flutter analyze --no-pub` **No issues found / exit0 / 9,6s**; `flutter test --no-pub --reporter=expanded` **471/471 PASS / 48,0s komut / yaklaşık27s suite**; token check **exit0 / 3,0s**. Loglar verification `build/eng16-clean/` altında.
- AppDatabase/BootstrapDatabase/SnapshotStagingDatabase generated Git blob'ları, lockfile ve frozen v1 schema JSON'u base HEAD ile aynı. Yeni l10n çıktıları kaynak manifestiyle aynı. Kaynak çalışma ağacı `git diff --check` **exit0**. Dosyalar stage/commit edilmedi; sonrasında yalnız teslim/kanıt belgeleri güncellendi. Android test ve normal APK hazır; fiziksel test hâlâ **NOT RUN** (ADB0).

## ENG-17 · Kararları geri alma · 12 Aralık 2026

- Kullanıcı sıradaki geliştirmeyi istedi ve Android cihaz bağlantısı olmadığından cihaz testini erteledi. ENG-17/#18 seçildi. Ayrı `feature/eng-17` worktree tabanı **927425f3431f4588dc45d39e6a7e4e2d2fb818af**. Önceki ENG-16'nın commit öncesi 32 dosyalık snapshot'ı kopyalandı; özgün ENG-16 ağacı SHA-256 karşılaştırmasıyla değişmeden korundu. Commit/push/PR/merge/issue kapatma yapılmadı; ENG-18'e geçilmedi.
- Test edilen 33 Dart/ARB değişikliğinin normalize UTF-8 manifesti `build/eng17/source-manifest.json`, SHA-256 **51b36f094fdafef139bd1c88adb32ca2c483028188edebca69c14f6ab4c4850d**. [Sözleşme](undo-decisions.md), [yerel teslim/PR taslağı](eng-17-delivery.md). Belgeler manifest dışında. ENG-16 henüz commit olmadığı için bu **base + manifest kaynak snapshot'ı doğrulamasıdır**; yeni commit'in temiz Git checkout'ı diye sunulmaz.
- LIFO en son telafi edilmemiş normal event hedeflenir; telafi event'i tekrar hedeflenmez. Inverse event + item kararı + cursor/revision tek transaction. REVIEW→ACTIVE, PAUSED korunur. Same ID/payload receipt replay; stale revision ve farklı payload conflict. Native işlem geçmişinde ve global bitmemiş işlemde kapalıdır. Normal undo native API çağırmaz; önceki CANDIDATE geri yükleniyorsa güncel favori koruması uygulanır.
- Karar ve undo aynı application lock'u paylaşır. Pending işlem izin ret/tekrar izin ile açılmaz. Belirsiz storage sonucu aynı command'ı tutar; yalnız açık retry vardır. Ekran ve review rotası receipt sonrası güncellenir; stale izin yanıtı navigasyon yapmaz. Tam aday inceleme akışı ENG-18, süreç yeniden açılışında kurtarma ENG-23 olarak kalır.
- İlk iki analiz denemesi brace lint'leri nedeniyle **FAIL** verdi; kapsamı değiştirmeden düzeltildi. Sonraki analiz temizdi. Repository/gerçek ekran odaklı paket **24 PASS**, controller/widget **15 PASS**, ek router ve güncellenmiş TR/EN ekran paketi **4 PASS**. Bunlar örtüşen koşulardır; toplam olarak toplanmaz. Test assertion'ı kaldırılmadı.
- Nihai CONTRIBUTING kontrolü ayrı detached `eng-17-verification` üzerinde aynı kaynak manifestiyle çalıştı. Flutter **3.44.0**, Dart **3.12.0**, Windows host. Gerçek komutlar:

| Komut | Sonuç | Komut süresi |
|---|---|---|
| `flutter pub get` | PASS / exit0 | 7,6 s |
| `dart run build_runner build` | PASS / exit0 | 101,6 s |
| `flutter gen-l10n` | PASS / exit0 | 3,5 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / 170 dosya, 0 değişiklik / exit0 | 3,2 s |
| `flutter analyze --no-pub` | No issues found / exit0 | 52,3 s (analyzer 47,1 s) |
| `flutter test --no-pub --reporter=expanded` | **512/512 PASS / exit0** | 80,5 s (suite yaklaşık 44 s) |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit0 | 6,3 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` | PASS / exit0 | 165,4 s (Gradle 160,3 s) |

- ENG-16 snapshot'ının 471 testine **41** yeni test eklendi: repository22, controller6, UndoAction9, TR/EN gerçek SQLite ekran2, router2. İlk kart, çoklu undo/redo, review, paused, replay, payload collision, concurrency, native kapıları, missing asset, eski karar/favori, iki yazı aşamasında rollback, son commit fence iptali, gerçek kayıp commit acknowledgement, file close/reopen, explicit retry, ortak kilit, izin regrant, receipt mismatch ve özel hata içeriğinin gizlenmesi kapsanır. TR/EN açık-koyu 320px/%200 ve semantik kontrolleri de PASS.
- TR/EN gerçek üretim controller→ekran→SQLite senaryosunda önce son kart REVIEW durumuna geldi; undo yazımına sentetik DB hatası verildiğinde event/cursor değişmedi. Açık retry sonrası son fotoğraf/thumbnail geri geldi; ikinci undo önceki karta döndü. Üç özgün event korundu, iki telafi eklendi. Router testi pending geri tuşunu ve izin kaybında fotoğrafa geçilmemesini doğruladı. Yalnız sentetik metadata/görsel kullanıldı.
- Codegen/l10n sonrası kaynak manifest farkı **0**; lockfile, üç DB generated dosyası ve frozen şema dosyaları base ile normalize içerik olarak aynı (**6 korunan dosya**). Paket, DB schema/migration ve native kod değişmedi. `git diff --check` **exit0**. Loglar kaynak `build/eng17/` ve verification `build/eng17-clean/` altındadır.
- Fiziksel Android **NOT RUN**: kullanıcı açıkça sonraya bıraktı; ADB/kurulum/cihaz ayarı/galeri veya sistem taşıma işlemi yapılmadı. iOS **BLOCKED**: Mac/Xcode yok. TalkBack/VoiceOver insan incelemesi, profil/uzun oturum, process-death recovery ve CI **NOT RUN**. Host testleri cihaz kabulü yerine geçmez. Issue tamamlandı veya yayınlanabilir olarak işaretlenmedi.
- Normal APK `build/artifacts/eng17-main-debug.apk` içine alındı; bu derleme doğrulamasıdır, cihaz testi değildir. Mevcut photo_manager KGP uyarısı logda korunur. Son kaynak/verification manifest farkı **0**, özgün ENG-16 dosyalarının 32/32 hash'i değişmedi. Sonrasında yalnız teslim belgeleri güncellendi.

## ENG-18 · Aday inceleme · 12 Aralık 2026

- Kullanıcı ENG-17 için PR ve eksiklerin belirtilmesini, ardından ENG-18 geliştirmesini istedi; her iki görevde Android cihaz kabulü açıkça ertelendi. ENG-16 **e20b8356bc8782e4758ce553d845db5587ea5529**, ENG-17 ürün/test **cbbb2b101d2ab1fab918e047af0f2335943d5c9e** ve yalnız teslim belgesi **ae4dbe213707f8680827b84ef7f55d8969ad856a** commit'leri ilgili dallarla GitHub'a gönderildi. Main'e merge/issue kapatma yapılmadı. PR oluşturma bağlantı durumu ENG-17 teslim belgesinde takip edilir; push, PR açıldı anlamına gelmez.
- ENG-18 ayrı `feature/eng-18` dalında, taban **ae4dbe213707f8680827b84ef7f55d8969ad856a**. Yerel kaynaklar commit öncesidir. 22 Dart/ARB dosyasının normalize manifesti `build/eng18/source-manifest.json`, SHA-256 **7a18df3cab3b877ecbef3c59fa82de31b74f2d32a1d4c3ccfbef6ccb429e37ec**. Belgeler manifest dışında. [Sözleşme](review-candidates.md), [dosyalar/PR taslağı](eng-18-delivery.md).
- CANDIDATE-only 50'lik keyset sayfalar ve summary tek read transaction'da; single/all CANDIDATE→KEEP karar event'leri ve tek revision artışı atomik transaction'da. Cursor/REVIEW korunur. Review edit Undo'su REVIEW içinde kalır; swipe Undo'su kartı geri getirir. Karar/undo/review ortak kilitlidir; belirsiz sonuç yalnız özgün command ile açık retry alır.
- İlk analiz **FAIL**: review ekranında iki brace lint'i; düzeltildi. Yeni testler eklendikten sonraki analiz **FAIL**: fixture'da bir unused import; kaldırıldı. Odaklı repo/router/undo paketi **71 PASS**; genişleyen review repo/controller/TR-EN ekran paketi **37 PASS**. Paketler örtüşür. Son read scope iptali ve uncertain undo kilidi testleri nihai suite'e eklendi; assertion kaldırılmadı.
- CONTRIBUTING sırası ayrı detached `eng-18-verification` checkout'ında aynı base + manifest snapshot'ıyla çalıştırıldı. Bu yeni commit'in temiz Git checkout'ı değildir; **commit öncesi kaynak snapshot doğrulamasıdır**. Flutter **3.44.0** / Dart **3.12.0** / Windows host.

| Komut | Sonuç | Komut süresi |
|---|---|---|
| `flutter pub get` | PASS / exit0 | 4,0 s |
| `dart run build_runner build` | PASS / exit0 | 92,6 s |
| `flutter gen-l10n` | PASS / exit0 | 3,0 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / 180 dosya, 0 değişiklik / exit0 | 3,1 s |
| `flutter analyze --no-pub` | No issues found / exit0 | 10,1 s (analyzer 6,1 s) |
| `flutter test --no-pub --reporter=expanded` | **551/551 PASS / exit0** | 88,5 s (suite yaklaşık 46 s) |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit0 | 6,4 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` ilk koşu | FAIL / SQLite Android binary indirmesinde bağlantı kapandı / exit1 | 32,5 s |
| Aynı APK komutu, doğrulanmış dependency cache ile tekrar | PASS / exit0 | 86,5 s (Gradle 81,4 s) |

- 512 testlik ENG-17 tabanına **39** yeni test: repo/application gerçek SQLite23, ortak yazım controller7, gerçek ekran/widget9. 103 adayda 50/50/3 pencere ve tek atomik toplu iptal; candidate-only özet/unknown bytes; çıkarılan adayın immutable snapshot'tan dışlanması; payload/revision/cross-session native kapıları; fresh favorite true/null ve missing; read scope iptalinde kalan metadata çağrılarının durması; ara/son rollback, lost acknowledgement ve file close/reopen; review/swipe Undo ayrımı kapsanır.
- TR/EN üretim controller→ekran→SQLite akışı: 3 adaydan birini çıkarma; 2 öğelik read-only preview; sistem butonu disabled; toplu iptal sırasında gerçek sentetik DB hatasında event/item/revision rollback; explicit aynı-command retry ile boş liste ve disabled onay. İzin kaybı pending preview'ı görüntü/route üstüne geri getiremez. TR/EN iki tema 320px/%200 ve eski router izin/confirmation güvenlik testleri PASS. Gerçek native TrashGateway çağrısı veya journal yazımı yoktur.
- Kaynak ve verification manifest farkı **0**. Lockfile, üç generated DB dosyası ve frozen schema dahil **6 korunan dosya** base ile normalize içerik olarak aynı. Native kod, paket sürümü ve migration değişmez. `git diff --check` exit0. Loglar kaynak `build/eng18/` ve verification `build/eng18-clean/` altında.
- Android cihaz **NOT RUN**: kullanıcı bağlantı olmadığını bildirdi ve erteledi. ADB, kurulum, cihaz ayarı ve kişisel galeri kullanılmadı. iOS **BLOCKED**: Mac/Xcode yok. İnsan TalkBack/VoiceOver, profil/50k performans, uzun oturum, process-death recovery ve CI **NOT RUN**. Read-only preview gerçek operasyon snapshot/çöp kutusu kabulü değildir; ENG-19/20 daha sonra uygulanır. ENG-18 commit/push/PR/issue kapanışı ve ENG-19'a geçiş yapılmadı.
- İlk APK hatasının logu korunur. sqlite3 **3.5.2** paketinin `asset_hashes.dart` değerlerine karşı önceki başarılı checkout'taki arm/arm64/x64 Android binary'leri SHA-256 ile doğrulandı; yalnız `.dart_tool/hooks_runner/shared/sqlite3/build/download-<hash>` cache dosyaları kopyalandı. Paket hook'u hash'i yeniden doğrular; kaynak/lockfile/konfigürasyon değiştirilmedi. Yeniden universal debug APK derlemesi PASS; artifact `build/artifacts/eng18-main-debug.apk`. photo_manager KGP uyarısı mevcut durumdur.


# ENG-22–30 son birleşik yerel kayıt — 12 Aralık 2026

## Birleşik doğrulama

İzole çalışma ağacı `.worktrees/verification-eng30-20261212`, temiz taban commit'i
üzerine bekleyen kaynak snapshot'ı kopyalanarak oluşturuldu. İlk 780-test snapshot'ı
üzerine son iki geçmiş koruma regresyonu ve app-scoped native CI hedefi aktarıldı;
son kaynağın tüm sırası aşağıda tekrar geçti. Bu, yeni commit'in temiz checkout'u
değildir; uncommitted kaynak manifestiyle izlenen ayrı verification ağacıdır.

Flutter **3.44.0**, revision `559ffa3f75e7402d65a8def9c28389a9b2e6fe42`, Dart **3.12.0**.

| Komut | Sonuç | Süre |
|---|---|---:|
| `flutter pub get --offline --enforce-lockfile` | PASS / exit 0 | 3.8 s |
| `dart run build_runner build` | PASS / exit 0 | 25.6 s |
| `flutter gen-l10n` | PASS / exit 0 | 2.0 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / exit 0 | 2.0 s |
| `flutter analyze --no-pub` | PASS / exit 0 | 7.3 s |
| `flutter test --no-pub --coverage --reporter expanded` | PASS / exit 0; 782/782 test | 66.5 s |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit 0 | 1.9 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` | PASS / exit 0 | 14.9 s |
| `android/gradlew.bat :app:testDebugUnitTest --offline --no-daemon` | PASS / exit 0; 25 JUnit test | 25.3 s |

Kaynak manifesti: **325 dosya**, SHA-256
`5313479e901dc2868f2718b531280e2ea6178dead9f53dc49dd2b56188097592`. Kapsam: Git'in izlediği/yeni kaynak ve konfigürasyon;
Markdown/docs hariç, UTF-8 CRLF→LF normalizasyonu, binary byte'lar değişmez.
Source/verification eşitliği ve altı protected dosyanın HEAD ile eşitliği ayrıca
kontrol edilir. Codegen/l10n sonrası kaynak/lockfile/frozen v1 drift'i yoktur.

LCOV raporlanan tüm satırlar: **6686/8301 (%80.54)**;
`.g.dart` ve üretilen l10n hariç **6004/6546 (%91.72)**.
Hiç raporlanmamış dosyalar denominator'a eklenmiş sayılmaz; oran native/cihaz
güvenlik kabulü değildir. Native JUnit: **25 test, 0 failure/error/skip**.

Normal debug APK: `build/delivery/gallery-cleaner-eng30-debug.apk`
(168745812 byte), SHA-256 `08e25ec60d3bf4fe483e75d126adacb16302c1e5a8a92cb5438b32b55675a005`. Bu artefact son manifestle
eşleşen verification kaynağından üretildi; telefona kurulmadı. Release signing,
AAB/IPA veya mağaza upload yapılmadı.

Yerel kanıt: `build/eng30/verification-summary.json`, `verification-logs/`,
`build/delivery/source-manifest.json`, `lcov.info` ve APK digest'i. Bu build
çıktıları Git dışıdır. Yeni kod commit/push edilmedi; `main` değiştirilmedi.

Son iki regresyon, terminal etiketine rağmen UNKNOWN/tanınmayan receipt içeren
geçmişin hiçbir event/item/receipt/metadata kaybetmeden korunduğunu doğrular.
Önceki aşama hata/düzeltmeleri ilgili ENG teslimlerindedir. İlk genel Gradle
`testDebugUnitTest --offline` komutu uygulama dışındaki integration_test plugin
testlerine de gitti ve cache'te olmayan Mockito 5.8.0 nedeniyle FAIL oldu;
test assertion'ı kaldırılmadı. CI ve yerel hedef uygulama testlerine
`:app:testDebugUnitTest` olarak düzeltildi ve yukarıdaki JUnit paketi geçti.
İlk loglar verification `build/eng30/initial-verification/` altında korunur.
Mevcut photo_manager KGP/deprecation uyarısı derlemeyi durdurmadı; sürüm yükseltme
bu kapsama eklenmedi. GitHub workflow YAML/pin/contents-read kontrolü PASS;
uzaktaki GitHub runtime NOT RUN.


Gerçek Android kabulü NOT RUN, iOS BLOCKED; yayın NO-GO. Ayrıntı ve açık kapılar [son teslimdedir](eng-30-delivery.md).


## Main üzerinde yayımlanan ENG-16–18 kabul kayıtları


## ENG-16/17 yayın ve güncel main kontrolü · 12 Aralık 2026

- Kullanıcı güncel GitHub kodunun kontrolünü, bekleyen push/merge işlerinin tamamlanmasını istedi. Mevcut 12 yerel worktree temiz; eski yerel dalların tüm uçları main atasıydı. Gönderilmemiş yerel kod yoktu. GitHub'da ENG-16 e20b835 ve ENG-17 cbbb2b1/ae4dbe2 push edilmiş fakat PR açılmamıştı; yeni özellik tekrar yazılmadı. ENG-01 dalındaki tek fazladan e26720e merge kaydının ağacı zaten main'deki 42664ad ile tamamen aynıydı; eksik kod değildir ve eski daldan gereksiz merge yapılmadı.
- Özgün dal uçları korunarak ae4dbe2 üzerinden ayrı integration/review-eng16-17 checkout açıldı. main927425f zaten atasıydı; başlangıç çakışması yok. Karar writer'ı, Undo LIFO/telafi/replay, transaction rollback/CAS/favori/read-scope/permission fence, application single-flight ve pending route geri tuşu incelendi. Açık ürün kodu blocker'ı bulunmadı; bu inceleme bağımsız insan reviewer onayı değildir.
- **ENG-16 özgün commit e20b835:** ayrı detached temiz checkout'ta kilitli pub get/gen-l10n PASS, format160 dosya/0 değişiklik, analyze No issues found/5,8 saniye, tam test **471/471 PASS/31 saniye**, token exit0. Kaynak/lockfile diff'i yok. Bu checkout'ta codegen tekrarlanmadı; şema/generated değişmeyen ENG-16/17 bütününün codegen kontrolü sonraki maddede ayrıca yapıldı. Loglar build/review-eng16/ içinde korundu ve yalnız oluşturulan temiz geçici checkout kaldırıldı.
- **ENG-16/17 tam Git checkout ae4dbe2:** kilitli pub get PASS; build_runner **77 saniye/PASS**, gen-l10n PASS; format **170 dosya/0 değişiklik**; analyze **No issues found/37,1 saniye**; `flutter test test --no-pub --reporter expanded` **512/512 PASS/38 saniye**; token exit0. Normal `lib/main.dart` debug APK **PASS/Gradle104,0 saniye**. photo_manager KGP/Java native-access/SDK XML3-4 uyarıları mevcut, build hatası yok. Lockfile/frozen v1/üç Drift generated içeriği değişmedi; yalnız eşit generated dosyaların LF/CRLF stat bilgisi refresh edildi. İlk yeni full Git checkout doğrulaması, eski commit öncesi manifest koşularının yerine güncel commit kanıtıdır.
- [PR #67](https://github.com/cerentolunay/gallery-cleaner/pull/67), özgün e20b835 başı ve GitGuardian SUCCESS ile merge edildi. #17 açık kaldı. ENG-17 entegrasyon ağacına yeni main7aca39c alındı; **merge içeriği farkı0**, ürün/test kodunda uyarlama veya çakışma olmadı. Sonraki değişiklikler yalnız teslim/roadmap/kanıt belgeleridir; test edilen ürün kaynakları aynı kalır. ENG-17 PR'ı Refs #18 ile sunulur, otomatik kapanış yapılmaz.
- ADB bağlı cihaz sayısı0. Android fiziksel kabulü önceki kullanıcı kararında ertelenmişti; bu oturumda kurulum, cihaz ayarı, journal, gerçek galeri veya native trash işlemi yapılmadı. Tut/Aday ve Undo'nun gerçek cihaz kabulü #17/#18 altında açık kalır. iOS BLOCKED, TalkBack/VoiceOver/CI/uzun oturum/profil ve process-death kabulü NOT RUN. Host test veya APK derlemesi cihaz PASS diye sunulmaz; UI-04/#50 kapanmaz. Kalıcı silme veya sistem taşıma eklenmez; rollback kodu geri alır, kullanıcı DB/medyası silinmez.
- Ek SDK `--version --machine` tanılama çağrısı sonuç vermediği için iptal edildi; tamamlanmış test/build kapılarına etkisi yoktur. Sürüm için yerel SDK metadata dosyası esas alındı. Ham özel SDK/cihaz/medya kimliği veya hata detayı paylaşılmadı.
## ENG-18 · Sayfalı aday inceleme · 12 Aralık 2026

- Kullanıcı ENG-18 sonrasında ENG-16/17/18 fiziksel testlerinin birlikte yapılmasını istedi. Temiz ve güncel main **cee1a6fc6013e7e3574a9959a4b71b63b8ca4754** üzerinden ayrı feature/eng-18 worktree açıldı. GitHub #19 kriterleri okundu; açık PR ve yayınlanmamış başka görev bulunmadı. ENG-16/17 bu tabanda main'e alınmış durumdadır. #17/#18/#19, ertelenen cihaz kabulü için açık tutulur; Refs ile bağlantı verilir.
- Domain ReviewRepository/Page/Command/Selection, DriftReviewRepository, application provider/controller bağlantıları ve gerçek ReviewScreen eklendi. DB-derived adet/bilinen byte/unknown size, 50'lik candidate-only keyset sayfaları, tek çıkarma/tümünü iptal, append-only candidate→keep, revision/erişim/library/native fence, replay/rollback ve ortak karar/Undo kilidi uygulandı. Yeni schema/paket/native dosya yoktur. Gerçek TrashGateway çağrısı veya kalıcı silme eklenmedi. [Sözleşme](review-candidates.md), [REV spec0.8/token0.2 eşlemesi](design/eng-18-review.md).
- İlk analizde brace/async-context lint'leri, test kurulumunda eksik Drift extension importu, const olmayan fixture ve eski navigation stub beklentileri FAIL verdi; düzeltildi. İlk 13 SQLite testinin ardından 5 controller testi de PASS oldu. UI ilk koşularındaki lazy-list görünürlüğü, pager'a gereksiz ikinci ensureVisible ve SemanticsHandle kapanışı hataları korundu ve düzeltildi. Liste edit/library epoch sonrası sayfa başına döndürüldü; özet/adet assertion'ları kaldırılmadı. Kullanım dışı stub'a ait testler gerçek Review sözleşmesine uyarlandı; üretime fake galeri eklenmedi.
- Odaklı son UI koşusu **10/10 PASS**: gerçek UI→controller→SQLite TR/EN çıkarma ve fake seçim teslimi, tümünü iptal/iptalden dönme, fresh unknown favori, üretim önizlemesinde gönderim kapalı, hazır seçimin izin iptaliyle kapanması, light/dark 320px/%200 metin, semantik/focus/reduced motion, 51 öğeli gerçek sayfalama. Bu sayı native cihaz testi değildir. Ek 3 lifecycle testi: gerçek kısmi cursor geri dönüşü, clear sonrası SQLite close/reopen+receipt replay, başka oturumdaki unfinished operation engeli. Repository 13/controller5/UI10/lifecycle3 olmak üzere **31 yeni test** vardır.
- Ara ürün koşuları **543/543 PASS** (512 taban +31); ikinci tam koşu da **543/543 PASS/33 saniye**. Analyze önce **No issues found/5,1 saniye**, sonra son native-history geri dönüş korumasıyla **No issues found/5,9 saniye**. build_runner **55 saniye/PASS**, token check native exit0, normal `lib/main.dart` debug APK **PASS/Gradle65,6 saniye**, sonraki korumayla yeniden **PASS/Gradle15,5 saniye**. Flutter3.44.0/Dart3.12.0, kilitli paketler kullanıldı. photo_manager KGP ve Java native-access uyarıları build'i durdurmadı. PowerShell token hook stderr bilgisini NativeCommandError etiketiyle logladı; gerçek native exit0 esas alındı.
- Son modal kontrolünde cancel-all hızlı çift dokunuş kilidi, pencere öncesi permission/library/revision epoch doğrulaması ve yüklenen sayfa için disabled durumu eklendi. Son analiz bir gereksiz null assertion nedeniyle FAIL verdi; kaldırıldı. Bir dart fix tanılama çağrısı iki dizin kabul etmediği için düzeltilip tek hedefle çalıştırıldı. Bu ara komut/test hataları final PASS diye sunulmadı. Geri dönüşte kayıp transition cevabı sonrası zaten ACTIVE olmuş cursor'ın salt okunarak tekrar kabul edilmesi de eklendi; yeni mutation üretilmez. Nihai commit/temiz checkout sonuçları aşağıda ayrıca kaydedilir.
- Ham yerel loglar eng18-*.log / build altında tutulur; medya kimliği/yol veya kişisel görsel loglanmadı. Paket lockfile/frozen v1/generated Drift içerikleri aynı kaldı; generated stat farkı yalnız içerik eşitliği kontrolüyle refresh edilir.
- Android cihaz testleri **NOT RUN** (kullanıcının açık erteleme kararı). ADB kontrolü, APK kurulumu, izin isteme, cihaz ayarı/journal/galeri işlemi yapılmadı. [ENG-16/17/18 ortak kabul planı](eng16-18-device-acceptance.md) kaydedildi. TalkBack/VoiceOver, profil/50k benchmark, uzun oturum ve native process-death kabulü NOT RUN; iOS build/device bu Windows ortamında BLOCKED kalır. Host test, APK veya kod incelemesi native kabul/bağımsız insan review/çalıştırılmamış CI yerine geçmez. UI-04/#50 kapatılmaz; ENG-19'a başlanmaz.

### ENG-18 nihai temiz checkout · 12 Aralık 2026

- Ürün/test commit'i **9229c0bdf67a6692458d53231eb0018be255634d**, bağımsız detached Git checkout'ta CONTRIBUTING sırasıyla doğrulandı: `flutter pub get --enforce-lockfile` PASS; `dart run build_runner build` **53 saniye/PASS**; `flutter gen-l10n` PASS; `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` **179 dosya/0 değişiklik/PASS**; `flutter analyze --no-pub` **No issues found/5,1 saniye**; `flutter test --no-pub --reporter expanded` **543/543 PASS/35 saniye**; token `--check` native exit0; normal debug APK **PASS/Gradle57,9 saniye**. Son modal çift dokunuş ve geri dönüş tekrarında cursor/revision korunması da bu commit'in testlerindedir.
- Kilitli paket, native Android/iOS, schema/frozen v1 ve Drift generated içerik farkı yok. Üç generated dosyanın yalnız eşit LF/CRLF stat bilgisi refresh edildi; clean status ve cached/uncached diff yokluğu doğrulandı. Bu sonuç ürün commit'ine aittir; bundan sonraki teslim commit'i yalnız belgedir.
- Temiz koşu logları feature worktree `build/eng18-clean/`, ara koşular `build/eng18/` altında korundu. Test edilen normal APK feature worktree `build/app/outputs/flutter-apk/app-debug.apk` içine kopyalandı ve iki dosyanın SHA-256 eşitliği doğrulandı. APK cihaza kurulmadı. Cihaz kabulü hâlâ NOT RUN; issue'lar #17/#18/#19 açık kalır. GitGuardian/GitHub sonucu ayrıca gerçek PR durumu üzerinden kontrol edilir; burada CI veya insan reviewer sonucu uydurulmaz.

## ENG-16/17/18 ortak Android kabulü · 12 Aralık 2026

- Kullanıcı tableti bağladı ve kalan testleri/teslim gerekliliklerini tamamlamayı istedi. Güncel main ecfd243 kontrol edildi; ayrı `test/eng16-18-android-acceptance` dalı açıldı. Samsung SM-X610 / Android16 API36, kullanıcı0, başlangıçta READ_MEDIA_IMAGES=false / READ_MEDIA_VISUAL_USER_SELECTED=true ve yalnız beş fixture erişimi doğrulandı. Pending=false/status=success journal özeti kaydedildi; hiçbir taşıma başlatılmadı.
- Ayrı cache dosya SQLite + programatik PNG ile rollback/açık aynı-command retry/çoklu Undo/reopen; TR/EN native fixture albümü + gerçek route/controller/SQLite UI akışları eklendi. Özel ürün DB'si test suite tarafından açılmadı. Tekil fixture albümü, beş ayrı thumbnail ve dosya adları doğrulanır; başka galeriye fallback yoktur. [Ayrıntılı kapsam/sonuç](android-eng16-18-acceptance.md).
- İlk analizde unused import/brace lint FAIL verdi; düzeltildi. İlk cihaz koşusu atomik senaryoda PASS, TR/EN önizlemede FAIL (timeout): hazır dialog altında yükleniyor animasyonu sürüyordu. `_previewOpen` ayrı kilidi eklenerek spinner yalnız gerçek hazırlama sırasında tutuldu. Dialog açıkken edit/geri kapalı; kapanınca etkileşim geri gelir. Normal animasyonlu yeni host regresyonu PASS; tam host paket **544/544 PASS/36 saniye**, analiz **No issues found/6,0 saniye**. Büyük yazıda ilk iki ara koşu lazy ve tekrarlanan etiketli satıra test erişimi nedeniyle FAIL verdi; helper düzeltildi, assertion kaldırılmadı. İlk başarısız loglar tutulur.
- Normal görünümde **3/3 senaryo PASS/76 saniye**, gerçek %200 sistem yazısı/yatay görünümde **3/3 senaryo PASS**. Başarılı yanıtlar `response-portrait.json`, `response-large-landscape.json`; büyük yazı/yön true assertion'ları yanıtta var. Art arda3 aday, hızlı çift dokunuşta tek event, çoklu Undo, çıkarılan adayın snapshot'a girmemesi, iptal/vazgeç, boş liste kilidi ve kısmi/bitmiş Review geri akışları TR/EN doğrulandı. Framework teardown sayacı ayrı senaryo diye sayılmadı.
- Kullanıcı yalnız sentetik fotoğrafı Samsung Galeri'de favori yaptı. Normal ürün APK'sında gerçek koruma metni, candidate enabled=false/clickable=false ve ADB fiziksel sola kaydırmadan sonra aynı ilerleme doğrulandı. JSON kayıt komutunda PowerShell boolean yazım hatası çıktı; yalnız kayıt komutu `$true` ile düzeltildi, geçmiş başarılı UI kontrolleri gizlenmedi. Favori kaldırılması kullanıcı tarafından bildirildi; beş fotoğraflı erişim geri geldiğinde metadata temizliği ayrıca kontrol edilecek.
- Gerçek Android uygulama ayarlarından fotoğraf izni kaldırıldı. İşletim sistemi süreci sonlandırdı; Welcome'a dönüş, ardından Devam→denied ekranı ve iki native fotoğraf izninin false olması doğrulandı. Eski önizleme ve fotoğraflar gösterilmedi. Bu, yerinde process korunmuş permission-resume kanıtı veya ENG-23 cold-start keşfi değildir. Kullanıcıya yalnız beş fixture için sistem seçicisi açıldı; son regrant doğrulaması bekleniyor.
- Her cihaz koşusunda normal APK explicit install-r ile geri yüklendi; uninstall/clear yapılmadı. Journal özeti başlangıçla eşit kaldı. Font1.0/rotation0/autoRotation0/stayAwake0 geri doğrulandı. Düzeltilmiş normal APK ayrıca **PASS/Gradle25,0 saniye** derlendi ve **replace install Success** ile tablette güncellendi. İlk yardımcı PowerShell çağrısındaki yürütme policy hatası process-local ExecutionPolicy Bypass ile düzeltildi; makinenin kalıcı policy'si değiştirilmedi. iOS/Mac, TalkBack/VoiceOver, profil/uzun oturum ve yayın kapsamı tamamlanmış sayılmaz.

### ENG-16/17/18 nihai cihaz durumu ve temiz checkout

- Son sınırlı regrant PASS: READ_MEDIA_IMAGES=false / READ_MEDIA_VISUAL_USER_SELECTED=true; fixture filtresinde5 fotoğraf yeniden görüldü. Önceden favori olan4. fixture'da koruma etiketi kalktı ve candidate enabled=true geri geldi. Normal APK'da yalnız yeni fixture oturumu oluşturuldu. Gerçek Android BACK, Home'da duraklatılmış oturumu gösterdi. Uninstall/veri sıfırlama veya galeri dosyası silme yapılmadı. Son manuel yardımcının PowerShell dizi-negasyon kontrolü düzeltildi; gerçek5 sayacı ve favori temizliği yeniden okunarak PASS verildi.
- Native journal özeti başlangıçla eşit; pending/unknown yok. Font1.0, accelerometer_rotation0, user_rotation0, stay_on_while_plugged_in0 ve night=yes aynı. Normal APK tablette kurulu ve Home'da bırakıldı. Sistemin çöp kutusu/kalıcı silme çağrısı yapılmadı.
- Ürün/test commit23ec0d4 bağımsız temiz Git checkout: kilitli pub get PASS; build_runner50 saniye/PASS; gen-l10n PASS; format182 dosya/0 değişiklik; analyze No issues found/4,8 saniye; tam host544/544 PASS/33 saniye; token native exit0. Normal lib/main.dart debug APK **PASS/Gradle58,2 saniye**. Paket/native/schema/generated içerik farkı yok; eşit LF/CRLF stat farkı refresh edilir. Sonraki commit yalnız belgedir.
- Güvenli sayısal/boolean raporlar build/eng16-18-device altında; ilk FAIL logları korunur. Android kapsamı için #17/#18/#19 tamamlandı, kapanış PR merge ile yapılır. iOS #8/#21, ENG-23 kalıcı keşif, ENG-25 onboarding, CI/beta, UI-04 #50 ve sesli/profil testleri bu kapanışa dahil değildir.

- Son temiz checkout status ve cached/uncached diff boşluğu doğrulandı; üç generated dosyanın yalnız eşit stat bilgisi refresh edildi. Ham temiz koşu logları build/eng16-18-device/clean-checkout içine ve APK normal-clean-checkout.apk olarak korundu. Tablette ayrıca native kullanıcı akışlarıyla sınanan normal-final.apk bırakıldı; iki derlemenin ürün kaynakları23ec0d4 ile aynıdır. Sonraki belge güncellemesi ürünü değiştirmez. Geçici doğrulama worktree’si loglar korunduktan sonra kaldırılır. GitGuardian sonucu gerçek PR üzerinden ayrıca okunur; repository’de çalıştırılmamış CI workflow PASS sayılmaz.


## MVP kapanış incelemesi — 12 Aralık 2026

Güncel main a52f58e ve yerel dc11515 birleştirilirken mevcut ENG-18 API/cihaz düzeltmeleri korundu. İlk birleşik koşu 779 PASS/12 FAIL; izin retry, route ve fixture uyarlamaları düzeltildi. Son coverage koşusu 792/792 PASS; analiz temiz; Kotlin 25/25 PASS. SM-A336E Android16/API36 üzerinde yalnız sentetik galeri ve ayrı SQLite DB ile sekiz uygulama/tercih integration testi PASS. Gerçek OS force-stop/native taşıma, TalkBack/VoiceOver/iOS ve yayın kabulü yerine geçmez. [Komutlar, kapsam, inceleme ve kapanış değerlendirmesi](mvp-completion-review.md).

## ENG-19 Android köprü kabulü — 12 Aralık 2026

- GitHub main PR #71 / 2466af8 indirildi. Bağımsız eski ENG-19 çalışması yerel
  01dadd8 snapshot'ıyla korundu; paralel köprü main'e uygulanmadı. Kabul/düzeltme
  dalı güncel main üzerine açıldı. Yalnız ENG-19 kapsamında çalışıldı.
- Native onay/iptal callback'i sorgudan önce kalıcı kaydedildi; çelişen geç
  callback, canlı prompt sırasında reconcile, fiziksel volume/version/generation,
  son favori/izin kontrolü ve henüz dispatch edilmeyen Activity kapanışı düzeltildi.
  Debug Activity recreation gerçek launcher sonrasına alındı; mevcut katalog
  belirsizlik kilidinde salt okunur yüklenebilir, yeni medya üretimi kilitli kalır.
- Kilitli offline pub get, codegen (63 s), l10n PASS; format 248 dosya/0 fark;
  analyze No issues found; son host **794/794 PASS**, Kotlin **35/35 PASS**.
  Tasarım token kontrolü exit0; normal ve probe APK son kaynakla PASS.
  Yeni double-version testi önce 17 PASS/1 FAIL, düzeltme sonrası 18/18 PASS.
- Samsung SM-X610 / Android16 API36: uygulama içi vazgeçme sıfır native kayıt;
  ilk sistem iptali 100 CANCELLED; ikinci istek busy; gerçek Dart timeout sonrası
  otomatik retry olmadan read-only reconcile PASS. Activity recreation + yeni
  ekran/aynı süreç sonrasında ikinci iptal **100 CANCELLED/0 UNKNOWN**.
- Kullanıcı yalnız 100 yeni sentetik görsele ayrı onay verdi ve Android sistem
  düğmelerine kendisi dokundu. Onaydan sonra **100 SUCCESS/0 UNKNOWN**, concurrent
  busy; aynı makbuz reconcile ve terminal sonrası gerçek process yeniden açılışında
  korundu. Kalıcı silme, kişisel galeri enumeration veya otomatik temizleme yok.
- Normal APK adb install -r ile geri kuruldu; üç terminal receipt/0 unresolved,
  eski journal hash'i ve tüm ayarlar korundu. Limited=true/full=false; önceki
  beş fotoğraflık oturum Home'da korundu. TalkBack kapalı. APK değiştirmeden önce
  hem eski hem yeni journal kontrol edildi; unknown gizlemek için veri silinmedi.
- [Detay, artefact hash'leri ve kapsam sınırları](eng-19-android-acceptance.md).
  Gerçek prompt sırasında OS process kill, API<30 fiziksel cihaz, diğer üretici,
  iOS ve ürün DB/native orkestrasyonu bu kabulün yerine konulmadı.
- Son main PR #72 / 0f13a4c dört çakışma çözülerek alındı; upstream lifecycle
  gate, salt okunur katalog ve sandbox korundu. 6689d26 temiz checkout: 804 host/
  40 Kotlin PASS. Final c739459 temiz checkout: kilitli pub/codegen/l10n/format/
  analyze/token/iki APK PASS, **805 host/40 Kotlin PASS**. Kaynak/lockfile farkı0.
  Son kanal-yok reconcile regresyonu önce 18 PASS/1 FAIL, düzeltme sonrası
  19/19 PASS; UNKNOWN korunur. İlk wrapper-yok komutu NOT RUN düzeltmesi
  ve tüm son süreler/artefact sınırları kabul belgesinde açıklandı.
- Tablet ayrıldığı için final birleşik APK kurulmadı; önceki test sonunda normal
  APK/limited izin/5 fotoğraflık oturum/ayarlar korunarak bırakılmıştı. Final APK
  package ve hash doğrulamasıyla yerelde hazır. Source sınırları karıştırılmadı.
- #20 PR #72 ile zaten CLOSED; ek güvenlik [PR #73](https://github.com/cerentolunay/gallery-cleaner/pull/73)
  ile Refs #20 olarak sunulur. Gerçek CI/merge durumu PR kontrollerinden okunur.

## ENG-19 lifecycle / fixture kurtarma — 12 Aralık 2026

`fix/eng19-lifecycle-recovery`, taban 2466af8. Katalog kurtarma canlı medyadan
ayrıldı; her yeni istek tekrar hash ve sabit snapshot doğrular. Yenileme artık
native launch + host pause sonrasında tek kullanımlık hook ile yapılır.
Üç hedefli dosyada 16/16 PASS; tam `flutter test --no-pub --reporter expanded`
802/802 PASS / 56 s; final analyze temiz / 7,8 s; format 250 dosya / 0 değişiklik.
Normal/probe/sandbox debug APK'ları PASS; Kotlin 32/32 PASS / 50 s, sıfır failure,
error ve skip. Sandbox yanlış hedefi reddetti, debug görevleri var ve release
görevleri yok; normal applicationId/etiket korunur. Signing/release çalıştırılmadı.

SM-A336E / Android 16 API 36: ayrı debug UID'de yalnız yeni 100 fixture kullanıldı;
eski APK/journal kurulum öncesi/sonrası aynı. App Keep fixtures: 0 native kayıt;
Android Reddet: 100 CANCELLED / 0 UNKNOWN, ikinci eşzamanlı istek busy. 60 s Dart
timeout sonrasında geç Android iptali read-only reconcile ile 100 CANCELLED oldu.
Sistem penceresi açık/100 pending iken Android Activity instance değişimi
bellekte doğrulandı; süreç aynı kaldı. Yeni ekran sabit 100 referansı otomatik
yükledi, switch sıfırlandı; son reconcile 100 CANCELLED / 0 UNKNOWN.

İlk lifecycle log etiketi gözlemi FAIL (cihazda event log boş); sonraki yerel
yardımcı stdout kodlaması hatası düzeltildi, açık istek Reddet ile sonuçlandı.
Nihai doğrudan native instance kanıtı PASS. İlk braces lint'i ve ilk sandbox
komutundaki PowerShell hedef tırnaklaması düzeltildi; ilk hatalar PASS sayılmadı.
Eski 100 kimlik MATCH_INCLUDE ile de Images/Files'ta 0 satır; native sonuç UNKNOWN
korunuyor, bu yokluk başarı/iptal kanıtı değildir. Mevcut eski APK değiştirilmedi.
Kullanıcı yeni 100 fixture için iki onayı verdi: gerçek native kayıt ve UI
100 SUCCESS / 0 UNKNOWN, eşzamanlı ikinci istek busy. Bütün sandbox kayıtları
terminal olduktan sonra yalnız sandbox OS force-stop ile yeniden açıldı. Yeni
süreç kataloğu otomatik yükledi; açık reconcile aynı 100 SUCCESS sonucunu verdi.
Native kayıt sayısı 5 → 5, journal/katalog byte özeti ve eski uygulamanın journal'ı
aynı; yeni sistem penceresi yok. İlk iki yerel yeniden açılış yardımcısı asenkron
hazırlık assertion'ında durdu; bekleme düzeltilince bütün kontroller PASS oldu.
Geçici stay-awake 0'a geri alınıp doğrulandı. Normal APK eski paket üzerine
kurulmadı. Sistem penceresi sırasında process death, ürün DB/oturum kurtarma,
iOS ve yayın kabulü bu sonuçtan çıkarılamaz. [Komutlar, sınırlar, risk ve sonuç](eng19-lifecycle-recovery.md).

ENG-19 kaynak commit'i `5e0bb810d2d47e4602b7b9e867d6dea84fbb58aa` ayrı temiz
checkout'ta da doğrulandı: kilitli offline pub get PASS; build_runner PASS / 66,2 s;
gen-l10n PASS; format 250 dosya / 0 değişiklik; analyze No issues found / 17,2 s;
tam host 802/802 PASS / 73 s (komut toplamı 92,2 s); token check exit 0.
Generated/lockfile içerik farkı yok; eşit üç generated dosyanın LF/CRLF stat bilgisi
yenilenip cached/uncached diff ve status boşluğu doğrulandı. Sonraki commit yalnız
bu kanıtı kaydeder; CI sonucu GitHub'dan ayrıca okunur.


## ENG-21 — Android gerçek çoklu parti · 13 Aralık 2026

Kaynak 45dca53 / tekrar kabulü 1a6c5db. Tam host **836/836 PASS**, analiz temiz; normal ve iki sandbox APK PASS, native **40/40 PASS**. SM-X610 / API36 üzerinde app Vazgeç sıfır native; sistem iptali 100 CANCELLED+101 NOT_REQUESTED; ikinci parti iptali 100 SUCCESS+100 CANCELLED+1 NOT_REQUESTED; kalan 101 için 100+1 SUCCESS. Run2 toplam 5 terminal receipt / 0 UNKNOWN. Terminal force-stop ve read-only kontrol journal'ı değiştirmedi; normal uygulama journal'ı aynı, stay-awake 0'a alındı. İlk koşuda100 UNKNOWN → açık read-only ile 100 SUCCESS + 101 NOT_REQUESTED; planlanan ikinci iptal o koşuda FAIL kaldı, kayıtlar korunur. Ürün kapısı false, ürün UI/recovery ve iOS NOT RUN; #22 açık. [Komutlar, başarısız ilk denemeler ve sınırlar](eng-21-android-acceptance.md).

Bağımsız temiz checkout `1a6c5db`: locked offline pub get, build_runner,
gen-l10n, format, analyze, token check PASS; host **836/836 PASS** / 137,2 s
komut süresi; normal APK PASS / 86,1 s; native **40/40 PASS** / 33,4 s,
0 failure/error/skip. Generated/lockfile içerik farkı ve son status boş.
Sonraki commit yalnız bu kanıtı kaydeder; GitHub CI ayrıca PR #75'ten izlenir.

## ENG-27 entegrasyon ve gizlilik — 13 Aralık 2026

Taban main `9019806`, dal `feature/eng-27`. Mevcut iki tam-app/dosya SQLite
senaryosu korundu; default kapalı taşıma kapısı, UNKNOWN→denied reopen→regrant
salt okunur kontrol ve önizleme sonrası kayıp aday için üç senaryo eklendi.
PhotoManager/trash kanalı engellenir; driver eksik rapor veya yakalanmış ihlali
PASS saymaz. Beş native hata/manifest gizlilik testi ve beş driver rapor testi
eklendi. Üretim kapısı false; lib/pubspec/lockfile/schema değişmedi.

Hedefli E2E 5/5 PASS; privacy 5/5 PASS; tam host **818/818 PASS / 74 s**;
son `flutter analyze --no-pub lib test integration_test test_driver tools`
No issues found / 5,8 s; format 254 dosya/0 değişiklik. Python audit testleri
**8/8 PASS**. Normal ve iki sandbox APK hedefi PASS; aapt normal/test kimliğini
ayırdı. Native XML **40/40 PASS**, failure/error/skip 0. Yalnız release manifest
işleme ve audit PASS: ağ/geniş yönetim izni yok; legacy/cloud/device-transfer
DB dizin dışlamaları bağlı. Signing/release APK/mağaza işlemi yok.

İlk analyze gereksiz import nedeniyle FAIL; düzeltildi. İlk `--offline` release
manifest görevi eksik Maven cache nedeniyle FAIL; aynı mevcut bağımlılıklarla ağ
erişimli koşu PASS. İlk loglar korundu. Driver review'unda yanlış0 ve teardown
yanlışPASS riski yakalandı; sayaç ve negatif sonuç kontratıyla giderildi.

Telefon ilk salt okunur kontrolde 100 native UNKNOWN/iki receipt/DB pending0
gösterdi; APK değiştirilmedi. Yeni test kimliği `.eng27sandbox` hazırlanmış olsa
da ADB tekrarlarında **unauthorized** kaldı; yeni APK kurulum/cihaz/privacy/OS
testleri **NOT RUN — USB BLOCKED**. Galeriye taşıma veya veri/journal temizleme
yapılmadı. Önceki ENG-19 cihaz kabulü yeni full-app koşusunun yerine geçmez.
Issue #28/#50 açık kalır. [Dosyalar, komutlar, artefact ve matris](eng27-safety-acceptance.md).

ENG-27 kaynak commit'i `442594ec5202b58a81b8acf6a3349933872aecbd`, ayrı temiz
checkout'ta da PASS: kilitli offline pub get, build_runner / 54,4 s komut süresi,
gen-l10n; format 254 dosya/0 değişiklik; analyze No issues found / 4,3 s;
tam host **818/818 PASS** / 56 s test sayacı (72,5 s komut süresi); token check
exit 0; Python 8/8 ve kaynak manifest audit PASS. Generated/lockfile içerik
farkı yok. Üç içerikçe eşit generated dosyanın LF/CRLF stat bilgisi yenilenince
cached/uncached diff ve status boş doğrulandı. Sonraki commit yalnız bu kanıtı
kaydeder; USB hâlâ unauthorized, cihaz kabulü NOT RUN kalır.

### ENG-27 — Aynı gün tamamlanan Android koşusu ve teslim

Yukarıdaki USB engeli sonradan giderildi: ADB normal Windows hesabında yeniden
başlatılıp yeni RSA penceresi onaylandı. SM-A336E / Android 16 / API 36,
yalnız `.eng27sandbox`. Test edilen kaynak `82205f7` (kod `442594e`); yeni
ürün/Kotlin/şema/lockfile farkı yok. Eski uygulama üstüne kurulum yapılmadı.

`flutter drive --debug --no-pub --keep-app-running -d DEVICE_ID --driver
test_driver/eng27_safety_driver.dart --target
integration_test/android_mvp_synthetic_test.dart --use-existing-app=PRIVATE_VM_URL`
normal bağlantıda **5/5 PASS / 24,4 s**, uçak modunda **5/5 PASS / 23,1 s**,
iki ayrı süreç/benzersiz response ile exit 0. Her raporda 5 widget, 0 hata,
0 outer native ihlali var. Offline ön koşulunda uçak modu açık, Wi-Fi/veri
kapalı ve aktif varsayılan ağ yokluğu doğrulandı. Bu, trafik yakalama değildir.

İzin-only probe: başlangıç denied; gerçek Android penceresinde Reddet;
Home → tam izin ver → aynı PID ile foreground authorized; force-stop sonrası
PID yokluğu ve farklı PID ile authorized; yalnız selected permission flag ile
limited; ayarlar açıkken iki izin kaldırılıp cold-start denied PASS. Ret/iptalde
marker yok, kapı kapalı ve otomatik izin penceresi yok. OS revoke süreci öldürdü;
bu adım aynı-süreç güncellemesi diye sunulmadı. Gerçek fotoğraf seçicisi bu koşuda
NOT RUN; sınırlı bayrak ile seçili asset erişim sınırı eşdeğer sayılmadı.

Kendi UID/zaman aralığı log marker denetimi: normal 170, offline 165, probe
683 satır; bütün tanımlı hassas marker/satır sayaçları 0. Kaynak release XML
politikası debug runtime'ın ağ izni/trafiğiyle karıştırılmadı. Eski APK ve üç
sabit özel veri hedefi test öncesi/sonrası byte özetleri aynı (6 dosya,
277290 byte). Stay-awake 0, uçak modu kapalı, Wi-Fi 0, mobil veri 1 geri alındı.
Yeni görsel üretme/taşıma veya receipt/UNKNOWN temizliği yapılmadı.

Hazırlık UID parser/aktarımı timeout/UI-idle/ağ geçişi engelleri başarılı
senaryo sayılmadı; düzeltilip yalnız eksik koşular tekrarlandı. İlk Wi-Fi geri
alma farkı yakalanıp düzeltildi; son ayarlar ve orijinal paket koruması PASS.
Kaynak CI [49100656338](https://github.com/cerentolunay/gallery-cleaner/actions/runs/49100656338)
PASS (verify, android-debug, GitGuardian); kanıt commit'i CI sonucu merge öncesi
yeniden okunur. [PR #74](https://github.com/cerentolunay/gallery-cleaner/pull/74),
[ayrıntılı sınırlar](eng27-safety-acceptance.md),
[hassas içerik içermeyen cihaz JSON'u](evidence/eng27-android-safety.json).

Native onay/iptal için değişmeyen Kotlin tabanının önceki ENG-19 telefon/tablet
kanıtı referanstır; yeni full-app gerçek MediaStore kabulü denmedi. Ürün/native
işlem sırasında process death, gerçek medya ile tam-app taşıma, diğer API/OEM,
gerçek OS restore, ağ paket yakalama ve insan erişilebilirlik kabulü NOT RUN;
iOS BLOCKED. #28 Android/fake regresyon teslimi bunları tamamlanmış saymaz;
#50 ve ürün/yayın kapıları açık, ürün taşıma kapısı false kalır.


## ENG-21 Review cihaz regresyonu · 14 Aralık 2026

Güncel main c3f5b28, birleşim dad4884, kaynak e015f88. Tam host **852/852 PASS**, analiz temiz; ayrı UI APK PASS. SM-X610/API36 üzerinde gerçek Flutter/SQLite Review **13/13 PASS**, 0 widget failure / 0 native boundary çağrısı; galeri/izin/trash portları sentetiktir. İki hızlı tap, geç favori, izin epoch, TR/EN 320 px/%200, keyboard/semantics/reduced motion doğrulandı. İlk SemanticsHandle temizleme FAIL'i try/finally ile düzeltildi. Normal journal aynı, stay-awake 0'a geri döndü. Gerçek native 100/100/1 kanıtı önceki 13 Aralık Run2'dir. [Komut, sınır ve tasarım eşlemesi](eng-21-android-acceptance.md). Ürün kapısı false; recovery #23, genel UI #50, iOS #21 açık.

### Son kaynak temiz checkout doğrulaması · 14 Aralık

Bağımsız temiz checkout `e015f88`: locked offline pub get PASS / 8,5 s;
build_runner PASS / 70,7 s; gen-l10n PASS / 2 s; format PASS / 2,2 s;
analyze temiz / 10 s; **852/852 host PASS** (93 s test sayacı, 120,2 s komut);
token check PASS / 1,4 s; normal APK PASS / 95,5 s; **40/40 native PASS** /
31 s, XML'de sıfır failure/error/skip. Generated ve lockfile içerik farkı yok;
aynı içerikli üç generated dosyanın LF/CRLF stat bilgisi yenilendi, cached diff
ve son status boş. Loglar ve normal APK ayrı yedeklendi. Sonraki değişiklikler
belge/kanıt içindir; kaynak kodu değiştirmez.

Gradle debug-only görev kontrolü PASS; mixed fixture+safety bayrağı ve sandbox
altında normal main hedefi beklenen guard ile reddedildi. Normal applicationId
korundu. Python privacy audit yerelde çalıştırılmadı (yerel Python yürütücüsü
kullanılamıyor); güncel CI'ın zorunlu privacy audit adımı ayrıca izlenir.

Cihaz komutu: opt-in safety sandbox ile
`-Ptarget=integration_test/android_eng21_review_test.dart` debug APK üretildi;
aapt tam `.eng21uisandbox` paketini doğruladı, yalnız bu UID kuruldu. Kendi PID
logundan VM portu bellekte bulundu; `flutter drive --debug --no-pub
--keep-app-running --driver test_driver/eng21_review_driver.dart --target
integration_test/android_eng21_review_test.dart --use-existing-app=PRIVATE_VM_URL`
ile sonuç kontratı doğrulandı. Özel VM bağlantısı ve cihaz seri numarası
belgeye konulmaz. Testten sonra mevcut normal uygulama açıldı; normal APK/veri
üzerine kurulum yapılmadı. [Sayısal cihaz kanıtı](evidence/eng21-ui-android.json).
## UI-04 ilk geri bildirim turu · 14 Aralık 2026

Taban main `caa0cab`, dal `feature/ui-04`, takip #50. Kullanıcı Home’da
daha az eylem, sıcak beyaz/turuncu görünüm, iki yönde aşağı kavisli kaydırma
ve bir ana devam yolu istedi.

- Home, açık oturumda **Oturuma devam et**, açık oturum yoksa **Fotoğrafları
  incele** eylemini öne çıkarır. Geçmiş, ayarlar, seçili fotoğraf yönetimi
  ve diğer eski kayıtlar üst menüdedir. Bu, tek ana oturum görünümüdür;
  önceden kaydedilmiş oturumlar ve veri modeli korunur.
- Uygulama tema tokenları 0.3: açıkta beyaz/krem ve sıcak turuncu, koyuda
  sıcak nötrler ve şeftali. Tut/Aday ve uyarı/anlam rolleri ayrı kalır.
- Kartın düşey hareketi yatay mesafenin karesiyle artar; iki yönde de aşağı
  yönlüdür. Karar ve geri sekme aynı yolu kullanır. Hareket azaltma tercihinde
  düşey efekt kapalıdır. Yön/eşik/favori/onay mantığı aynıdır.
- Analiz temiz. Hedefli **120/120** ve tam **852/852** Flutter testi PASS.
  Tema token kontrolü ve Android debug APK PASS. İlgili senaryolar: birincil
  eylem, küçük ekranda %200 yazı, açık/koyu kontrast, menü gezinmesi, iki
  yönlü kavis ve iptalde kartın merkezine dönmesi.
- APK SM-X610 tablete veri üzerine güncelleme olarak kuruldu; önceki APK
  yedeklendi, native journal özeti eşit ve bekleyen kayıt yok. Bu kayıt son
  insan UI kabulü veya gerçek fotoğraflarda taşıma testi değildir.

### UI-04 tablet geri bildirimi · Kaydırma, ilerleme ve geri dönüş

Önceki tablet sürümünde duraklatma hatası ekranda gözlendi. İkinci girişte
3/5 konumu görüldü ve aynı geri eylemi başarılı oldu. Duraklatma sırasında
oturum değişmişse taze kayıt kontrolü eklendi. Yalnız staleRevision durumunda
sınırlı tekrar yapılır; gerçek kayıt hatası engel olmaya devam eder.

Sürükleme kartı parmağın iki eksendeki konumunu izler. Yatay hareket
başladıktan sonra yalnız dikey yönde hareket etmek de kartı taşır. Çıkış
animasyonu bırakma konumundan başlar. Karar eşikleri ve favori koruması
aynıdır. Son karar veya erişilemeyen öğeler bittikten sonra kalıcı Review
durumu otomatik açılır. Tamamlanan listede Home menüsünden yeni inceleme
başlatılabilir; devam kartı ve eski kayıt korunur.

Son analiz ve normal APK PASS. Tam Flutter regresyonu **854/854 PASS**.
SM-X610 / Android 16 üzerinde önceki adımın izole Flutter/SQLite
entegrasyonu **5/5 PASS**, native medya çağrısı 0. Art arda iki gesture,
sonraki kart ve son karttan otomatik Review bu koşuda çalıştı. Son APK
kuruldu; gerçek kayıtlı Review → Home → devam → Home kontrolü tamamlandı.
Son APK'da üst menüden filtreye giriş ve geri dönüş ayrıca doğrulandı.
Cihaz galeri verisiyle yeni swipe kararı verilmedi. Native journal özeti
değişmedi; önceki APK korundu. UI-04 son görsel ekip kabulü açık.

### UI-04 tablet geri bildirimi · Oturuma devam, geri alma ve yeni oturum

- Ana ekranda **Oturuma devam et** birincil eylem. **Yeni oturum** aynı
  ekrandan filtreyi açıyor. Testte yeni liste ilk fotoğraftan başladı
  ve önceki inceleme kaydı veritabanında kaldı.
- Devam edilen incelemede **Tüm adayları iptal et** eylemi **Tüm adayları tut**
  onayını açıyor. Vazgeçme adayları korudu, onay adayları Tut olarak
  kaydetti. Galeri bildirimi onay penceresi açıkken simüle edildi.
- **Geri al** hedefi veritabanındaki karardan okunuyor. Kayıtlı incelemeden
  iki ardışık geri alma, sırasıyla son ve bir önceki fotoğrafı gösterdi.
- Flutter analiz, tam **854/854** bilgisayar testi ve SM-X610 / Android 16
  üzerinde **5/5** izole entegrasyon testi geçti. İzole testte native medya
  çağrısı 0. Normal APK tablette kuruldu. Normal uygulamada filtreye giriş,
  kayıtlı incelemeye devam ve onay penceresinden vazgeçme doğrulandı.
  Kayıtları değiştiren adımlar test fotoğraflarıyla çalıştı. Native
  günlük özeti korundu ve normal uygulama tekrar açıldı.

### UI-04 tablet geri bildirimi · Fotoğraf ekranı ve çöp kutusu eylemi

- Fotoğraf ekranında sağa kaydırma Tut, sola kaydırma Aday kararını kaydediyor.
  Ekran okuyucu eylemleri ve klavyede odaklı kartın ok tuşları aynı karar
  yolunu kullanıyor. Fotoğraf konumu görselde 6/12 biçiminde, ekran
  okuyucuda tam cümle olarak sunuluyor.
- Üst çubukta soldaki ev simgesi oturumu kaydedip Home'a dönüyor. Sağdaki
  sol kıvrımlı ok son uygun kararı geri alıyor. Aday incelemesinde geri alma
  eylemi kaldırıldı. **Çöp kutusuna taşı** aday sayısını ve sistem onayı
  adımını gösteren pencereyi açıyor. Normal APK için gerçek taşıma kapısı
  kapalı.
- Statik analiz temiz. Tam **853/853** bilgisayar testi ve SM-X610 /
  Android 16 üzerinde **5/5** izole entegrasyon testi geçti. İzole pakette
  native medya çağrısı 0. Normal APK kuruldu. Kayıtlı incelemede yeni
  çöp kutusu etiketi ve geri alma simgesinin kaldırıldığı doğrulandı.
  Native günlük özeti korundu ve normal uygulama tekrar açıldı.

### UI-04 tablet geri bildirimi · Filtre sonuçlarında beşli önizleme

- **İncelenecek fotoğraflar** önizlemesi beş sütunlu kare küçük
  görsellerle gösteriliyor. Son eksik sıra soldan hizalanıyor. Önizleme
  geniş ekranda sınırlı genişlikte ve görseller ekrana yaklaştıkça
  üretiliyor. Sonraki sayfa ve baştan yükleme akışları doğrulandı.
- Kare boyutları, beşli sıra, eksik son sıra, sonraki sayfanın konumu
  ve izin iptali testleri geçti. Statik analiz temiz. **854/854** Flutter
  testi ve **5/5** izole Android entegrasyon testi geçti. İzole pakette
  native medya çağrısı 0. Normal APK SM-X610 tablete kuruldu ve filtre
  ekranı açıldı. Native günlük özeti korundu.

### 15 Aralık 2026 — Toplu aday iptalinden sonra ana ekran

Toplu iptal kaydı başarılı olduğunda ana ekran açılıyor. Onaydan
vazgeçildiğinde veya kayıt başarısız olduğunda aday inceleme ekranı
açık kalıyor. Toplu iptalin başarılı kayıt tekrarı da ana ekrana dönüyor.
İnceleme ve devam senaryosunda adaylar Tut olarak kaydedildi; native
taşıma isteği sıfır kaldı.

Flutter analiz temiz, 25 hedefli test ve tam 854 Flutter testi geçti.
Android'in gerçek sınırlı fixture galeri kabul testi yeni akışa uyarlandı;
bu hedef bu turda çalıştırılmadı.

SM-X610 / Android 16 üzerinde ayrı `.eng27sandbox` paketindeki Flutter/SQLite
entegrasyonu **5/5 PASS**, widget failure **0**, native medya sınırı çağrısı
**0**. Devam edilen Review'da toplu iptalden vazgeçme iki adayı korudu;
onay, tüm kararları Tut olarak kaydetti ve Home'a döndü. Home'dan yeni oturum
açılabildiği de doğrulandı. Bu koşuda galeri ve izin portları sentetiktir.
Normal uygulamanın mevcut fotoğraflarıyla karar veya taşıma testi yapılmadı.

İlk Flutter test derlemesinin paket kimliği beklenen sandbox kimliğiyle
uyuşmadığı için kurulum öncesi durduruldu. Açık ve tırnaklanmış Gradle
parametreleriyle `assembleDebug -PgalleryCleanerSafetySandbox=true
-Ptarget=integration_test/android_mvp_synthetic_test.dart` derlemesi ve
`aapt` paket kontrolü geçti; ardından mevcut `eng27_safety_driver.dart`
kontratıyla ayrı test APK'sı çalıştırıldı. Normal `lib/main.dart` debug
derlemesi PASS; önceki APK yedeklenerek `adb install --user 0 -r` ile
güncellendi ve Home etiketleri doğrulandı. Normal native journal özeti aynı,
unresolved **0**; geçici USB ekran açık tutma ayarı başlangıçtaki **0**
değerine döndürüldü. Ürün oturumları ve fotoğraf izni korundu.

## 2026-12-15 · Swiss Modern × Everyday Blue UI redesign

Kapsam kullanıcı brief'i ve referans görselidir. Başlangıç `e516017`, ayrı çalışma
dalı `feature/ui-swiss-everyday-blue`; UI/test commit'i `b4d6be5`, gerçek emülatörde
bulunan dar aday düğmesi düzeltmesi `41a1fde`. Ana checkout ve mevcut telefon
uygulamasının kayıtları korunur. Remote push/main merge yapılmadı.

Windows'ta sabit SDK: Flutter **3.44.0**, Dart **3.12.0**. Flutter komutları aynı
SDK'nin `C:\src\flutter-eng05\bin\cache\dart-sdk\bin\dart.exe` ve
`C:\src\flutter-eng05\bin\cache\flutter_tools.snapshot` üzerinden çağrıldı;
PATH'teki başka SDK kullanılmadı. Android için Android Studio JBR kullanıldı.

| Gerçek komut / kontrol | Sonuç | Yerel kanıt |
|---|---|---|
| Redesign öncesi `flutter test` | **854/854 PASS** | `baseline-tests.log` |
| `flutter pub get --offline --enforce-lockfile` | **PASS**, lockfile değişmedi | `build/redesign/final-pub.log` |
| `dart run build_runner build` | **PASS**, DB generated farkı/şema değişimi yok | `build/redesign/final-build-runner.log` |
| `flutter gen-l10n` | **PASS**, ARB/TR/EN kaynakları tutarlı | `build/redesign/final-gen-l10n.log` |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | **PASS**, 280 dosya, 0 fark | Son kaynak üzerinde çalıştırıldı |
| `flutter analyze` | **PASS**, no issues, 12,3 sn | `build/redesign/final-flutter-analyze.log` |
| `flutter test --no-pub --reporter expanded` | **905/905 PASS**, son kaynak | `build/redesign/final-host-tests-delivery.log` |
| `dart tools/generate_design_tokens.dart --check` | **PASS** | Canonical JSON ve generated Dart eşit |
| `python -B -m unittest tools.test_audit_android_privacy -v` | **8/8 PASS** | Mevcut gizlilik regresyonları |
| Release manifest/backup/data-rules audit | **PASS**, forbidden permission 0, Internet 0 | `tools/audit_android_privacy.py` |
| `gradlew.bat :app:testDebugUnitTest --no-daemon` | **40/40 PASS**, failure/error 0 | `build/redesign/final-native-tests.log`, JUnit XML toplamı |
| Golden üretimi ve karşılaştırma | **25 PNG**, tüm karşılaştırmalar son 905 test içinde PASS | [Görsel harita](design/screens.md#görsel-kanıt-haritası) |
| sRGB kontrast hesabı | **32/32 PASS** | [Ölçüm](design/tokens/contrast.md) |
| Inter 4.1 OFL ve Türkçe karakter kontrolü | **PASS** | Üç TTF cmap'inde ÇĞİÖŞÜçğıöşü; yerel lisans uygulamada kayıtlı |

`CONTRIBUTING.md` temiz checkout üretim/format/analiz/test adımları uygulandı.
Paket sürümü, DB şeması, native taşıma protokolü ve üretim kapısı değiştirilmedi.
Flutter testleri Windows native DLL kilidi nedeniyle tek süreç halinde yürütüldü.

İlk hedefli UI denemeleri 59 PASS/17 FAIL ve 54 PASS/4 FAIL idi: eski metin/tek
sayfalı onboarding beklentileri güncellendi; salt okunur sonuç açıklaması
yükleniyor/hata durumlarına da geri kondu. İlk tam koşu 900 PASS/4 FAIL idi:
üç başlangıç metni ve yeni SDK ön kontrolünün eksik native mock'u düzeltildi.
Gizlilik testi hâlâ native hata ayrıntılarının sızmadığını denetler. Başarısız
loglar `root-tests-first.log`, `root-navigation-second.log`, `final-host-tests.log`
olarak `build/redesign/` içinde tutulur; sonraki 904 ve son **905** tam koşu PASS.

### Android UI ve veri koruma

Normal ürün APK kimliği **`test.gallerycleaner.gallery_cleaner`** olarak kaldı;
`aapt dump badging` ile doğrulandı. İzole `GalleryCleanerSwissUi` emülatörü Android
16 / API 36, `android-36.1` Google Play x86_64 imajından oluşturuldu. İki mevcut sentetik sahne bu temiz
emülatöre kopyalandı; fotoğraf okuma izni ADB ile yalnız UI kontrolü için seed edildi.
Bu adım gerçek izin penceresi kullanıcı kabulü değildir.

Gerçek Android galeri portunda toplam **2** erişilebilir fotoğraf, filtre sonucu
**2**, swipe'ta **1 aday + 1 sakla**, ardından **1 adaylı Review** görüldü.
Fotoğraf taşınmadı; native onay çağrısı başlatılmadı. Onboarding, permission,
Home, filtre, swipe, Review, boş geçmiş, ayarlar ve açık/koyu tema kontrol edildi.
Görsel incelemede İngilizce aday düğmesinin kelime bölmesi bulundu ve düzeltildi;
48 dp hedef korundu, TR/EN Review golden/regresyon grubu **24/24 PASS** oldu.

İlk emülatör açılışında sistem Wellbeing uygulamasının ANR penceresi göründü;
yalnız bu yeni emülatörde sistem uygulaması force-stop edilerek kapatıldı.
Bu bir Gallery Cleaner crash'i olarak raporlanmadı. Telefonun sistem ayarları
değiştirilmedi.

Telefona ayrı **Gallery Cleaner UI Preview** debug uygulaması (`.uipreview`)
kuruldu; APK `Download/GalleryCleaner-SwissBlue-Preview.apk` konumuna kopyalandı.
Bu yalnız yerel Gradle init script ile üretilen test varyantıdır; repository'deki
ürün applicationId, build.gradle ve manifest değişmedi. Otomasyon telefonda
fotoğraf izni istemedi veya kişisel galeriyle işlem testi yapmadı. Fiziksel
telefonda TR boş Geçmiş ekranı görsel olarak incelendi.

Mevcut asıl telefon uygulamasının eski native UNKNOWN kayıtları çözülmüş gibi
gösterilmedi. APK ve üç özel hedefin salt okunur snapshot guard'ı öncesinde ve
ayrı önizleme kurulumu sonrasında **PASS**: `matchesSnapshot=true`, 6 dosya,
`errorCount=0`. Asıl paket uninstall/clear/update edilmedi.

### Nihai Android teslim kaydı

- `flutter build apk --debug --no-pub --target lib/main.dart`: **PASS**, son
  kaynak `41a1fde`, 54,3 sn Gradle. Normal APK
  `build/redesign/gallery-cleaner-swiss-blue-debug.apk` (**176.183.252 byte**),
  Android arm/arm64/x86_64 içerir. Standart `build/app/outputs/flutter-apk/app-debug.apk`
  de aynı normal APK'ya geri kondu. Package ID **değişmedi**.
- Yalnız yerel `--init-script` ile ayrı `.uipreview` debug derlemesi: **PASS**.
  `aapt` doğru paket/etiketi doğruladı. Son APK
  `build/redesign/gallery-cleaner-swiss-blue-preview.apk`; fiziksel telefonda
  native journal yokluğu salt okunur doğrulandıktan sonra `adb install -r`
  **PASS**, Download kopyası da yenilendi. Veri temizleme yok.
- `flutter drive --no-pub --driver test_driver/mvp_acceptance_driver.dart --target
  integration_test/android_mvp_synthetic_test.dart -d emulator-5554`: **PASS**,
  gerçek Android Flutter/SQLite üzerinde **5/5**, `widgetFailures=0`,
  `outerBoundaryCalls=0`, `syntheticOnly=true`. Rapor
  `build/mvp-device/synthetic-response.json`, log
  `build/redesign/final-emulator-integration.log`. Onboarding/izin/filtre/swipe/undo,
  uygulama onayından vazgeçme, partial sonuç/geçmiş, UNKNOWN yeniden açılış ve
  salt okunur recovery, sonradan erişim kaybı/eksik fixture senaryoları geçti.
- Driver testleri ve çıkış kodu 0 olmasına karşın kapanışta önceki preview ID'sini
  emülatörden kaldırmayı deneyip nonfatal uyarı verdi; o paket emülatörde yoktu.
  Normal APK emülatöre **`install -r` ile geri kuruldu**, gerçek iki fixture,
  Review durumu ve koyu tema tercihi yeniden açılışta doğrulandı. Hiçbir telefon
  paketi bu cleanup adımının hedefi değildi.
- Son Review ekran görüntüsü yeniden çekildi: İngilizce eylem artık kelimeleri
  bölmüyor. `emulator-review-before-fix.png` ve `emulator-review.png` yerel kanıtta
  ayrı tutulur. `emulator-restored-home.png` kalıcılık kontrolüdür.
- Son telefon guard'ı: **PASS**, asıl paket APK ve özel kayıtları önceki
  snapshot ile aynı; 6 dosya, hata 0. Fiziksel cihazın sistem ayarları değiştirilmedi.

İlk preview build komutunda PowerShell'in tırnaksız `-Ptarget` ayrımı `.dart`
görev hatası verdi; tırnaklı argümanlarla düzeltildi. İlk telefon güncelleme
kontrolü ADB `exec-out` birleşik hata çıktısını kayıt sanıp kurulumu durdurdu;
sabit ABSENT/PRESENT çıktılı salt okunur kontrolle journal yokluğu doğrulandı ve
güncelleme yapıldı. Bu denemelerde uninstall/clear veya UNKNOWN retry yapılmadı.

### Sınırlar

25 golden yalnız sentetik fixture'lı Flutter ekranlarıdır. Android ekran
görüntüleri `build/redesign/screenshots/` içinde yereldir; kişisel medya repository'ye
eklenmedi. Fiziksel telefon tam galeri/swipe/native onay matrisi **NOT RUN**;
TalkBack insan testi, düşük RAM/gerçek büyük galeri profili **NOT RUN**.
iOS/Mac/Xcode doğrulaması **BLOCKED**. Bu UI teslimi mevcut yayın/mağaza/native
üretim kapılarını kapatmaz. [Tam rapor ve PR taslağı](design/UI_REDESIGN_REPORT.md).

## UI marka ek isteği — 15 Aralık 2026

Kapsam: dört fotoğraf yaprağının ortak vektör kaynağı, uygulama içi marka,
Android launcher/native açılış ve iOS simge/açılış varlıkları. Domain, DB,
izin ve taşıma protokolü değişmedi. Çalışma dalı `feature/ui-swiss-everyday-blue`;
başlangıç `cfd81f0`, uygulama commit'i `9882319`. Önceki 905 testlik tam UI koşusu
üstte tarihsel olarak korunur; bu ek değişiklik için tekrar çalıştırılmadı.

| Komut / kontrol | Sonuç | Kanıt (`build/redesign/`) |
|---|---|---|
| `flutter test --no-pub tools/generate_brand_assets.dart --dart-define=WRITE_BRAND_ASSETS=true --reporter expanded` | **1/1 PASS**, varlıklar üretildi | `brand-export-write.log` |
| `flutter test --no-pub test/app/swiss_entry_golden_test.dart --plain-name 'bundled splash' --update-goldens --reporter expanded` | **2/2 PASS**; açık/koyu iki golden yenilendi ve incelendi | `brand-splash-update.log` |
| `flutter test --no-pub tools/generate_brand_assets.dart test/app/swiss_entry_golden_test.dart --reporter expanded` | **18/18 PASS**, 13 giriş golden karşılaştırması dahil | `brand-focused-tests.log` |
| Renk kaynakları eklenen son `flutter test --no-pub tools/generate_brand_assets.dart --reporter expanded` | **1/1 PASS**; SVG/XML/PNG birebir, ölçüler/RGB ve adaptive güvenli alan doğrulandı | `brand-export-final-check.log` |
| `flutter analyze` | **PASS**, no issues, 11,3 sn | `brand-analyze.log` |
| Son generator ekinden sonra `dart analyze tools/generate_brand_assets.dart` | **PASS**, no issues | Terminal |
| `dart format --output=none --set-exit-if-changed lib/shared/branding/gallery_brand_glyph.dart lib/shared/widgets/gallery_brand.dart tools/generate_brand_assets.dart` | **PASS**, 3 dosya, 0 değişiklik | Terminal |
| `flutter build apk --debug --no-pub --target lib/main.dart` | **PASS**, Gradle 56,8 sn | `brand-android-build.log` |
| Yerel init script ile `.uipreview` / `:app:assembleDebug` | **PASS**, 41 sn | `brand-preview-build.log` |
| APK `aapt` + ZIP kontrolü | **PASS**; normal package aynı, 3 marka drawable ve 2 adaptive varyant paketlendi | `brand-apk-check.json` |
| XML/iOS katalog kontrolü | **PASS**, 12 XML parse; 19 iOS kaydı / 15 opak RGB PNG, 6 açılış varyantı | `brand-resource-check.json` |

Normal APK `build/redesign/gallery-cleaner-swiss-blue-debug.apk`:
**196.394.057 byte**. Ayrı arm64 önizleme APK'sı
`build/redesign/gallery-cleaner-swiss-blue-preview.apk`: **101.953.074 byte**.
Bu yolların önceki UI teslimindeki dosyaları yeni logolu APK ile yenilendi.
Standart `build/app/outputs/flutter-apk/app-debug.apk` normal ürün kopyasına geri kondu.
Android derlemeleri mevcut KGP/Gradle gelecek sürüm uyumluluk uyarılarıyla geçti;
bağımlılık yükseltmesi bu marka kapsamına eklenmedi.

Telefon teslimi: mevcut `.uipreview` native journal yokluğu doğrulandıktan sonra
`python -X utf8 -B ../install_swiss_preview.py --update-owned-preview` ile
`adb install -r`, Download kopyalama ve activity açılış isteği **PASS**.
`brand-phone-install.log` ve `phone-preview-result.json` yerel kanıttır.
Kurulu önizleme APK'sının SHA-256 değeri yeni derlemeyle eşleşti
(`brand-phone-verify.json`; özel dosya yolu/hash rapora yazılmadı).
Foreground kontrolünde beklenen dumpsys alanı bulunamadığı için bu kontrol
sonuçsuzdur; ekranın o andaki görünürlüğü doğrulanmış sayılmaz.
Asıl paket önce/sonra guard'ı **PASS**, `matchesSnapshot=true`, 6 dosya, hata 0.
Asıl uygulama update/uninstall/clear edilmedi; kişisel medyayla test yapılmadı,
fotoğraf izni istenmedi veya fotoğraf taşıma başlatılmadı.

iOS kaynak varlıkları güncellendi; Xcode derlemesi, simulator/gerçek iPhone
ve native açılış görünümü **BLOCKED** (Mac/Xcode yok). Android launcher/native
splash görselinin cihaz ekranında manuel incelenmesi **NOT RUN**; kaynak/golden
ve paket kontrolü bu manuel kontrol diye raporlanmaz. Yeni Kotlin/native iş
mantığı olmadığı için önceki 40 Kotlin ve 8 gizlilik testi tekrar çalıştırılmadı.

## UI buton aralıkları ve main teslimi — 16 Aralık 2026

PM, aynı `feature/ui-swiss-everyday-blue` dalında buton aralıklarının
düzeltilmesini, PR açılmasını ve kontrollerden sonra main'e merge edilmesini
açıkça istedi. Başlangıç `4b19007`; main tabanı `e516017`.

Eksik boşluklar izin ekranındaki yardımcı eylemler, aday incelemesinin
önceki/sonraki/geri ve hazırlama/düzenleme grupları, erişilemeyen adayın
tekrar dene/çıkar çifti ve fotoğraf listesinin devam/yenileme grubunda giderildi.
Onay, geçmiş temizleme ve ayar pencerelerinin alt alta geçen eylemleri de
`GalleryLayout.controlGap` (8 dp) kullanır. Callback, enablement, izin,
native onay ve UNKNOWN kilitleri değişmedi.

| Kontrol / gerçek komut | Sonuç | Yerel kanıt (`build/redesign/`) |
|---|---|---|
| Düzeltme öncesi `flutter test --no-pub test/app/swiss_entry_golden_test.dart --plain-name 'buttons keep separate touch areas' --reporter expanded` | **0 PASS / 2 FAIL**, yetersiz boşluk yeniden üretildi | `button-spacing-before.log` |
| Giriş + cleaning golden dosyalarında `flutter test --no-pub ... --update-goldens --reporter expanded` | **22/22 PASS**, beş ilgili PNG yenilendi; izin/Review görünümü incelendi | `button-spacing-goldens.log` |
| İlk `flutter test --no-pub --reporter expanded` | **906 PASS / 3 FAIL**, yeni dar ekran fixture'ları lazy satır oluşturulmadan arandı | `button-spacing-full-tests.log` |
| `flutter test --no-pub test/features/cleaning/review_screen_test.dart test/features/gallery/paged_filter_test.dart test/shared/gallery_components_test.dart --reporter expanded` | **39/39 PASS**, scroll adımları düzeltildi; boşluk/güvenlik beklentileri korundu | `button-spacing-focused-final.log` |
| Son `flutter test --no-pub --reporter expanded` | **909/909 PASS**, 25 golden karşılaştırması dahil, 1 dk 32 sn | `button-spacing-full-final.log` |
| `flutter analyze` | **PASS**, no issues, 17,1 sn | `button-spacing-analyze.log` |
| `flutter build apk --debug --no-pub --target lib/main.dart` | **FAIL (ortam)**, Google Maven metadata bağlantısında PKIX/SSL sertifika zinciri hatası; sertifika denetimi kapatılmadı | `button-spacing-build.log` |
| `gradlew.bat :app:assembleDebug --offline -Ptarget=lib/main.dart -Ptarget-platform=android-arm,android-arm64,android-x64 --no-daemon` | **PASS**, mevcut bağımlılık önbelleğiyle 57 sn; normal evrensel debug APK | `button-spacing-build-offline.log` |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver tools/generate_brand_assets.dart` | **PASS**, 282 dosya / 0 değişiklik | Terminal |
| `dart tools/generate_design_tokens.dart --check` | **PASS** | Terminal |
| `python -B -m unittest tools.test_audit_android_privacy -v` | **8/8 PASS** | Terminal |
| Release manifest/backup/data-rules audit | **PASS**, Internet/forbidden permission 0 | `tools/audit_android_privacy.py` |

Regresyonlar TR/EN, 320 px ve büyük yazı, aynı anda üç sayfalama düğmesi,
minimum 48 dp izin hedefleri, eksik fotoğraf retry ve 200% dialog taşmasını
gerçek widget dikdörtgenleriyle denetler. Testler yalnız sentetik fixture ve
bellek SQLite kullanır. İlk hatalı koşular gizlenmedi; günlükler korunur.

PowerShell'de Gradle `-P` argümanları bütünüyle tırnaklandı. Başarılı APK
`build/redesign/gallery-cleaner-swiss-blue-debug.apk` ve standart
`build/app/outputs/flutter-apk/app-debug.apk` konumlarına kaydedildi (176.195.064 byte).
Paket kimliği `aapt` ile normal ürün olarak doğrulandı; preview/sandbox
paketine dönüştürülmedi. Ağ sorunu için sertifika/truststore veya repo
bağımlılık sürümü değiştirilmedi. Mevcut KGP/Gradle gelecek sürüm uyarıları sürer.

Fiziksel Android'de bu ek aralık düzeltmesi **NOT RUN**; telefon APK'sı bu
adımda değiştirilmedi. iOS/Mac/Xcode **BLOCKED**. Önceki cihaz kabul kayıtları
bu yeni görsel değişikliğin cihaz testi olarak sunulmaz. GitHub CI/PR ve merge
durumu ilgili PR kaydından doğrulanır; zorunlu başarısız kontrol atlanmaz.

### PR #81 ilk uzak koşu ve golden ortamı

`f98f1e2`, [run 49867863386](https://github.com/cerentolunay/gallery-cleaner/actions/runs/49867863386):
Ubuntu `verify` kaynak üretimi/lockfile, format ve analizi geçti; host testleri
**885 PASS / 24 FAIL** oldu. Başarısızlıkların tamamı Windows'ta üretilen PNG
golden'ların Linux piksel karşılaştırmasıdır (yaklaşık %0,65–4,64 fark).
Bağımlı Android işi bu nedenle **SKIPPED**; bu koşu başarılı diye sunulmaz.
GitGuardian Security Checks **PASS**, altı commit'te secret saptanmadı.

Doğrulama işi referans host ile aynı Windows platformuna alınır; Android
native işi Ubuntu'da kalır. Bütün testler ve tam piksel karşılaştırması korunur.
PowerShell adımları harici komutların exit kodlarını denetler; SDK revision ve
üretim/lockfile kontrolleri sürer. [Teknik gerekçe ve kaynaklar](CI_DESIGN.md#ui-golden-ortamı--16-aralık-2026).
Yeni koşunun gerçek sonucu PR check/workflow kaydında takip edilir.

Yerel workflow doğrulaması **PASS**: PyYAML BaseLoader ile runner/shell ve
job yapısı, 10 PowerShell adımında AST parse ve `git diff --check` denetlendi.
Android job bloğu önceki commit ile byte bazında aynı kaldı. Dosya envanteri
main tabanına göre **157 yol** ile eşleşir. Bu statik kontrol uzak CI PASS
olarak sunulmaz; yeni Windows runner'ın gerçek sonucu beklenir.

## Oturum / aday inceleme / üst gezinme UX düzenlemesi — 17 Aralık 2026

PM'nin sekiz talebi `feature/ux-flow-simplification` yerel dalında uygulanır.
Başlangıç `5ea77d1`; `origin/main`/PR #81 merge'i `878bf6e` ile kaynak ağaçları
aynıdır. Değişiklikler [kapsam ve PR taslağında](design/UX_FLOW_SIMPLIFICATION.md)
listelenir. GitHub push, workflow/CI/CD, PR ve merge başlatılmadı.

Windows, Flutter 3.44.0 / Dart 3.12.0 kullanıldı. Aşağıdaki `flutter` komutları
`C:\src\flutter-eng05\bin\cache\dart-sdk\bin\dart.exe` üzerinden aynı SDK'nın
`flutter_tools.snapshot` dosyasına verildi; PATH'teki farklı SDK kullanılmadı.
Günlükler aktif worktree'nin `build/ux-*.log` dosyalarındadır.

| Gerçek kontrol | Sonuç | Kanıt |
|---|---|---|
| İlk `flutter analyze --no-pub` | **3 INFO**, PhotoCard'da üç if bloğu lint'i; süslü parantezlerle düzeltildi | İlk terminal çıktısı, 78,7 sn |
| İlk seçili 10 dosya: `flutter test --no-pub --reporter expanded ...` | **198 PASS / 1 FAIL**; TR testinde lazy aday satırı oluşmadan `.first` aranıyordu. Sabit tile anahtarına kaydırılarak düzeltildi | `ux-targeted-tests.log` |
| `flutter test --no-pub --update-goldens --reporter expanded` (Home, cleaning, üst menü golden'ları) | **9/9 PASS**; beş değişen ve dört yeni referans görseli | `ux-golden-update.log` |
| Yeni gesture/footer ile seçili altı dosya, `flutter test --no-pub --update-goldens --reporter expanded ...` | **84 PASS / 1 FAIL**; normal animasyonlu test başlangıç yüklemesinde sınırsız `pumpAndSettle` bekliyordu. Sınırlı frame bekleme ve gerçek fixture decode ile düzeltildi; animasyonlu gesture beklentisi korunur | `ux-focused-final.log` |
| `flutter pub get --offline` | **PASS**, bağımlılık ve lockfile farkı yok | `ux-pub-get.log` |
| `dart run build_runner build` | **PASS**, 22 sn; DB/generated kaynaklarında takip edilen fark yok | `ux-build-runner.log` |
| `flutter gen-l10n` | **PASS**, TR/EN anahtarları ve generated dosyalar güncel | Terminal |
| Son `flutter test --no-pub --reporter expanded` | **936/936 PASS**, güncel golden karşılaştırmaları dahil, 3 dk 3 sn | `ux-full-tests.log` |
| Son `flutter analyze --no-pub` | **PASS**, no issues, 17,4 sn | `ux-analyze-final.log` |
| `gradlew.bat :app:assembleDebug --offline '-Ptarget=lib/main.dart' '-Ptarget-platform=android-arm64' --init-script .../ui_preview.init.gradle --no-daemon` | **PASS**, 1 dk 14 sn, 132 görev; yerel UI Preview debug APK | `ux-apk-build.log` |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | **PASS**, 282 dosya / 0 değişiklik | Terminal |
| `dart tools/generate_design_tokens.dart --check` | **PASS** | Terminal |
| `python -B -m unittest tools.test_audit_android_privacy -v` | **8/8 PASS** | Terminal |
| `git diff --check` | **PASS**; Windows satır sonu bilgilendirmeleri hata değildir | Terminal |

Yalnız sentetik görseller, fake gateway ve bellek/geçici SQLite fixture'ları
kullanıldı. Yeni testler dikey/yatay hareket ayrımı, kısa/yukarı hareketin
karar oluşturmaması, normal/azaltılmış animasyon, üst menüde state/scroll
korunması, 320 px / %200 yazı ve TR/EN sabit bitirme düğmesinin gerçekten
tıklanabilir kalmasını kapsar. “Kaydet ve çık” REVIEW/cursor/adayları değiştirmez;
kapalı ürün kapısı prepare/native istek/journal oluşturmaz. Mevcut stale izin,
favori/kayıp görsel, çift onay ve UNKNOWN yeniden gönderim regresyonları sürer.

Manuel görsel incelemede üst menülü Home, koyu swipe, kapalı ürün Review ve
kısa açık-kapı fixture onayı PNG'leri kontrol edildi. Bunlar fiziksel cihaz
kabulü değildir. Bu düzenleme için gerçek Android cihaz testi **NOT RUN**;
telefon verileri veya APK'sı değiştirilmedi. iOS/Mac/Xcode **BLOCKED**.
Üretim `trashExecutionEnabledProvider` değeri **false** kalır.

APK paket kimliği `aapt dump badging` ile
`test.gallerycleaner.gallery_cleaner.uipreview` olarak doğrulandı. Takip edilen
Android application ID/signing yapılandırması değişmedi; yalnız mevcut yerel
init script ile ayrı debug önizlemesi derlendi. Mevcut Gradle/Kotlin gelecek
sürüm uyarıları sürer. `build/redesign/gallery-cleaner-swiss-blue-preview.apk`
güncellendi; paylaşılacak kopya ana çalışma klasöründeki
`build/phone-download/GalleryCleaner-Latest.apk` (131.919.687 byte).
Yanındaki `latest-apk.json`, dalı, commitlenmemiş UX kaynaklarını, boyutu ve
dosya hash'ini kaydeder; GitHub'a yüklenmez. Bu APK telefona kurulmadı.

### Ayrı commit'lerle gönderim talebi

PM, yerel teslimden sonra değişikliklerin repoya ayrı ayrı gönderilmesini
istedi. Üç kod commit'i oluşturuldu: `d384ecd` (inceleme/onay), `3057933`
(kaydırma/çıkış), `de657a0` (üst gezinme). Belgeler dördüncü commit'tir.
Test/golden'lar ilgili kod commit'ine alındı; iki ortak route/test dosyası
hunk bazında ayrıldı. Gönderim hazırlığında bütün kod ve PNG'lerin normalize
edilmiş içerik hash'leri önceki testli çalışma ağacıyla karşılaştırılır.
Bu, testleri her ara commit'te yeniden çalıştırıldığı iddiası değildir;
936/936 sonucu yukarıdaki birleşik son kaynak ağacına aittir.

Uzak `.github/workflows/ci.yml` tekrar okundu: `pull_request`, yalnız `main`
dalında `push` ve `workflow_dispatch` olayları vardır. Gönderim yalnız yeni
`feature/ux-flow-simplification` dalına yapılır; PR/merge/manual workflow
başlatılmaz. Önceki CI kullanmama talebi korunur.

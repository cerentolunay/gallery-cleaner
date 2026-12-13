# ENG-27 — Entegrasyon ve gizlilik kabulü

13 Aralık 2026. Issue [#28](https://github.com/cerentolunay/gallery-cleaner/issues/28),
dal `feature/eng-27`, taban `90198064d877dd3a2a81fb707e11a20d496596bc`
(PR #73). Bu kayıt önceki iki host senaryosunu genişletir; eski cihaz testlerini
yeni kaynakta tekrar çalıştırılmış gibi sunmaz. Ürün taşıma kapısı **false** kalır.

## Değişiklik ve güvenlik gerekçesi

`test/app/mvp_flow_test.dart`, gerçek uygulama/router/controller/use case ve
dosya SQLite ile beş akışı doğrular. Galeri/izin/native uçları sentetiktir.

| Senaryo | Beklenen ve doğrulanan davranış | Tasarım ekranı |
|---|---|---|
| İzin → filtre → karar/Undo → uygulama iptali → partial sonuç/geçmiş | İptalde native/journal 0; açık onaydan sonra doğru kalıcı sonuç ve tek istek | ONB, PER, HOM, FIL, SWP, REV, REV-CONFIRM, RES-PARTIAL, HIS |
| UNKNOWN → SQLite/yeni scope ile açılış → kontrol | Aynı sabit parti/öğelerle salt okunur reconcile; yeni taşıma isteği yok | RES-UNKNOWN, RES-RECOVERY |
| Gerçek varsayılan kapalı taşıma kapısı | Test false override etmez; sistem aksiyonu kapalı, capability/request/journal 0 | REV, REV-CONFIRM |
| UNKNOWN → izin denied → yeniden açılış → regrant | Result ve izin ekranında recovery korunur; ret sırasında yeni izin/native çağrısı ve değişen receipt yok; regrant yalnız mevcut partiyi doğrular | PER, RES-UNKNOWN, HOM |
| Önizleme sonrasında dışarıdan kaybolan aday | Bütün küme reddedilir; görünür alt küme gönderilmez, yeni journal yok, iki aday korunur | REV-CONFIRM, REV |

Yeni senaryolar mevcut ikisini korur. PhotoManager ve trash kanalları fail-closed
engellenir; uygulama hatayı yakalasa da sayaç/assertion ihlali başarısızdır.
Android hedefi yalnız beş `testWidgets` senaryosunu çalıştırır. Preferences'ın
normal `test(...)` adaptör kontrolleri host paketinde kalır: bunlar Flutter
integration binding'inin widget sonuç sayacına dahil kabul edilmez.

Driver her yanıtı benzersiz dosyaya kaydeder; eksik/bozuk rapor, beşten farklı
widget sayısı, widget hatası veya outer native ihlalini ayrıca reddeder.
`eng27_result_contract_test.dart` yakalanmış ihlal dahil beş negatif/pozitif
testle yanlış PASS ihtimalini korur. Önceki başarılı JSON yeni koşunun yerine
kullanılmaz. Ham native hata veya fotoğraf kimliği rapora eklenmez.

`privacy_boundary_test.dart` gerçek Android izin/galeri/trash adaptörlerine
yalnız uydurulmuş medya, yol, DB satırı ve native stacktrace canary'leri içeren
codec hataları verir. Typed failure/UNKNOWN ve tek çağrı yanında print,
debugPrint ve FlutterError gözlemlerinin özel ayrıntı taşımadığı doğrulanır;
orijinal hata handler'ları çağrılır ve geri yüklenir. Bu host tanı kontrolüdür,
fiziksel logcat veya bütün OS loglarının kabulü değildir.

## Ayrı Android uygulaması

Telefondaki eski uygulamada ilk salt okunur kontrolde 100 native UNKNOWN,
iki receipt ve sıfır pending DB operasyonu görüldü. Bu APK'nın değiştirilmesi
CONTRIBUTING gereği durduruldu. Yalnız debug için opt-in
`galleryCleanerSafetySandbox=true`, `.eng27sandbox` kimliği ve
`Gallery Cleaner ENG27 Test` adı eklendi. Normal applicationId/etiket korunur.

Yalnız şu hedefler kabul edilir:

- `integration_test/android_mvp_synthetic_test.dart`: fake medya/izin/native,
  gerçek Flutter/SQLite uygulama akışı; kişisel galeri sorgulanmaz.
- `lib/main_permission_probe.dart`: mevcut yalnız izin okuyan ekran; fotoğraf
  listelemez, thumbnail/orijinal dosya okumaz veya taşıma yapmaz.

ENG-19 ve ENG-27 sandbox bayrakları birlikte kullanılamaz. Sandbox için release/
profile varyantları kapalıdır; normal `lib/main.dart` hedefi reddedilir. Paket
kimliği `aapt dump badging` ile doğrulanmadan kurulum yapılmamalıdır. Eski
UNKNOWN kaydını temizlemek, değiştirmek veya yeniden göndermek bu izolasyonun
bir parçası değildir. Yeni test APK'ları **henüz kurulmadı**.

```powershell
android/gradlew.bat -p android :app:assembleDebug --offline --no-daemon '-PgalleryCleanerSafetySandbox=true' '-Ptarget=integration_test/android_mvp_synthetic_test.dart'
# APK'yı ayrı dosyada koru ve aapt ile tam .eng27sandbox kimliğini doğrula.
flutter drive --no-pub -d DEVICE_ID --driver test_driver/eng27_safety_driver.dart --target integration_test/android_mvp_synthetic_test.dart --use-application-binary build/eng27/integration-sandbox.apk
```

Driver komutu cihaz yetkisi olmadığı için **NOT RUN**. Yalnız son build çıktısı
ve onun gerçek exit kodu kanıttır; eski response veya ekran görüntüsü sayılmaz.

## Gizlilik ve backup politikası

`tools/audit_android_privacy.py` kaynak/birleşik XML ve isteğe bağlı, caller'ın
yalnız test uygulamasının UID'ine filtrelediği log girdisini salt okunur denetler.
Çıktı sabit boolean/sayaç JSON'udur; URI, kimlik, yol, ham hata/log satırı yoktur.
Eksik/bozuk XML, kaldırılmış dışlama veya yasak izin fail-closed olur.

Normal `processReleaseMainManifest` çıktısında INTERNET, MANAGE_MEDIA,
MANAGE_EXTERNAL_STORAGE ve WRITE_EXTERNAL_STORAGE bulunmadı. Manifest iki
backup kuralını bağlıyor; `gallery_cleaner_database` dizininin bütünü legacy,
cloud ve device-transfer dışında, dolayısıyla SQLite sidecar'ları da aynı
dizin politikası içinde. Bu, gerçek OS backup/restore veya ağ trafiği kanıtı
değildir. Debug INTERNET geliştirme kanalına izin verir; release için reddedilir.
Sekiz stdlib unittest ile negatif XML/log/izin ve çıktı gizliliği test edildi.
CI'a aynı testler ve kaynak manifest sözleşmesi eklendi.

## Gerçek komutlar ve sonuçlar

Flutter 3.44.0 / Dart 3.12.0, Windows. Paket/lockfile, Drift v1 ve ürün kodu aynı.

| Komut / kontrol | Sonuç |
|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS |
| Hedefli beş host E2E | 5/5 PASS, ilk koşu |
| Hedefli privacy boundary | 5/5 PASS |
| `flutter test --no-pub --reporter expanded` | **818/818 PASS**, 74 s test sayacı |
| `flutter analyze --no-pub lib test integration_test test_driver tools` | PASS, No issues found / 5,8 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | 254 dosya / 0 değişiklik |
| `python -B -m unittest tools.test_audit_android_privacy` | **8/8 PASS** |
| Normal debug APK; iki ENG-27 sandbox hedefi | PASS; aapt normal ve test kimliklerini ayrı doğruladı |
| Sandbox `:app:testDebugUnitTest` | **40/40 PASS**, XML: 29 core + 5 legacy + 6 gate; hata/skip 0 |
| `:app:processReleaseMainManifest` + privacy audit | PASS; release APK/signing çalıştırılmadı |
| Sandbox debug-only / yanlış normal hedef | PASS; release/profile görevleri yok, normal hedef beklenen guard ile reddedildi |
| `git diff --check`; korunan lib/pubspec/lockfile | PASS; içerik farkı yok |

İlk analyze gereksiz import nedeniyle FAIL oldu; import kaldırıldı, son analiz
temiz. İlk release manifest görevi `--offline` altında mevcut Maven bağımlılıkları
cache'te olmadığı için FAIL oldu; aynı görev ağ erişimiyle PASS oldu. Loglar
korunur; bu ara hatalar başarılı koşu gibi sunulmadı. İncelemede bulunan hardcoded
0 raporu ve normal test/teardown hatasının driver'a yansımama riski, gerçek sayaç
ve zorunlu sonuç kontratıyla cihaz kurulumu öncesinde düzeltildi.

APK SHA-256 (yalnız yerel debug artefact'ları):

- Normal: `44D26187D779DAD5E742A5AB36FFB73673A13F264CE2323352E1C153CAB97617`.
- Sentetik: `1472DCD78AC5DF630D1BBC307FDCA4F751FE129BCC2716A7B1506BC6653E9D48`.
- İzin probe: `E8217B1C97057387891D3E09F268B749F30C8E01DE868A54CD626E92ED9F21D0`.

Loglar ve APK'lar Git dışı `build/eng27/`, ilk komutlar `build-eng27-*.log` altında.

Kaynak commit'i `442594ec5202b58a81b8acf6a3349933872aecbd`, ayrı temiz checkout'ta
CONTRIBUTING sırasıyla tekrar doğrulandı: kilitli offline pub get PASS;
build_runner PASS / 54,4 s komut süresi; gen-l10n PASS; format 254 dosya /
0 değişiklik; analyze No issues found / 4,3 s; tam host **818/818 PASS** /
56 s test sayacı, 72,5 s komut süresi; token check exit 0. Python testleri
8/8 ve kaynak manifest audit'i tekrar PASS oldu. Generated/lockfile içerik
farkı yok; üç eşit generated dosyanın Windows LF/CRLF stat bilgisi yenilendikten
sonra cached/uncached diff ve status boş. Bu kanıtın sonraki commit'i yalnız
dokümanları günceller. Loglar `build/eng27/clean/` altında; bu tekrar cihaz
veya uzaktaki CI sonucu değildir.

## Fiziksel kabul matrisi ve açık işler

| Platform / senaryo | Durum ve sınır |
|---|---|
| Yeni ENG-27 / SM-A336E | **BLOCKED — USB unauthorized**; yeni suite/probe kurulumu ve cihaz testleri NOT RUN |
| Gerçek Android onay/iptal/busy/Activity yenilemesi | Önceki [ENG-19 telefon](eng19-lifecycle-recovery.md) ve [tablet](eng-19-android-acceptance.md) kaydı PASS; yeni ENG-27 full-app kabulü değildir |
| Gerçek izin iptali/limited, OS force-stop, uçak modunda uygulama, UID-filtreli logcat | Yeni ENG-27 koşusu NOT RUN; host fake/reopen bu sonuçların yerine geçmez |
| Android 11–12 / 13, başka üretici | NOT RUN — uygun cihaz yok |
| iOS limited/iCloud/VoiceOver | BLOCKED — bu Windows ortamında Mac/Xcode/cihaz doğrulaması yok; #8/#21 takip edilir |
| Gerçek OS backup/restore, fiziksel TalkBack/büyük metin | NOT RUN; statik politika/host widget kanıtı yerlerine geçmez |

Yeni cihaz koşusunda yalnız sandbox kurulmalı; USB yetkisi ve paket kimliği,
eski uygulama/journal'ın korunması, beş driver sonucu ve kendi UID'inin log
marker'ları doğrulanmalı. İzin probe'da başlangıç ret, sınırlı izin bayrağı,
OS iptali ve process yeniden açılışı ayrı kaydedilmeli; gerçek sistem seçicisi
ile ADB izin bayrağı birbirinin kanıtı sayılmamalı. Uçak modu ve telefonun diğer
geçici ayarları önce/sonra kaydedilip geri alınmalı. Fotoğraf taşıma bu yeni
ENG-27 suite'inin işlemi değildir.

Issue #28 ve UI-04 #50 açık kalır. CI/PR sonucu GitHub'dan ayrıca okunur; yerel
PASS uzaktaki CI veya insan APPROVE sonucu sayılmaz. Rollback test/config/araç
kodunu geri alır; uygulama verisi, native kayıt veya galeri temizlemez.

## Kaynaklar

- [Android debug applicationIdSuffix](https://developer.android.com/build/build-variants#application-id)
- [Android Auto Backup ve no-backup kapsamı](https://developer.android.com/identity/data/autobackup)
- [Flutter integration test](https://docs.flutter.dev/testing/integration-tests)
- Pinned SDK `integration_test_driver.dart`, `integration_test.dart` ve
  `flutter_tools/.../drive_service.dart`: prebuilt APK kimliği ve rapor sınırları.

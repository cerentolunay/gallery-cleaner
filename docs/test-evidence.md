# Test kanıtları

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

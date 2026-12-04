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

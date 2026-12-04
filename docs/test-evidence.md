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

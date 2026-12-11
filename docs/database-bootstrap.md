# ENG-12 — Yerel veritabanı bağlantısı

Issue #13 · feature/eng-12 · main tabanı `05c40ad`. ADR-002/003 ve DATABASE_DESIGN esas alınır. Bu teslim bağlantı, kod üretimi, FK ve yaşam döngüsü altyapısıdır; ürünün yedi tablosu, DAO, migration zinciri ve kalıcı cleaning/onboarding davranışı ENG-13/14/23/25 kapsamında kalır.

ENG-13 güncellemesi: aşağıdaki ENG-12 kabul/komut geçmişi korunur; boş şema artık `bootstrap_database.dart` / `BootstrapDatabase` içindedir. `app_database.dart` ürünün yedi v1 tablosunu içerir ve provider farklı ürün dosyasını açar. ENG-12 integration hedefi BootstrapDatabase kullanmaya devam eder. Güncel sınıf/dosya ve migration sözleşmesi [database-schema.md](database-schema.md) içindedir.

## Dosyalar ve sahiplik

- `lib/infrastructure/database/app_database.dart` ve üretilmiş `app_database.g.dart`: executor enjeksiyonu, boş bootstrap şeması, bağlantı başına FK açma/doğrulama ve desteklenmeyen migration'ı reddetme.
- `lib/infrastructure/database/database_connection.dart`: Android uygulamasına özel support dizini altında `gallery_cleaner_database/eng12_bootstrap.sqlite`; Drift background isolate bağlantısı. SQL/isolate debug logları açılmaz.
- `lib/app/database_providers.dart`: lazy uygulama-scope bağlantısı ve dispose ile kapatma. UI veya saf Dart domain katmanı DB/native API çağırmaz. Normal uygulama bu provider'ı henüz okumaz; kullanıcıya sahte kalıcı oturum davranışı sunulmaz.
- `build.yaml`: boş şemada kullanılmayan manager API üretimi kapalıdır; generated kod elle düzenlenmez.
- Android manifest ve iki XML backup kuralı; `test/infrastructure/database/`, `integration_test/android_database_test.dart` ve cihazdaki sonucu toplayan `test_driver/eng12_database_driver.dart`.

## Bootstrap ve ilk ürün şeması

Drift şema sürümü pozitiftir; bu iskelet sürüm1 olarak yalnız **ayrı bootstrap dosyasını** açar. ENG-13'ün ilk ürün şemasını sürüm1 ile oluşturma planını korumak için ürün DB'si farklı sabit adla açılmalıdır. Boş bootstrap dosyasına aynı sürüm numarasıyla ürün tabloları eklenmez. Bootstrap dosyası ürün verisine dönüştürülmez veya migration hatasını gizlemek için silinmez.

Şu an farklı bir `user_version` ile karşılaşılırsa açılış `StateError` ile durur. Upgrade/downgrade otomatik DROP, reset veya dosya silme yapmaz. V2 sentetik fixture'ın v1 açılışında reddedilip kayıt/sürümünün korunması test edilir. Gerçek ürün migration'ları ENG-13'te ayrıca tasarlanıp test edilmelidir.

`beforeOpen`, transaction dışında `PRAGMA foreign_keys = ON` çalıştırır ve sonucu1 değilse açılışı durdurur. In-memory test şeması yalnız test dosyalarındadır; kişisel medya, BLOB, EXIF, OCR veya fotoğraf dosya yolu saklanmaz.

## Bağımlılıklar ve SDK doğrulaması

Flutter 3.44.0 / Dart 3.12.0 korunur; mevcut paket sürümleri yükseltilmez, dependency override eklenmez. Normal pub solver ile çözülen doğrudan pinler:

| Paket | Pin | Doğrulanan lisans |
|---|---|---|
| drift | 2.36.0 | MIT |
| drift_flutter | 0.3.1 | MIT |
| path_provider | 2.1.6 | BSD-3-Clause |
| drift_dev | 2.36.0 | MIT |
| build_runner | 2.15.1 | BSD-3-Clause |

Flutter'ın `meta 1.18.0` pini nedeniyle daha yeni build_runner/analyzer kombinasyonu kullanılamaz; 2.15.1 ile analyzer13.0.0 çözülür. Kilitli sqlite3 **Dart paketi** 3.5.2'dir; bu sayı SQLite engine sürümü değildir. Yeni transitif bağımlılıklar lockfile'dadır; uygulamanın mevcut pinleri korunur. Lisanslar indirilen pinli paketlerin LICENSE dosyalarından kontrol edildi. Drift'in native-assets desteği kullanılır; ayrıca eski SQLite/SQLCipher binary paketi veya şifreleme kurulumu eklenmez. Transitif `+eol` geçiş paketleri şifreleme garantisi oluşturmaz.

## Yerel kayıt ve backup politikası

Android support dizini uygulamanın filesDir alanıdır. Bütün `gallery_cleaner_database` alt dizini, DB/WAL/SHM/journal dahil, hem legacy `fullBackupContent` hem Android12+ `cloud-backup` ve `device-transfer` kurallarından çıkarılır. SQLite varsayılan olarak şifreli değildir; özel dizin ve backup exclusion şifreleme iddiası değildir.

XML/referans/dizin eşlemesi otomatik kontrol edilir ve Android build ile derlenir. Gerçek backup/restore taşıması henüz NOT RUN; platform regresyonunda ayrıca doğrulanmalıdır. Galeriye, izinlere veya mevcut ENG-06 trash journal'ına dokunulmaz.

Üretim opener'ı şimdilik **Android** için açıktır. iOS'ta DB dizinine backup exclusion eklenip Mac/Xcode/gerçek cihazda doğrulanana kadar opener dosya oluşturmadan UnsupportedError verir. Enjekte edilen in-memory executor platformdan bağımsız test edilebilir; bu durum iOS native kabulü değildir. Önceki PM iOS erteleme kararı korunur.

## Doğrulama

```powershell
flutter pub get --enforce-lockfile
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test integration_test test_driver tools/generate_design_tokens.dart
flutter analyze --no-pub
flutter test --no-pub test --reporter expanded
flutter build apk --debug --no-pub --target integration_test/android_database_test.dart
# Yalnız fiziksel Android cihazı hazır olduğunda ve pending/UNKNOWN native işlem yoksa:
adb -d install -r build/app/outputs/flutter-apk/app-debug.apk
# Sonuç Success değilse dur; uninstall veya clear fallback kullanma.
adb -d shell am start -S -n test.gallerycleaner.gallery_cleaner/.MainActivity
# Yalnız kendi uygulama PID'sinin VM portunu host'a forward et.
# Forward edilmiş VM adresini özel olarak ENG12_VM_SERVICE_URL değişkenine al; paylaşma.
flutter drive --no-pub --driver=test_driver/eng12_database_driver.dart --target=integration_test/android_database_test.dart --use-existing-app=$env:ENG12_VM_SERVICE_URL --keep-app-running -d DEVICE_ID
# Sonunda yalnız bu test için açılan forward'ı kaldır; geçici telefon ayarlarını geri al.
```

`--delete-conflicting-outputs` kullanılmadı; yeni generated dosyada çakışma yoktu. Gelecekte çakışma olursa önce diff/dosya sahipliği incelenir. Testte açılan fixture dosyaları yalnız bilinen geçici DB/sidecar adlarıyla temizlenir; recursive silme yapılmaz.

Android integration testi sadece ayrı bootstrap DB'de sabit sentetik fixture yazar; bağlantıyı kapatıp yeniden açarak aynı kaydı ve FK durumunu doğrular. Fixture tablo/kaydı bu ayrı cihaz DB'sinde kalır; host testlerinin geçici dosya temizliği cihazda uygulanmaz. Fotoğraf izni istemez, galeri okumaz ve medya silmez. Uygulama verisini korumak için uninstall/clear yapılmaz; bekleyen/UNKNOWN native işlem varsa kurulum durur. Açık `adb install -r` ve zaten çalışan uygulamaya bağlanan `--use-existing-app` akışı, araçların kurulum hatasında uninstall fallback'ine girmesini önler.

10 Aralık 2026'da Samsung SM-A336E / Android16 API36 üzerinde cihaz testi **PASS**: host driver exit0 / `All tests passed.`, 8,5 saniye. Özel DB dosyasının varlığı ve ENG-06 journal'ının değişmeden kaldığı doğrulandı. Yalnız teste ait port forward kaldırıldı, geçici USB'de açık kalma ayarı geri alındı. Gerçek cihazda FK ayarı1 doğrulandı; orphan reddi host testindedir, process-death/backup transport bu testte yapılmadı. Gerçek komutlar ve PASS/FAIL/NOT RUN/BLOCKED ayrımı [test kanıtında](test-evidence.md) bulunur.

## Teknik kaynaklar

[Drift kurulum](https://drift.simonbinder.eu/setup/), [native-assets/background bağlantı](https://drift.simonbinder.eu/platforms/vm/), [migration/FK](https://drift.simonbinder.eu/migrations/api/), [generator ayarları](https://drift.simonbinder.eu/generation_options/), [Android backup sözleşmesi](https://developer.android.com/identity/data/autobackup). Paket sürümü/SDK koşulları pub.dev sürüm metadata'sı ve yerel pinli kaynak/lockfile ile doğrulandı; rehberdeki en yeni sürümler körlemesine alınmadı.

## PR teslimi

[PR #60](https://github.com/cerentolunay/gallery-cleaner/pull/60), Closes #13. Drift bağlantı iskeleti, uygulama-scope sahipliği, özel Android DB dizini ve backup exclusion eklendi. Bağlantı başına FK etkinleştirilir; desteklenmeyen şema sürümü veri silmeden reddedilir. Ürün tabloları ENG-13'e bırakıldığı için ayrı bootstrap dosyası kullanılır. Sentetik in-memory/file-backed testler insert/read, FK, close/reopen ve sürüm reddinde veri korumayı kapsar. Android16/API36 fiziksel cihazında DB açılışı, sentetik kayıt, close/reopen ve FK ayarı PASS; bağımsız temiz checkout'ta kod üretimi/analiz ve 265/265 host testi PASS, normal/integration APK build PASS. Gerçek backup taşıması NOT RUN, iOS native doğrulaması BLOCKED; iOS opener dosya oluşturmadan kapalı kalır. UI/domain/galeri/native silme davranışı değiştirilmez. Ayrıntılı sonuçlar test-evidence.md içindedir. Rollback altyapı kodunu geri alır; mevcut kullanıcı DB veya medya silinmez. PM bu kabul kanıtıyla commit/push, PR, merge ve issue kapanışını onayladı.

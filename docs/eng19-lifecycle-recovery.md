# ENG-19 — lifecycle ve fixture kurtarma düzeltmesi

12 Aralık 2026. Dal `fix/eng19-lifecycle-recovery`, taban `2466af8` (PR #71).
İlgili iş [#20](https://github.com/cerentolunay/gallery-cleaner/issues/20).
Bu kayıt yalnız Android köprü/test harness kapsamındadır; ürünün toplu taşıma
kapısını veya yayın kapısını açmaz.

## Bulgular ve değişiklik

Önceki harness, ilk native isteğin asenkron preflight'ı sürerken ikinci busy
cevabını bekleyip Activity'yi hemen yenileyebiliyordu. Launcher'a henüz
ulaşılmadığında saved operation bulunmaması ve UNKNOWN oluşması mümkündü.
Yeni debug hook önce sabit operationId ile kurulur; yalnız eşleşen native
launcher döndükten ve host Activity `onPause` aldıktan sonra bir kez tüketilir.
Yeni Activity hook'u yeniden kurmaz. Launch hatası hook'u temizler; kalıcı
UNKNOWN kaydı korunur. Üretim request/reconcile sonucu politikası değiştirilmedi.

Eski katalog yükleme, her seferinde medyanın hâlâ okunabilir ve içerik hash'inin
doğru olmasını istiyordu. Bu koşul yeni bir istek için gereklidir; mevcut,
artık görünmeyen medyanın kurtarma kaydını okumak için uygun değildir.

- `catalog`, yalnız private sabit referansları ve operationId şemasını doğrular;
  medya oluşturmaz, taşımaz veya canlı medyanın mevcut olmasını gerektirmez.
- Başlangıçta bu salt okunur yükleme yapılır; aynı iş için ayrıca yükleme düğmesi
  vardır. Mevcut operation, açık reconcile yapılana kadar yeni isteği kapatır.
- Yeni istek `validate` ile albüm/MIME/ad ve orijinal-byte hash kontrolünü tekrar
  yapar; doğrulanan referanslar eldeki snapshot ile aynı olmalıdır. Doğrulama
  sürerken çift çağrı, katalog değiştirme ve yükleme yeni istek oluşturamaz.
- Başarısız yeniden yükleme eski referanslarla etkin bir onay bırakmaz.
- `inspect_eng19_fixtures.py` yalnız private katalogdaki 100 sayısal kimliği
  filtreleyen salt okunur tanı aracıdır. Ham provider hatası, medya kimliği,
  dosya adı/yolu veya içerik çıktılamaz.

## Eski 100 UNKNOWN kaydının anlamı

Kullanıcı önceki 100 fixture'ı telefonun Galeri uygulamasından çöp kutusuna
taşıdığını bildirdi. Images ve Files koleksiyonlarında yalnız eski sabit
referanslar, `QUERY_ARG_MATCH_TRASHED=MATCH_INCLUDE` ile sorgulandı: ikisinde de
**0 satır** döndü. Bu, shell kimliğindeki bir gözlemdir; dosyaların kalıcı
silindiği veya Galeri'nin iç uygulamasının nasıl çalıştığı sonucunu kanıtlamaz.
Uygulamanın kendi reconcile sonucu da **100 UNKNOWN** kalır.

Görünmezlik SUCCESS/CANCELLED kanıtı değildir. Bu kayıtlar silinmedi,
değiştirilmedi veya yeniden request edilmedi. Ürün kurtarma politikası bu
belirsizliği korur. Başka Galeri uygulamasından taşıma, native onay testinin
yerini tutmaz; eski kimlikler yerine yeni kimlik yazılmaz.

## Ayrı cihaz test uygulaması

Eski APK'yı UNKNOWN varken değiştirmemek için opt-in debug sandbox vardır:
`test.gallerycleaner.gallery_cleaner.eng19sandbox`, görünen ad
`Gallery Cleaner ENG19 Test`. Normal applicationId, namespace ve görünen ad
korunur. Sandbox yalnız probe hedefini kabul eder; diğer build type'lar
oluşturulmaz. Release/signing derlemesi çalıştırılmadı.

```powershell
android/gradlew.bat -p android :app:assembleDebug --offline --no-daemon '-PgalleryCleanerFixtureSandbox=true' '-Ptarget=lib/main_android_trash_bridge_probe.dart'
```

APK kimliği `aapt dump badging` ile doğrulanmadan kurulum yapılmaz. Eski ve yeni
paketlerin private alanları ayrıdır. Bu izolasyon üründe UNKNOWN kapısını açma
veya eski istekleri otomatik tekrar etme yolu değildir. Yeni uygulama yalnız
kendi ürettiği, kendi private kataloğundaki yeni 100 fixture'ı kullanır.

SM-A336E / Android 16 / API 36: kurulum öncesi/sonrası eski native journal'ın
tam byte özeti ve eski APK'nın update bilgisi aynı kaldı. Sandbox'ta yalnız
selected-media izin bayrağı ADB ile verildi; kişisel medya seçilmedi veya
enumerate edilmedi. Bu kurulum adımı gerçek izin seçicisi kabulü sayılmaz.

## Doğrulama

Flutter 3.44.0 / Dart 3.12.0 / Windows. Paket sürümü, lockfile, Drift v1 şeması
ve ürün `trashExecutionEnabledProvider=false` değişmedi.

| Komut / kabul | Gerçek sonuç |
|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS |
| Üç ENG-19 unit/widget test dosyası | 16/16 PASS |
| `flutter test --no-pub --reporter expanded` | 802/802 PASS; 56 s |
| `flutter analyze --no-pub` | PASS; 7,8 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | 250 dosya / 0 değişiklik |
| Normal ve probe `flutter build apk --debug --no-pub --target ...` | PASS; normal paket adı/etiketi korundu |
| `android/gradlew.bat -p android :app:testDebugUnitTest --offline --no-daemon` | 32/32 PASS; 0 failure/error/skip |
| Sandbox debug build / `aapt dump badging` | PASS; ayrı applicationId ve test etiketi |
| Sandbox `:app:tasks --all` | Debug görevi var; assembleRelease/bundleRelease yok |
| Sandbox normal `lib/main.dart` hedefiyle task sorgusu | Beklenen ret; guard PASS |
| Uygulama içi Keep fixtures | PASS; 0 native receipt |
| Gerçek Android Reddet + busy | PASS; 100 CANCELLED / 0 UNKNOWN; eşzamanlı ikinci istek busy |
| 60 s Dart timeout ardından geç sistem iptali | PASS; yeniden request olmadan reconcile 100 CANCELLED |
| Gerçek Activity yenilemesi sırasında sistem iptali | PASS; aşağıdaki native örnek kanıtı |
| Gerçek uygulama + Android sistem onayı | PASS; yeni 100 fixture için 100 SUCCESS / 0 UNKNOWN; ikinci istek busy |
| Terminal işlem sonrası OS force-stop / yeniden açılış | PASS; yeni süreç, otomatik katalog yükleme ve salt okunur reconcile 100 SUCCESS / 0 UNKNOWN |
| Yeniden açılışta idempotency | PASS; native receipt sayısı 5 → 5, katalog ve journal byte özeti aynı, yeni sistem penceresi yok |
| Test sonunda telefon ayarı | PASS; geçici `stay_on_while_plugged_in` ayarı 0'a geri alındı ve okundu |

Activity testi: Android'in `Activity.dump()` çıktısındaki instance kimliği
yalnız bellekte karşılaştırıldı. Sistem penceresi açık ve 100 öğe pending iken
instance değişti; süreç aynı kaldı. Geri dönünce katalog otomatik 100 referansla
yüklendi, test switch'i sıfırlandı ve mevcut işlemin reconcile sonucu
**100 CANCELLED / 0 UNKNOWN** oldu. Kimliğin kendisi yayımlanmadı.

Son onay denemesinde kullanıcı yalnız yeni 100 fixture için uygulama ve Android
onaylarını verdi. Native kayıt ve ekranda **100 SUCCESS / 0 UNKNOWN** doğrulandı.
Sandbox'ın bütün kayıtları terminal olduktan sonra yalnız bu paket force-stop
edildi. Yeni süreç aynı kataloğu otomatik yükledi; açık salt okunur reconcile
aynı başarıyı döndürdü. Beş native kayıt, journal ve katalog byte özeti değişmedi.
Eski uygulamanın iki native kaydı da byte bazında aynı kaldı; eski 100 UNKNOWN
korunur. Bu terminal yeniden açılış, sistem penceresi açıkken process death veya
ürünün DB/oturum kurtarma kabulü değildir.

İlk lifecycle gözlem assertion'ı cihazın `wm_relaunch_*` event logları boş
olduğu için FAIL oldu; o denemenin native sonucu 100 CANCELLED idi. Sonraki
yerel gözlem yardımcısındaki stdout kodlaması hatası da düzeltildi, açık sistem
isteği Reddet ile sonuçlandırıldı. Bunlar başarılı koşu diye gizlenmedi; son
koşu native Activity instance değişimini doğrudan doğrular. İlk analyze'daki
tek braces lint'i düzeltildi. İlk sandbox komutunda PowerShell tırnaklaması
hedefi böldü; guard derlemeyi durdurdu, doğru tırnaklı komut PASS oldu.
Terminal yeniden açılış yardımcı script'inin ilk iki kontrolü asenkron PID/ön
plan hazır olmadan assertion verdi; hazır olma beklemesi eklenen son koşu bütün
assertion'ları geçti. Bu ara hatalar native taşıma isteğini tekrarlamadı.

Kurulu SDK imajıyla ayrı boş emülatör de denendi; ADB unauthorized nedeniyle
kabul testi çalıştırılamadı. Geçici emülatör/kontrol süreçleri kapatıldı.
Emülatör için native test PASS iddiası yoktur.

Loglar ve yalnız sayısal/boolean cihaz raporları Git dışındaki
`build/eng19-recovery/` ve `build-eng19-*.log` altındadır. Eski paket UNKNOWN
içerdiği sürece onun APK'sı değiştirilmez. iOS, gerçek ürün orkestrasyonu,
diğer Android sürüm/üreticileri, process-death-during-prompt ve yayın kabulü
bu Android probe doğrulamasından çıkarılamaz.

Yerel APK SHA-256:

- Normal debug: `776a758ac0ed13b5be2b983520941d53eb8e0250ad594b083efdf1f1bd72b619`.
- Sandbox debug: `c71823035f8a30b9ce71ddd3eee76d62fe58f06a43f0e52532fe392515792be9`.

Normal APK eski paketin üzerine kurulmadı. Ayrı test uygulaması ve kendi terminal
kanıtları cihazda korundu. ENG-21/22 ürün orkestrasyonu/kurtarma, iOS ve yayın
kapıları bu kabul ile kapanmaz. CI ve PR sonucu GitHub üzerinde ayrıca kaydedilir.

### Bağımsız temiz checkout

Ürün/test commit'i `5e0bb810d2d47e4602b7b9e867d6dea84fbb58aa` ayrı detached
worktree'de CONTRIBUTING sırasıyla doğrulandı: kilitli offline pub get PASS;
`dart run build_runner build` PASS (66,2 s); `flutter gen-l10n` PASS; format
250 dosya / 0 değişiklik; analyze **No issues found** (17,2 s); tam host
**802/802 PASS** (test sayacı 73 s, komut toplamı 92,2 s); design token
`--check` exit 0. Generated kaynak/lockfile içerik farkı yok; üç generated
dosyanın yalnız LF/CRLF stat bilgisi yenilendi ve cached/uncached diff ile
status boşluğu doğrulandı. Loglar `build/eng19-clean/` altında korundu.
Sonraki teslim commit'i yalnız bu doğrulama kaydını günceller.

## Kaynaklar ve sınırlar

- [Activity Result: yeniden yaratılmada callback ve ek durum](https://developer.android.com/training/basics/intents/result)
- [MediaStore ve QUERY_ARG_MATCH_TRASHED](https://developer.android.com/reference/android/provider/MediaStore#QUERY_ARG_MATCH_TRASHED)
- [Android debug applicationIdSuffix](https://developer.android.com/build/build-variants#application-id)
- Yerel Android 36 `Activity.java`, `Activity.dump()` instance kimliği çıktısı.

Rollback kodu geri alır; native receipt veya medya temizlemez. Sandbox ayrı
bir test uygulamasıdır. Eski UNKNOWN'ların çözümü için kanıt gereklidir; bu
PR'da journal reset/abandon veya kalıcı silme eklenmemiştir.

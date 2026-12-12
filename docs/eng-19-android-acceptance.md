# ENG-19 — Güncel main üzerinde Android kabulü

12 Aralık 2026; issue [#20](https://github.com/cerentolunay/gallery-cleaner/issues/20).
İlk taban main `2466af867922aa2de3ac263f4a0206c843ee02d4` (PR #71).
Teslimde son main `0f13a4c` (PR #72) ayrıca alınıp çakışmalar çözüldü.
Bu kayıt, önceki telefon/snapshot tesliminden ayrıdır: cihaz Samsung SM-X610
Android 16 / API 36 tablettir. Önceki ENG-16–18 kabul kanıtları korunur.

## Güvenli başlangıç

- ADB yetkisi doğrulandı; eski ENG-06 journal pending=false/status=success.
- Yeni köprü makbuz dizini başlangıçta yoktu; bekleyen üretim işlemi yoktu.
- Okuma izni önceki beş ENG-05 fixture ile limited; tam galeri izni verilmedi.
- Kullanıcı yalnız yeni 100 sentetik ENG-19 görseli için ayrıca test onayı verdi.
  Android'in sistem iptal/onay düğmeleri kullanıcıya bırakıldı.
- Debug yardımcı yalnız kendi ürettiği 100 cyan/magenta PNG'yi, özel katalog,
  ayrılmış albüm, MIME ve orijinal byte hash kontrolüyle kullanır. Kişisel medya
  enumerate edilmez; medya kimlikleri/URI/path/ham exception kayda alınmaz.
- Yalnız adb install -r kullanılır. Uninstall, app-data clear veya journal silme
  fallback'i yoktur. Belirsiz native işlem varken APK değişimi engellenir.

## İlk tablet snapshot'ının gerçek sonuçları (ed47b24 öncesi kaynak)

| Kontrol | Sonuç |
|---|---|
| Güncel main codegen/l10n/analyze | PASS; analiz sorun yok |
| Güncel main tüm host testleri | 792/792 PASS |
| Uygulama içi Keep fixtures | PASS; native kayıt 0, sistem isteği yok |
| İlk Android sistem iptali | PASS; 100 CANCELLED, 0 UNKNOWN, kalıcı callback |
| Eşzamanlı ikinci istek | PASS; Concurrent request: busy |
| 60 s Dart zaman aşımı | UNKNOWN gösterdi; tekrar istek gönderilmedi |
| İptalden sonra açık read-only reconcile | PASS; 100 CANCELLED, 0 UNKNOWN |
| İlk callback düzeltmesi Kotlin testleri | 29/29 PASS |
| Fiziksel kimlik ve launch-aware lease testleri | 35/35 PASS |
| Hatalı double sürüm regresyonu | Önce FAIL; int doğrulaması sonrası 18 kanal testi PASS |
| Son kaynak tüm host/native analiz ve APK | 794/794 host, 35/35 Kotlin PASS; analiz temiz; iki APK PASS |
| Activity recreation + sistem iptali | PASS; aynı process, yeni ekran; 100 CANCELLED, 0 UNKNOWN |
| 100 öğelik sistem onayı/IS_TRASHED | PASS; 100 SUCCESS, 0 UNKNOWN; ikinci istek busy |
| Normal APK'ya dönüş/ayarların geri alınması | PASS; önceki 5 fotoğraflık oturum ve limited izin korunuyor |

Bu Android köprü kabulü tamamlandı; son birleşik commit doğrulaması aşağıdadır. API<30 fiziksel cihaz,
başka üretici, gerçek OS-process-death-during-prompt ve iOS bu koşuda NOT RUN /
BLOCKED kalır. Fake/core testleri bu cihaz kabullerinin yerine geçmez.

Loglar Git dışında `build/eng19-current/` altındadır. Bir test hatası veya yarım
kalan komut başarılı diye sunulmaz; ilk yeni kanal testi hatası korunmuştur.
PowerShell'in yerel betik execution-policy engeli kurulumdan önce durdu;
yalnız child süreçte Bypass kullanıldı, bilgisayarın kalıcı politikası değişmedi.
İlk no_backup okumasında dizin yoktu; üst dizinden yokluğu doğrulandı.

Ürün taşıma kapısı kapalı kalır. Yeni native kontrol, bitmiş/yayıma hazır ürün
veya bütün Android cihazlarda 100 öğe garantisi olarak sunulmaz.
## Kalıcılık, son durum ve kapsam sınırı

Terminal native makbuzlar: 2 iptal + 1 başarı, 0 unresolved; üç callback kalıcı.
Son iki işlemde bütün 100 öğenin fiziksel kimliği kaydedilmiş. İlk iptal,
identity alanı eklenmeden önceki APK ile yapıldı; eski terminal receipt'in yeni
APK tarafından korunması ve dönmesi ayrıca doğrulandı.

Gerçek force-stop ve yeni process açılışından sonra hash doğrulamalı aynı katalog
ile read-only reconcile **100 SUCCESS / 0 UNKNOWN** döndürdü; yeni sistem
penceresi veya native kayıt oluşmadı. Bu, prompt sırasında process kill değildir.
Native receipt özeti süreç açılışından ve normal APK'ya dönüşten önce/sonra aynı:
`75213B0E9021040CD19D77E350751821E3FAB12D02C80E16145D71E0A4893D5F`.
Eski ENG-06 journal hash'i başlangıçla aynı; eski journal'a yazılmadı.

Normal lib/main.dart APK veriler korunarak geri kuruldu. Yeni main'in tek seferlik
bilgilendirme ekranından Devam ile ana ekran açıldı; eski oturum 5 fotoğraf ve
4. konum bilgisiyle korundu. Selected-media granted=true, READ_MEDIA_IMAGES=false;
tam galeri erişimi verilmedi. stayAwake=0, fontScale=1.0, rotation=0 ve
accelerometerRotation=0 başlangıçla aynı. TalkBack kapalı bırakıldı.

Test APK SHA-256:
`85A693744DB50D2276162087317D894B39EFF9AA03F884717E087A82AE91E89E`.
Geri kurulan normal APK SHA-256:
`CA91A0C2B5F3FC060BBA9DB3678385A847C075B4693F2830C4A55D2CF9A577CA`.
Bu artefact'lar son native/Dart kaynağını içerir; sonraki belge değişiklikleri
APK kaynaklarını değiştirmez. Yerel build klasörü Git'e eklenmez.

Normal uygulama açılışı tamamlanmadan yapılan ilk UI-helper çağrıları foreground
korumasında durdu; başka uygulama ekranı okunmadı veya tıklanmadı. Açılış sonrası
aynı adımlar başarıyla tamamlandı. İlk yeni double-version regresyonu 17 PASS /
1 FAIL verdi; int kontrolü sonrası 18/18 PASS. Fail logu korunur.

GitHub teslimi [PR #73](https://github.com/cerentolunay/gallery-cleaner/pull/73) üzerinden izlenir.
## Son main entegrasyonu ve bağımsız temiz commit kabulü

PR #72 / `0f13a4c` sırasında dört dosyada merge çakışması oluştu. Main'in
launch+pause tabanlı `TrashRecreationGate` yapısı, salt okunur otomatik katalog,
her yeni istek öncesi fixture hash doğrulaması ve opt-in debug sandbox'ı korundu.
Yerel geçici zamanlamalı recreation yardımcısı bunlarla değiştirildi; iki
cihazın tarihli kanıtları birbirinin yerine geçirilmedi. Bizim yeni native
callback/kimlik/son kontrolü ve Dart doğrulaması korundu. Birleşik `6689d26`
checkout'ında 804 host / 40 Kotlin testi geçti.

Son incelemede eksik native kanal sırasında reconcile sonucunun FAILED/unsupported
olması da düzeltildi: kanıt bulunmadığı için UNKNOWN/unsupported kalır. Yeni
regresyon önce 18 PASS/1 FAIL, düzeltme sonrası 19/19 PASS verdi. Final ürün/test
commit'i **`c7394590596d342b6ee816d7c8326ebde0ce47d9`** bağımsız detached checkout'ta:

| Komut | Gerçek sonuç / komut süresi |
|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS / 3,8 s |
| `dart run build_runner build` | PASS / 16,7 s |
| `flutter gen-l10n` | PASS / 1,8 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | 250 dosya, 0 değişiklik / 1,9 s |
| `flutter analyze --no-pub` | No issues found / 8,8 s |
| `flutter test --no-pub --reporter expanded` | **805/805 PASS** / 84,2 s |
| `dart run tools/generate_design_tokens.dart --check` | PASS / 1,4 s |
| Normal debug APK | PASS / 15,7 s |
| `gradlew.bat -p android :app:testDebugUnitTest --offline` | **40/40 PASS**, sıfır hata/skip / 11,2 s |
| Probe debug APK | PASS / 13,2 s |

Native XML raporları: TrashCore 29 + eski TrashProbePolicy 5 + yeni main'in
TrashRecreationGate 6 = 40. Kaynak/generated/lockfile içerik farkı yok;
eşit üç generated dosyanın yalnız LF/CRLF stat bilgisi refresh edilip temiz
status ve boş cached/uncached diff doğrulandı. Loglar, XML'ler ve APK'lar
`build/eng19-current/clean-c739459/` altında korundu. Sonraki teslim commit'i
belge güncellemesidir; ürün kaynaklarını değiştirmez.

İlk bağımsız checkout'ta native wrapper henüz ilk APK derlemesinden önce
oluşmadığından Kotlin komutu çalışmadı. Yardımcı raporun eski exit0 kaydı
**NOT RUN** olarak düzeltildi; ilk rapor ve hata logu korundu. Son iki birleşik
checkout'ta APK/wrapper ön koşulu açıkça doğrulandı ve native testler gerçekten
çalıştırılıp XML raporlarından sayıldı. Son kayıt bu ilk komutun yerine PASS yazmaz.

Tablet, önceki normal APK geri kurulduktan sonra ayrıldı. Bu nedenle son main
entegrasyonu ve eksik kanal düzeltmesini içeren final APK tablete kurulmadı;
`build/eng19-current/normal-integrated.apk` hazırdır. Package identity normal
`test.gallerycleaner.gallery_cleaner` olarak aapt ile doğrulandı. SHA-256:
`2CF906EF3438FE7E0DBEFFAC756AE9E978C9FAE773AA81CCAAE2DCCF2EE09B0D`.
Önceki tablette yapılan 100 öğelik testin source/artifact sınırı yukarıda açıktır;
sonradan gelen kodun yeniden fiziksel taşıma testi yapılmış sayılmadı.

PR #72 ile issue #20 zaten kapanmıştı; bu ek sağlamlaştırma Refs #20 olarak
PR #73'te sunulur. CI sonucu ve merge durumu [PR kontrollerindedir](https://github.com/cerentolunay/gallery-cleaner/pull/73/checks).
Ürün orkestrasyonu, iOS ve diğer açık kabul kapıları korunur.
# ENG-21 — Android orkestrasyon kabulü · 13 Aralık 2026

Issue #22. Taban `9019806`; üretim güvenlik değişikliği `45dca53`, izole tekrar
kabulü `1a6c5db`. Bu kayıt Android içindir; iOS #21 @ozgurdagli sorumluluğunda,
bu oturumda NOT RUN ve unsupported kalır. Issue'nun tamamlandığı iddia edilmez.

## Değişiklik ve gerekçe

`ExecuteTrash`, DB'nin döndürdüğü immutable planı kullanıcının onayladığı tam
sıralı snapshot ve istenen operationId ile karşılaştırır. Farklı root/çocuk ID,
eksik/fazla/tekrarlı/sırası değişmiş öğe veya 100'lük parti sınırı ihlalinde
native çağrı ve claim yoktur; mevcut journal korunur, finish ile gizlenmez.

Android sistem sonucu Activity resume'dan önce gelebilir. Salt okunur
`canPresentTrash` v1 sorgusu API, Activity hazır olma ve busy durumunu kontrol
eder. `TrashConfirmationGate` en fazla 10 saniye bekler. Sonraki partinin güncel
izin/favori kontrolü ve claim'i hazır olma doğrulamasından sonra yapılır.
Hazır değilse gönderilmemiş parti NOT_REQUESTED kalır. Bu sorgu izin penceresi,
MediaStore değişikliği veya otomatik retry oluşturmaz.
[Android Activity sözleşmesi](https://developer.android.com/reference/android/app/Activity).

Debug kabul hedefi `lib/main_android_trash_orchestration_probe.dart` gerçek
`ExecuteTrash`, Drift repository, galeri çözümleme ve Android köprüsünü kullanır.
Ürün veritabanı yerine ayrı UID'de kalıcı `eng21_acceptance.sqlite` açılır.
Native öncesi REQUESTED/EXECUTING ve tam sabit öğe kümesi ayrıca doğrulanır.
Yalnız özel katalogdaki, albüm/ad/MIME ve PNG hash'i doğrulanmış 201 sentetik
referans çözülür; kişisel albümler listelenmez. UI DB/native API çağırmaz.

`trashExecutionEnabledProvider=false` korunur. Normal üründe recovery ve UI
kabulü tamamlanmadan taşıma açılmaz. Normal kanal 60 s, use case 65 s kalır;
yalnız manuel debug kabul hedefi kullanıcı dokunuşu için 5 dakika bekler.
Bu uzatma ilk denemedeki belirsizliğin kesin nedeninin bulunduğu anlamına gelmez.
Şema/paket sürümü değişmedi; kalıcı silme veya otomatik retry eklenmedi.

## Host ve build

- `flutter test --no-pub --reporter expanded`: **836/836 PASS**, 101 s.
- `flutter analyze --no-pub`: **No issues found**, 7,7 s.
- Normal debug APK PASS; ilk kabul APK'sı PASS, Run2 APK'sı PASS / 19 s.
- `android/gradlew.bat -p android :app:testDebugUnitTest --offline --console=plain`:
  **40/40 PASS**, sıfır failure/error/skip (ilk cihaz öncesi çalıştırma).
- Plan koruması 10 regresyonu düzeltme öncesinde FAIL, sonrasında PASS.
  Readiness regresyonları önce FAIL; ilk Dart interface promotion derleme hatası
  explicit cast ile düzeltildi. Hedefli 76 test PASS. Yeni probe/store/lifecycle
  10 test PASS; eski katalog önbelleği regresyonu önce FAIL, cache temizliğiyle PASS.
- İlk widget kontrolü pause sırasında çizilmeyen frame'i beklediği için FAIL;
  gerçek resume sonrası disabled/enabled kontrolüyle düzeltildi. Eksik widget key
  analiz uyarısı giderildi. Başarısız denemeler PASS sayılmadı.
- Bağımsız temiz checkout `1a6c5db`: locked offline pub get PASS / 5,8 s;
  build_runner PASS / 94,4 s; gen-l10n PASS / 2,7 s; format PASS / 2,9 s;
  analyze temiz / 12,4 s; **836/836 host PASS** (test içi 108 s, komut 137,2 s);
  token check PASS / 1,9 s; normal APK PASS / 86,1 s; native **40/40 PASS** /
  33,4 s, sıfır failure/error/skip. Generated/lockfile içerik farkı yok.
  Aynı içerikli üç generated dosyanın LF/CRLF stat bilgisi yenilendi; cached
  diff boş. Yalnız bu geçici checkout'ta oluşan android/.kotlin cache'i kaldırıldı;
  çalışma ağacı temiz doğrulandı. Sonraki commit'ler yalnız belge/kanıt içerir.

## Cihaz — SM-X610, Android 16 / API 36, user 0

Kullanıcı yalnız sentetik gruplar için ayrı ayrı açık taşıma onayı verdi ve tüm
Android sistem düğmelerine kendisi dokundu. Fotoğraf izni limited=true,
READ_MEDIA_IMAGES=false doğrulandı. TalkBack kapalı bırakıldı.

### İlk koşu — kayıtlar korundu, kısmi sonuç kabulü FAIL

Ayrı `.eng21sandbox` paketi ve `GalleryCleaner_ENG21_Fixtures` albümü:

1. Uygulama Vazgeç: 0 DB operation / 0 native çağrı, PASS.
2. İlk 100'de sistem iptali: cancelled=100, notRequested=101, unknown=0, PASS.
3. İlk 100 onaylandı. Native 100 SUCCESS kaydetti; uygulama UNKNOWN=100,
   NOT_REQUESTED=101 gösterdi ve ikinci pencere açılmadı. Planlanan ikinci parti
   iptali **FAIL**; neden timeout/lost reply olarak kesinleştirilmedi.
4. Kullanıcının ayrı read-only kontrolü gerçek başarıyı uygulamaya işledi:
   success=100, notRequested=101, unknown=0. İstek sayısı 2 olarak kaldı,
   reconcile sayısı 1 oldu. Native 2 terminal kayıt / 0 pending.

İlk koşuda 100 sentetik görsel çöp kutusundadır; kalan 101 korunur. DB/journal,
uygulama veya katalog sıfırlanmadı. Aynı başarısız senaryo yeniden gönderilmedi.
Native son özeti `8705DD07D6E127C72866034832E248D4D366C474228D66F6B66BC88787DF5697`.

### İkinci koşu — gerçek çoklu parti kabulü PASS

Ayrı `.eng21sandbox2` UID, yeni `GalleryCleaner_ENG21_Fixtures_Run2` albümü ve
ayrı kalıcı DB kullanıldı; eski koşu değiştirilmedi. Kullanıcı yeni 201 görsele
özel tekrar izin/onay verdi.

| Senaryo | SUCCESS | CANCELLED | NOT_REQUESTED | UNKNOWN | Native çağrı |
|---|---:|---:|---:|---:|---:|
| Uygulama Vazgeç | 0 | 0 | 0 | 0 | 0 |
| İlk partiyi sistemde iptal | 0 | 100 | 101 | 0 | 1 |
| İlk 100 onay, ikinci 100 iptal | 100 | 100 | 1 | 0 | 2 |
| Kalan 101 için 100+1 ayrı onay | 101 | 0 | 0 | 0 | 2 |

Toplam **5 terminal native kayıt; success öğesi 201, cancelled öğesi 200,
pending=0**. İptal sayısı farklı denemelerde aynı sentetik öğeleri içerebilir;
401 farklı fotoğraf kullanıldığı anlamına gelmez.

Terminal durumda OS force-stop + yeniden açılışta üç rapor aynı kaldı; yeni
native istek 0. Açık read-only kontrol de raporları değiştirmedi; yapılacak
unresolved parti olmadığından native reconcile çağrısı 0 kaldı.
Native journal özeti önce/sonra aynı:
`8591C246AFE2522B3630895AB403EAB4DC09FC06AD58C17036A0A22E97EBB7CC`.
İlk yeniden açılış yardımcısında PowerShell Türkçe label kodlaması yüzünden
label bulunamadı; yardımcı UTF-8 BOM ile düzeltilip kontrol PASS oldu.
Makine execution policy'si değiştirilmedi.

Normal uygulamanın 3 terminal native kaydı / 0 unresolved ve özeti değişmedi:
`75213B0E9021040CD19D77E350751821E3FAB12D02C80E16145D71E0A4893D5F`.
Geçici stay-awake=0'a geri alındı; fontScale=1.0, rotation=1,
autoRotation=1 başlangıç değerleri doğrulandı. Normal uygulama verisi ve iki
kabul uygulamasının journal'ları korunur; fixture otomatik temizlenmez.

## Yeniden üretme ve sınırlar

Normal `flutter build apk --debug --target lib/main.dart` sandbox flag'i olmadan
ürün paketini oluşturur. Ayrı debug hedefi için:

```powershell
android/gradlew.bat -p android :app:assembleDebug --offline --console=plain `
  -PgalleryCleanerFixtureSandbox=true -PgalleryCleanerFixtureRun=2 `
  -Ptarget=lib/main_android_trash_orchestration_probe.dart
```

Run yalnız 1/2 olabilir; yanlış hedef ve sandbox release varyantı reddedilir.
APK değiştirmeden journal unresolved=0 kontrol edilmelidir. Veri temizleme veya
uninstall fallback yoktur. Gerçek taşıma için yeniden fixture'a özel onay gerekir.

Ürün Review ekranında canlı izin/favori değişimi, gerçek çift dokunuş, büyük
yazı/küçük ekran/focus/reduced motion ve ürün recovery uçtan uca kabulü bu
koşuda **NOT RUN**; ilgili host testleri cihaz kabulü yerine sayılmaz.
Sistem penceresi açıkken process death bu ENG-21 koşusunda NOT RUN.
Ürün kapısı açılmadı, iOS onaylanmadı, issue #22 kapatılmadı. Önceki
ENG-19 bridge/lifecycle kabulü kendi kanıtında kalır. Sonraki issue başlatılmadı.
## 14 Aralık 2026 — güncel main entegrasyonu ve Review cihaz regresyonu

PR #74 / main `c3f5b28` ENG-27 güvenlik teslimi `dad4884` ile birleştirildi.
Gradle sandbox ve test-evidence çakışmaları her iki görevin guard/kanıtları
korunarak çözüldü. ENG-27'nin ayrı UID/debug-only ve yanlış hedef/mixed flag
reddi korunur; normal applicationId değişmez. Yeni Review hedefi yalnız
`.eng21uisandbox` paketine kurulur; ENG-19/21 gerçek medya test UID'leri değişmez.
Kaynak `e015f88`.

- Tam birleşik host regresyonu **852/852 PASS**, test sayacı 99 s.
- `flutter analyze --no-pub`: No issues found / 49,7 s.
- Yeni üç etkileşim testi ve önceki on screen testi **13/13 host PASS**.
  İlk a11y testinde SemanticsHandle test bitmeden kapanmadığı için FAIL;
  try/finally ile açık kaynak kapatılması düzeltildi. Bu ilk hata PASS sayılmadı.
- Ayrı UI debug APK PASS / Gradle 1 dk 40 sn.
- SM-X610 / Android16 API36: **13/13 Review senaryosu PASS**, driver exit 0,
  32 s cihaz test sayacı. Framework tearDownAll ayrı sayaç artırır; 14 senaryo
  olarak sunulmaz. JSON: syntheticOnly=true, widgetResults=13,
  widgetFailures=0, nativeBoundaryCalls=0.
- Onay penceresinde izin epoch değişimi ve sonradan favori olma, iki hızlı
  confirm tap'i, pending durumda undo/edit/ikinci confirm kilidi, uygulama iptali,
  UNKNOWN'da retry engeli/çıkış, TR/EN 320 px/%200 sonuçlar, semantik label,
  Tab focus, Escape iptali ve reduced motion sıfır transition doğrulandı.
- Bu suite gerçek ürün Review bileşenlerini ve SQLite'ı çalıştırır; galeri,
  permission ve trash portları kontrollü fake'tir. Yeni kişisel/gerçek medya
  erişimi veya çöp kutusu isteği yapılmadı. Gerçek OS izin/favori değişimi kabulü
  olarak etiketlenmez; gerçek çoklu parti MediaStore kanıtı yukarıdaki Run2'dir.
- Normal uygulamanın native journal'ı değişmedi: 3 terminal / 0 unresolved;
  özet yine `75213B0E9021040CD19D77E350751821E3FAB12D02C80E16145D71E0A4893D5F`.
  Geçici stay-awake başlangıç değeri 0'a döndürüldü. VM URL/cihaz kimliği ve ham
  kişisel medya loglanmadı; yalnız own UID VM logu bellekte okundu, forward kaldırıldı.

[Onaylı spec/frame/component ve TR/EN eşlemesi](design/eng-21-confirmation.md).
Önceki günün ürün UI NOT RUN kaydı tarihsel olarak korundu; bu controlled-port
cihaz regresyonu artık PASS. Gerçek OS process-death/recovery kabulü #23, insan
TalkBack ve tüm ürün son UI karşılaştırması #50, iOS native #21 altında açıktır.
ENG-21 Android bounded orchestration kabulü bunlarla aynı iş sayılmaz; ürün
kapısı false kalır. Sonraki issue başlatılmadı. CI ve merge sonucu PR #75'ten
ayrıca okunur; eski commit'in yeşil CI'ı yeni commit için kanıt sayılmaz.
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
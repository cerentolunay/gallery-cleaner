# ENG-28 — Performans ölçüm protokolü

Bu kayıt **host/sentetik metadata** ile gerçek cihaz performansını ayrı tutar.
Windows üzerinde çalışan gerçek SQLite testi, Android/iOS frame veya bellek
profilinin yerine geçmez. Debug FPS, release performansı sayılmaz.

## Tekrarlanabilir host senaryoları

`test/performance/large_library_test.dart` iki senaryo içerir. Yalnız generated
metadata vardır; galeri izni isteme, thumbnail/orijinal fotoğraf okuma ve native
taşıma yapılmaz. SQLite `NativeDatabase.memory()` gerçek SQL/FK/transaction
motorudur; disk ve cihaz depolama gecikmesini ölçmez.

1. 50.000 metadata, kaynak başına en çok 50 referans ve 1.000 sayfayla kalıcı
   oturuma aktarılır. Staging temizliği, benzersiz/sıralı ordinal, sabit snapshot,
   yeni galeri kayıtlarının eski oturuma katılmaması ve mevcut cursor doğrulanır.
   Resume sentetik metadata'yı O(1) çözümler; fake'in doğrusal araması gerçek
   uygulama gecikmesine karıştırılmaz. Review tüm 50.000 adayı 50'şer okuyarak
   cursor gap/tekrar denetler. Geçmiş 25 sentetik tamamlanmış oturumu 20'şer
   sayfalar. Test, bütün metadata kümesini Dart listesinde tutmaz.
2. Ayrı DB'de 500 parti ve 50.000 sentetik terminal receipt oluşturulur. Üretim
   `DriftSessionResultsRepository.detail/history` üçer kez zamanlanır; doğru adet,
   doğrulanmış boyut ve bilinmeyen boyut sayıları kontrol edilir. Bu yapay başarı
   kayıtları native sistem işlemi/testi yapılmış anlamına gelmez.

JSON çıktısı yalnız senaryo/phase, adet ve mikro saniye ölçümleri içerir. Medya
kimliği, fotoğraf yolu/içeriği, session ID veya DB satırları loglanmaz. Operasyonel
test timeout'u üç dakikadır; **latency kabul eşiği yoktur**. Makine yüküne bağlı
zamanlar assertion ile PASS/FAIL yapılmaz.

```sh
flutter test test/performance/large_library_test.dart --reporter expanded --dart-define=PERF_PHASE=baseline
```

## Ölçülecek aggregation darboğazı

ENG-24 adaptöründe her parti için `receipts.any(operationId == batchId)` taraması
bulunur. 500 parti, parti başına 100 receipt ve sıralı input modelinde ilk eşleşme
aramaları **12.475.500** karşılaştırma yapar. Test bu eski döngünün izole modelini
de sayar/zamanlar. Bu sayı gerçek SQL query planının veya üretim döngüsünün
ölçülmüş invocation sayısı değildir; deterministik algoritma maliyeti modelidir.
Üretim detail/history süreleri ayrıca raporlanır; seed süresi bu ölçümlere girmez.

İkinci senaryo bilerek 50.000 küçük integer'lık baseline listesi ve üretim
adaptörünün receipt projection'ını kullanır. Sonuç adaptörüne sabit bellek
garantisi verilmez. Kaynak sayfalamasının 50'lik sınırı, sonuç aggregation'ının
RAM ölçümü olarak sunulamaz.

Baseline ölçümü sonrası receipt geçişinde operasyon üyelik kümesi uygulandı. Aynı test/fixture ve
makinede before/after ölçümü alınır; güvenlik regresyonları korunur.

## 12 Aralık yerel ölçümü

Flutter 3.44.0 / Dart 3.12.0, Windows host, gerçek in-memory SQLite; sentetik
metadata. Baseline iki test PASS / 45.9 s; optimizasyon sonrası iki test PASS /
34.7 s. Analyze PASS / 6.3 s; sonuç/geçmiş güvenlik regresyonları 28 PASS / 14.4 s.

| Ölçüm | Önce | Sonra |
|---|---:|---:|
| 50k receipt detail medyanı (3 örnek) | 1362.531 ms | 274.154 ms |
| 50k receipt history medyanı (3 örnek) | 929.471 ms | 264.431 ms |
| İzole üyelik modeli | 12.475.500 karşılaştırma | 50.000 ekleme + 500 lookup |
| Kaynak/Review sınırı | 50 öğe × 1.000 sayfa | 50 öğe × 1.000 sayfa |

Ölçülen tekrarlı `receipts.any` yerine aynı receipt geçişinde operasyon ID kümesi
toplanır; sonraki kontrol `.contains` olur. Receipt sınıflandırması, duplicate,
verified status/boyut ve tanınmayan journal koşulları değişmez. Kaynak üyeliği
indeksleme O(receipt + operation) olur; bütün sonuç özetine sabit bellek garantisi
verilmez. Gerçek SQL süresi, Dart projection ve cache etkileri bu toplamlardadır.
Üç örneklik host gözlemi cihaz SLA/FPS veya genellenebilir hız garantisi değildir.

Loglar `build/eng28/performance.log`, `performance-after.log`; ölçüm JSON'u
`benchmark-summary.json`. Baseline adaptörünün SHA-256'sı
`4de8464fdb68a3d074019726611edb9c03a2d4c078bf7a504ae2be5dcf7dd82f`; optimize adaptör
`feab2fbde6030915726a5e1b9a0d0e886a054f9204ea1f5807b833e9e035b161`. Baseline tüm kaynak manifesti önceden
pinlenmedi; bu satırlar adapter/log karşılaştırmasıdır. Son birleşik kaynak ve
artefact manifesti ayrı ENG-30 doğrulamasında kaydedilir.

İlk fixture sözdizimi ve unused import analiz hataları düzeltildi. Gerçek Android
profile/DevTools/frame/peak-memory NOT RUN; iOS BLOCKED. NFR-02 cihaz kabulü açık.


## Android profile protokolü — 14 Aralık 2026

Bu protokolün hedefi gerçek Android cihazda üretim Flutter ekranlarını, SQLite
yazımlarını ve PNG decode/raster yolunu sentetik veriyle ölçmektir. Önceki
50.000 kayıtlı host ölçümünü değiştirmez; Android senaryosu **300 metadata**
kullanır. Kaynak tabanı şu aşamada `c3f5b28` ve commit edilmemiş değişikliklerdir.
`build/eng28/source-manifest.json` yerel dosya hash kaydıdır; temiz checkout veya
nihai commit kanıtı değildir. Son derlemeden önce integration/support,
driver/contract, Gradle ve kullanılan `lib/` kaynakları birlikte pinlenmeli;
APK hash'i ve cihaz sonucu aynı kaynak kaydına bağlanmalıdır.

### Senaryo ve ölçüm sınırı

`integration_test/android_eng28_performance_test.dart`, üretim
`GalleryCleanerApp`, router, controller ve repository akışını kullanır.
`support/eng28_synthetic_gallery.dart` galeri/izin portlarını sentetik olarak
sağlar. Product ve staging SQLite dosyaları ayrı test uygulamasının geçici
dizininde `NativeDatabase.createInBackground` ile açılır. Bu, dosya ve
background-isolate SQLite yoludur; normal uygulamanın mevcut verisi açılmaz.

Ölçülen frame pencerelerinden önce dört geometrik PNG üretilir: 144×192,
288×384, 576×768 ve 768×1024. Her thumbnail isteğine ayrı `Uint8List` buffer'ı
verilir; tek buffer'ın bütün öğeler için aynı `MemoryImage` anahtarını üretmesi
önlenir. Böylece gerçek PNG decode yolu çalışır. Dört şablonun tekrar edilmesi,
300 farklı gerçek fotoğraf veya JPEG/HEIC, EXIF, MediaStore, photo_manager ve
Glide maliyetinin ölçülmesi değildir. [MemoryImage anahtarı](https://api.flutter.dev/flutter/painting/MemoryImage/operator_equals.html).

Welcome → Home → Filter akışı 300 öğelik oturumu hazırlar; kaynak sayfası en
çok 50 öğedir. Önce 10 ısınma swipe'ı, ardından ölçülen 150 swipe ve her 20
ölçülen swipe sonrası toplam 7 undo yapılır. Beklenen son cursor 153, karar
olayı sayısı 167'dir. Native taşıma kayıtları boş kalmalı; galeri/izin/native
kanal sınırlarına ve TrashGateway'e çağrı sayısı sıfır olmalıdır. Bu sayılar
başarılı koşunun şartlarıdır; protokolün yazılmış olması koşunun geçtiğini
göstermez. Dart test kodu viewport, DPR, hareket tercihi veya üretim cache
ayarlarını override etmez; raporda gerçek, sıfırdan büyük ekran ölçüleri aranır.
Normal ve Android sisteminde hareket azaltma açık koşular ayrı adlandırılır.

| Alan | Ölçtüğü aralık ve sınırı |
|---|---|
| `startupUs` | Flutter ağacı kurulumundan sentetik Welcome/Home akışının tamamlanmasına kadar. Süreç/engine açılışı ve önceden yapılan fixture/nesne hazırlıkları bunun dışındadır; lazy DB açılışı ve uygulama sorguları süreye girebilir. Cold-start ölçümü değildir. |
| `snapshotPreparationUs` | Filter'daki Devam aksiyonundan kalıcı oturum cursor'ı ve decoded kartın kullanılabilir olmasına kadar. Salt SQL transaction süresi değildir. |
| `gestureToCommitUs` / `gestureToReadyUs` | 180 ms sentetik drag başlangıcından cursor commit'ine / sonraki decoded kartın kullanılabilir olmasına kadar; gesture, animasyon, bekleme ve DB/UI akışını birlikte içerir. |
| `undoToReadyUs` | Undo aksiyonundan geri alınan kartın kullanılabilir olmasına kadar. |
| `reviewNavigationUs` | Review'a giriş → swipe'a dönüş → Home → boş History turunun toplamı. Tek Review sorgusunun veya tek ekranın yükleme latency'si değildir. |
| Result / ayrı History performansı | **NOT RUN**. Terminal sonuç üretilmez; History yalnız boş ekran geçişidir. Dolu geçmiş sayfalama/aggregation veya bağımsız boş History latency kabulü çıkarılmaz. |

Beş frame penceresi `warmup`, `swipes_1_25`, `swipes_26_75`,
`swipes_76_150`, `review_navigation` adlarını taşır. Engine `FrameTiming`
örneklerinden build, raster ve total-span için p50/p90/p99/max; 16.667 µs ve
gerçek yenileme hızından hesaplanan ekran bütçesini aşan örnek sayıları yazılır.
Isınma ayrı tutulur. Pencereler arası önceki timing batch'leri beklenir;
sonraki batch'ler toplanmadan callback ayrılmaz. Callback eylem sonrası 1,2
saniyelik drain'i kapsar; `elapsedUs` bu drain'i kapsamaz. Bu iki alan bölünerek
FPS hesaplanmaz. Bunlar zaman bütçesini aşan
örneklerdir; doğrudan sunulmamış/düşmüş frame sayısı değildir. Gerçek 60 Hz
cihazda 16,7 ms hedefi değerlendirilir; latency için makineye bağlı sabit bir
PASS eşiği konmaz.

### Bellek örnekleri

`test_driver/eng28_profile_driver.dart`, VM service üzerinden altı sıralı
checkpoint'i okur: `warmup`, `swipes_25`, `swipes_75`, `swipes_150`,
`after_navigation`, `disposed`. Her noktada main isolate bellek örneğini
aldıktan sonra ACK gönderir; uygulama ACK gelmeden ilerlemez. Zorlanmış GC veya
heap snapshot ölçülen etkileşim koşusuna eklenmez. Dispose noktası widget,
provider ve test DB bağlantıları kapatılıp testin kendi geçici dizini
temizlendikten sonradır.

| Sayaç | Yorum |
|---|---|
| `encodedBytes`, `encodedEntries`, `active`, `pending` | Üretim ThumbnailLoader'ın sıkıştırılmış PNG byte LRU'su ve iş kuyruğu. Sınırlar 4 MiB, 48 öğe, 2 aktif ve 12 pending istektir. Bütün uygulama RAM'i değildir. |
| `imageCacheBytes`, `imageCacheEntries` | Flutter ImageCache'deki decoded görüntü kayıtları. Encoded byte LRU'sundan ayrıdır. |
| `liveImages`, `pendingImages` | Flutter'ın canlı referans ve bekleyen görüntü sayılarıdır; byte toplamı veya eklenebilir ayrı bellek havuzları değildir. |
| `rssBytes`, `peakRssBytes` | Sürecin o andaki RSS'i ve süreç başlangıcından beri yüksek su seviyesi. Platforma bağlıdır; GPU belleği veya yalnız Dart heap'i diye yorumlanmaz. |
| `heapBytes`, `externalBytes`, `heapCapacity` | VM service'in **main isolate** için heap kullanım, external kullanım ve kapasite örnekleri. Background SQLite isolate'larının veya bütün native/GPU tahsislerinin toplamı değildir. |

Encoded sınırın korunması decoded/live belleğe aynı sınırın uygulandığı anlamına
gelmez. Sayaçlar örtüşebileceği için toplanarak toplam RAM hesaplanmaz.
Altı checkpoint arasındaki geçici artışlar örneklenmeyebilir; dispose sonrası
tek ölçüm de bellek sızıntısı bulunmadığını kanıtlamaz. [Flutter ImageCache](https://api.flutter.dev/flutter/painting/ImageCache-class.html),
[Dart currentRss](https://api.dart.dev/dart-io/ProcessInfo/currentRss.html),
[Dart maxRss](https://api.dart.dev/dart-io/ProcessInfo/maxRss.html).

`test_driver/eng28_profile_contract.dart`, profile modu, 1 başarılı widget
sonucu, sıfır sınır ihlali, 5 frame penceresi ve 6 eşleşen/ACK'lenmiş bellek
örneğini zorunlu kılar. Eksik örnek veya driver belleği toplama hatası başarısız
kanıttır. Tam ve yavaş bir koşu ölçülebilir; eksik koşu başarılı sayılmaz.

### İzolasyon ve yeniden üretim

Normal uygulamada daha önce görülen 100 UNKNOWN native öğe nedeniyle o paket
değiştirilmez, açılmaz veya temizlenmez. Yalnız
`test.gallerycleaner.gallery_cleaner.eng28sandbox` kullanılır. Gradle opt-in
`galleryCleanerPerformanceSandbox=true`, canonical hedef
`integration_test/android_eng28_performance_test.dart` ile birlikte zorunludur.
Debug/profile kimliği açıkça `.eng28sandbox`, etiketi `Gallery Cleaner ENG28
Profile` olur; release kapalıdır. ENG19/ENG27/ENG28 bayrakları birbirini dışlar.
Hedefin opt-in olmadan relative veya absolute alias ile seçilmesi de reddedilir;
normal `lib/main.dart` kimliği değişmez.

Depo kökünde, mevcut Flutter/Android SDK ve JDK kurulumu ile:

```powershell
android/gradlew.bat -p android :app:assembleProfile --no-daemon '-PgalleryCleanerPerformanceSandbox=true' '-Ptarget=integration_test/android_eng28_performance_test.dart' '-Ptarget-platform=android-arm64'
Copy-Item -LiteralPath build/app/outputs/apk/profile/app-profile.apk -Destination build/eng28/eng28-profile.apk
& "$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0/aapt.exe" dump badging build/eng28/eng28-profile.apk
Get-FileHash -Algorithm SHA256 -LiteralPath build/eng28/eng28-profile.apk
```

Kurulum öncesi `aapt` paket alanı **tam olarak** `.eng28sandbox` kimliğini
vermelidir. Dosyanın adına veya önceki build'e güvenilmez. Yerel Git dışı
koruma yardımcısı `.worktrees/eng27_device_guard.py`, orijinal APK ve sabit
journal/DB hedeflerini bellekte okuyarak yalnız hash/bool/count kaydeder.
İlk baseline ve her koşunun öncesi/sonrası karşılaştırma komutları:

```powershell
# Yalnız ilk koruma kaydı yoksa; mevcut baseline üzerine yazılmaz.
python -B .worktrees/eng27_device_guard.py --mode snapshot --snapshot build/eng28/device/original-before.json
python -B .worktrees/eng27_device_guard.py --mode check --snapshot build/eng28/device/original-before.json
```

Bu özel yardımcı repository'nin temiz checkout aracı değildir; başka ortamda
eşdeğer salt okunur koruma kurulmadan cihaz kurulumu yapılmaz. Eksik okuma,
hash farkı veya belirsiz orijinal journal durumunda test durur. UNKNOWN kaydı
silinmez, terminale çevrilmez veya yeniden gönderilmez.

Kimliği/hash'i doğrulanmış APK yalnız sandbox paketine kurulur ve o paket
başlatılır. VM adresi yalnız bu uygulamanın UID'sine filtrelenen logdan özel
olarak alınır ve geçici port yönlendirmesiyle kullanılır. Mevcut uygulamaya
bağlanan driver komutu yeniden build/kurulum yapmaz:

```powershell
flutter drive --profile --no-pub --keep-app-running -d DEVICE_ID --driver test_driver/eng28_profile_driver.dart --target integration_test/android_eng28_performance_test.dart --use-existing-app=PRIVATE_VM_URL
```

`PRIVATE_VM_URL` gerçek token/adres ile sadece yerel süreçte değiştirilir;
adres/token belgelere veya paylaşılan loglara yazılmaz. Driver
`build/eng28/device/profile-response-*.json` üretir; başarısız koşunun cevabı da
saklanır. Kaynak manifesti, APK digest'i, koşu exit code'u, cihaz/OS/yenileme
hızı, frame/latency dağılımları ve bellek örnekleri birlikte değerlendirilir.
Geçici port forward ve geçici ekran-açık ayarı geri alınır; animasyon/font
ayarlarının eski değerlerinde olduğu ve orijinal paket hash'lerinin korunduğu
doğrulanır. Ayrı hareket azaltma koşusunda Android
`transition_animation_scale=0` kullanılır; raporda `disableAnimations=true`
olmadan bu koşul başarılı sayılmaz. Sonunda eski `1.0` değeri geri yüklenir.
Yalnız `animator_duration_scale=0` denenmesi bu Flutter bayrağını açmadı;
ilk hareket azaltma denemesi kabul edilmedi. İzlenen ayar kurulu Flutter
3.44.0'ın [Android AccessibilityBridge kaynağından](https://github.com/flutter/flutter/blob/559ffa3f75e7402d65a8def9c28389a9b2e6fe42/engine/src/flutter/shell/platform/android/io/flutter/view/AccessibilityBridge.java)
doğrulandı. Dart tarafında yapay MediaQuery/accessibility override yoktur.

### Gizlilik ve açık kalan kabul

Kişisel galeri okunmaz; fixture'lar uygulama içinde üretilir. Native
photo_manager/Glide, gerçek galeri/depolama, permission popup, sistem taşıma,
gerçek cold-start ve Result/dolu History cihaz performansı **NOT RUN** kalır.
iOS profile/native kabulü **BLOCKED**'dır. Gerçek kaynak adaptörünün, farklı
formatların ve büyük kişisel galerinin performansı bu fixture'dan türetilmez.

Yalnız kendi test uygulamasının UID logları bellekte marker denetimine girer;
ham medya kimliği, yol, görüntü, receipt/DB içeriği veya VM URL'si teslim
artefact'ına yazılmaz. ENG28 sentetik kimlik marker'ı ayrıca sayılır. Source /
backup XML ve log marker kontrolü gerçek ağ trafiği veya OS backup/restore
kabulü değildir. Nihai performans kanıtı sentetik PNG decode, üretim UI ve
SQLite akışıyla sınırlı olarak adlandırılmalıdır.

### Şu ana kadarki doğrulama durumu

Bu tablo hazırlık sırasındaki gerçek denemeleri korur; sonraki build veya
cihaz sonucu önceki başarısızlığı silmez. Nihai cihaz metrikleri aşağıdadır.

| Kontrol / deneme | Durum |
|---|---|
| 10 Gradle izolasyon kontrolü | **10/10 PASS**: 8 beklenen ret, normal ve profile yapılandırmasında 2 beklenen kabul. `build/eng28/gradle-guards.json`. |
| Profile build 1, offline | **FAIL**: gerekli artefact'lar yerel cache'de yoktu. |
| Profile build 2, çevrim içi | **PASS / 111,8 s**. Derleme başarısı cihaz performansı kabulü değildir. |
| İlk cihaz koşusu | **FAIL / 45,8 s**: router erken okuma hatası; test düzeltildi. Başarısız response saklandı. |
| Profile build 3 | **PASS / 114,8 s**; cihazda kullanılmadı. İlk rapordaki sıfır viewport için gerçek ekran metrics'ini bekleyen düzeltme eklendi. |
| Profile build 4 / ikinci cihaz denemesi | Build **PASS / 94,1 s**; cihaz **FAIL / 45,7 s**: henüz çizilmemiş metin için `.last` Finder hatası. Ham Finder, frame/hit-test ve yeni kart kimliği beklemeleriyle düzeltildi. Eksik koşuda cleanup ACK beklemez. |
| Profile build 5, arm64 | **PASS / 81,0 s**; 147 kaynak hash'i derleme boyunca sabit. Başarılı profile koşuları yalnız bu APK'ya bağlıdır. |
| Normal Android debug ve native test | **PASS / 66,0 s**; doğru normal uygulama kimliği, Kotlin **40/40**, failure/error/skip 0. Normal APK telefona kurulmadı. |

Önce/sonra karşılaştırması aynı build modu, fixture sayısı, cihaz koşulları ve
aynı ölçüm tanımlarıyla yapılır. Darboğaz ölçülmeden cache/prefetch sınırı
artırılmaz. Tek başarılı tekrar, sınırsız oturum veya bütün cihazlarda bellek /
frame garantisi olarak sunulmaz.

## 14 Aralık 2026 — Android profile sonucu

Kaynak commit'i `769a6810ecf6062851a49de7f3b4ea674fbe915c`; ana uygulama
`lib/`, şema, lockfile ve native Kotlin kaynaklarında fark yok. Test edilen
147 dosyanın byte hash'i derleme öncesi/sonrası ve cihaz kabulünden sonra
eşleşti. APK SHA-256:
`e77c136ee9d2649e8a4320e037cb8a7c2e7f9d214dab05bce85f8aa1f6f5b08f`
(86.292.135 byte). [Paylaşılabilir kanıt JSON'u](evidence/eng28-android-profile.json),
her koşunun response adı/hash'i → APK → kaynak manifesti/commit bağını korur.
Ham VM adresi, medya kimliği veya cihaz seri numarası içermez.

Samsung SM-A336E, Android 16/API 36, arm64-v8a, Flutter 3.44.0/Dart 3.12.0.
Gerçek ekran 384 × 853,333 mantıksal piksel, DPR 2,8125, 60 Hz; font ölçeği
1,1. `/proc/meminfo` MemTotal 5.518.072 KiB; koşu başlangıçlarında kullanılabilir
bellek yaklaşık 1,39–1,71 GiB. Cihaz low-RAM bayrağı false; düşük RAM stresi
uygulanmadı. Batarya sıcaklığı normal1 29,7→29,7 °C, normal2 31,0→31,5 °C,
hareket azaltılmış koşu 29,8→30,6 °C; bunlar SoC sıcaklığı değildir.
Başlangıç thermal status 0; kontrollü ısınma/throttling kabulü yapılmadı.

Üç ayrı süreç/benzersiz response, her birinde 10 ısınma + 150 ölçülen swipe +
7 Undo, 5 frame fazı ve ACK ile eşleşen 6 VM bellek örneği **PASS**.
Karar sayısı 167, cursor 153, native/trash/izin mutasyonu çağrıları 0;
ürün taşıma kapısı false. Kaynak sayfası en fazla 50, 300 oturum item'ı var.

Aşağıdaki frame adetleri yalnız üç ölçülen swipe fazını kapsar; ısınma ve
Review turu ayrı JSON alanlarıdır. Max sütunları bu üç fazın en yüksek
örneğidir; total-span aşımı düşen frame veya hatalı karar sayısı değildir.

| Koşu | Driver süresi | Swipe frame | Build / raster max | Build / raster >16.667 µs | Total-span >16.667 µs / max |
|---|---:|---:|---:|---:|---:|
| normal1 (`baseline-3`) | 99,0 s | 4.730 | 10,436 / 13,491 ms | 0 / 0 | 7 / 26,563 ms |
| normal2 (`baseline-4`) | 103,2 s | 5.017 | 10,855 / 12,911 ms | 0 / 0 | 4 / 19,392 ms |
| hareket azaltılmış (`reduced-motion-2`) | 71,7 s | 3.266 | 10,799 / 11,065 ms | 0 / 0 | 6 / 30,169 ms |

Normal koşular aynı APK/fixture/animasyon ayarıyla tekrardır. Hareket azaltılmış
koşu farklı OS tercihidir; bir kod optimizasyonunun önce/sonra karşılaştırması
değildir. Test otomasyonu ve bağlı VM profiler ölçüm koşulunun parçasıdır.
İlk normal koşuda gesture→commit p50 421,811 ms, gesture→yeni decoded kart p50
485,556 ms; bunlar 180 ms drag, onaylı animasyon ve test senkronizasyonunu da
içerir. Azaltılmış harekette karşılıkları 242,795 / 319,160 ms'dir. Bu değerler
16,7 ms **frame** bütçesiyle karşılaştırılmaz.

| Koşu | Süreç RSS yüksek su | Warmup → 150 → dispose RSS | Warmup → 150 → dispose main heap |
|---|---:|---:|---:|
| normal1 | 294,51 MiB | 229,82 → 252,96 → 218,40 MiB | 19,61 → 17,00 → 19,36 MiB |
| normal2 | 294,83 MiB | 226,12 → 229,75 → 219,22 MiB | 19,06 → 20,16 → 22,00 MiB |
| hareket azaltılmış | 272,89 MiB | 227,17 → 227,00 → 225,35 MiB | 21,92 → 17,14 → 16,58 MiB |

Checkpoint'lerde gözlenen en yüksek encoded cache 56.690 byte/10 kayıt,
decoded ImageCache 30 MiB/10 kayıttır. Navigation ve dispose örneklerinde
encoded/decoded/live/pending sıfıra dönmüştür. Bunlar altı örnek noktasıdır;
decoded cache için sürekli high-water ölçümü veya sınırsız oturum/leak kabulü
değildir. RSS yüksek su ise süreç başlangıcından gelen ayrı sayaçtır.

Bu örneklerde build/raster darboğazı veya cache bütçesi ihlali ölçülmedi;
üretim cache/prefetch/animasyon ayarına yeni değişiklik yapılmadı. Önceki host
receipt-membership optimizasyonunun 12 Aralık önce/sonra kaydı yukarıda korunur.
Bu PR'ın getirisi güvenli ve tekrarlanabilir fiziksel profile kanıtıdır.

### Güvenlik, UI eşlemesi ve kalan iş

Approved spec 0.7: ONB/HOM/FIL → SWP (`PhotoCard`/PHO; motion `decisionMs`,
`snapBackMs`) → REV → HIS rotaları ölçüldü. Mevcut `commonContinue`,
`homeStart`, `filterShowPhotos`, `swpAction3`, `reviewTitle`, `commonBack`,
`goHome`, `homeHistory` l10n girişleri kullanıldı. Yeni token/metin/tasarım kararı
yok. Cihaz dili testte EN; sistem font ölçeği 1,1 ve Android azaltılmış hareket
ölçüldü. TR ve %200 yazı/semantics host regresyonları mevcut testlerde kaldı;
yeni insan TalkBack/focus/büyük yazı kabulü **NOT RUN**. [Handoff](design/handoff.md),
[son UI kabulü #50](https://github.com/cerentolunay/gallery-cleaner/issues/50).

Orijinal APK ve üç sabit özel veri hedefi her koşu öncesi/sonrası aynı byte
özetini verdi: 6 dosya/277.290 byte. Eski 100 UNKNOWN kaydına dokunulmadı.
Üç kabul edilmiş koşunun kendi UID/zaman penceresi log denetimi 151/151/152
satırda tanımlı hassas marker'ları sıfır buldu; bu bütün olası sızıntı veya
ağ trafiği kabulü değildir. Stay-awake 0, animator unset, window/transition
1,0 ve font 1,1 geri doğrulandı; test uygulaması durdurulup telefon ana ekrana
bırakıldı. Sistem taşıma veya gerçek galeriden okuma yapılmadı.

Temiz `769a681` checkout'unda CONTRIBUTING sırası **PASS**: kilitli offline
pub get; build_runner; gen-l10n; format 259 dosya/0 değişiklik; analyze sorun
yok; **825/825 Flutter testi**, **8/8 Python privacy testi**; token check exit 0.
Üç generated dosyada yalnız LF/CRLF stat farkı görüldü; normalize blob hash'leri
commit ile eşleşti, index stat yenilenince cached/uncached diff ve status boş
kaldı. Lockfile/generated içerik değişikliği yok. Komut süreleri ve gerçek
sonuçlar [test evidence](test-evidence.md) ve JSON'dadır.

Native galeri/Glide ve gerçek büyük fixture galeri, cihazda Result/dolu History,
gerçek cold-start, düşük RAM/thermal stres, DevTools GUI incelemesi ve daha uzun
sızıntı kabulü **NOT RUN**; iOS **BLOCKED**. FrameTiming + VM-service ölçümü
DevTools GUI çalıştırıldı diye sunulmaz. #29/NFR-02 ve #50'nin bu kapıları açık
kalır; ENG-29'a kendiliğinden geçilmez. Ürün taşıma/yayın kapısı açılmaz.
Rollback, bu test/Gradle izolasyonu commit'inin geri alınmasıdır; şema veya
fotoğraf migration'ı gerekmez.

### PR güvenlik kontrolündeki hash uyarısı

PR #76'nın ilk GitGuardian taraması, kanıt JSON'unda bir **Generic High Entropy
Secret** bulgusu verdi. JSON'daki yüksek entropili değerler tarafımızdan
hesaplanan kaynak/APK/response SHA-256 özetleri ve commit kimlikleridir;
kimlik bilgisi veya servis anahtarı içermez. 147 kaynak özeti dosya byte'larıyla
yeniden eşleştirildi. Dosya yollarını doğrudan digest'e eşleyen ilk biçim,
detektörün hassas değişken adı sezgisiyle çakışıyordu. Kanıt artık her dosya için
açık `path` / `sha256` alanları taşır; hash değerleri ve ölçüm sonuçları aynıdır.

Tarayıcı kapatılmadı, ignore listesi eklenmedi ve yayımlanmış commit geçmişi
yeniden yazılmadı. GitGuardian [PR'ın her commit'ini taradığı](https://docs.gitguardian.com/internal-monitoring/prevent/detect-secrets-in-real-time-in-github)
için önceki belge commit'indeki uyarı ayrıca yanlış pozitif olarak
değerlendirilmelidir. Bağlı GitHub aracı bu GitGuardian işlemini yapamadığından
kullanıcıdan kontrol ekranında inceleme istendi. Bu kontrol yeşil kabul edilmez;
PR taslak kalır. [Detektörün değişken adı/entropy kuralları](https://docs.gitguardian.com/secrets-detection/secrets-detection-engine/detectors/generics/generic_high_entropy_secret).

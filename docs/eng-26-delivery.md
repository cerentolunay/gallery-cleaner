> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-26 teslimi — Unit/widget regresyonları ve izlenebilirlik

12 Aralık 2026. Yerel dal `feature/eng26`; ENG-25'in son snapshot'ı bu
çalışma dalına aktarıldı. Önceki ENG teslimleri korunur.
Kullanıcı GitHub kapanışlarını kendisi yapacağını belirtmiştir; bu belge
commit/push/PR/merge veya issue kapatma işlemi yapıldığını iddia etmez.

## Problem ve sonuç

Mevcut ürün testleri çok sayıda feature sınırını kapsar; hangi FR/NFR'nin hangi
senaryo ve platform kanıtına dayandığı tek belgede bulunmuyordu. Yeni
[traceability matrisi](traceability.md), ürün gereksinimlerinin tamamını gerçek
test kaynaklarıyla eşler ve host kapsamını cihaz/native kabulünden ayırır.

Yeni preference concurrency regresyonları repository değişirken eski IO'nun
yeni generation'ı geciktirmemesi, geç eski başarı/hatanın yeni state'i ezmemesi
ve eski kuyruğa alınmış yazımların başlamaması koşullarını kontrol eder. Ayrı
bir test başarısız theme patch'inin sonraki language/onboarding patch'lerini
engellememesini ve son kaydedilen diğer alanların korunmasını hedefler.

Bu testlerin hazırlanması sırasında controller'ın `_tail` kuyruğunun repository
rebuild'i boyunca eski unresolved Future'a bağlı kalma riski bulundu. Yeni test
bekleyen eski IO tamamlanmadan yeni repository'nin okunabildiğini gerektirir;
geç eski cevap ancak bundan sonra serbest bırakılır. Kuyruk/generation düzeltmesi
uygulandı; dört yeni regresyon dahil tam coverage koşusu geçti.

## Değişen dosyalar

| Dosya | Gerekçe |
|---|---|
| `test/features/settings/preferences_generation_test.dart` | Kontrollü Completer ile eski save başarı/hata, eski ilk load, provider replacement ve failed queue devamı için dört regresyon. |
| `docs/traceability.md` | FR-01–FR-10/NFR-01–NFR-03 gereksinim–senaryo–dosya eşlemesi, roadmap durumu ve coverage sınırı. |
| `docs/eng-26-delivery.md` | Bu teslim, riskler, manuel kabul ve PR taslağı. |

Root'un ekleyeceği kaynak düzeltmeleri, diğer bağımsız test katkıları ve son
dosya dökümü ayrıca güncellenmelidir. Önceki ENG-25 dosyaları yeni ENG-26 işi
olarak sayılmamalıdır. Bu katkıda mevcut ürün kaynakları, paylaşılan test
helper'ları ve mevcut genel dokümanlar değiştirilmemiştir.

## Test yaklaşımı

Generation testleri gerçek bekleme sürelerine bağlı değildir; eski port
cevabı Completer ile tutulur. Yeni repository yüklenmeden eski future'ı
tamamlayarak yarışı gizlemek yoktur. Gözlenen state'lerde eski tercihlerin
yayınlanmadığı, eski queued yazımların çağrılmadığı ve yeni tercihlerin hata
tarafından geri alınmadığı ayrı assert edilir.

Mevcut unit/widget/gerçek SQLite suite; durum geçişi, filtre/pagination,
decision/undo/review idempotency, transaction rollback, execution/recovery
UNKNOWN, izin/favori fence'i ve TR/EN erişilebilirlik için yeniden koşulmalıdır.
Eşleşmeler [traceability](traceability.md) içindedir. Bu belgede test sayısı veya
coverage yüzdesi önceki ENG'lerden kopyalanmamıştır.

## Gerçek yerel doğrulama

| Komut/kontrol | Sonuç |
|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS |
| Format ve `flutter analyze --no-pub` | PASS; analiz 7.5 s |
| `flutter test --no-pub --coverage --reporter expanded` | **776/776 PASS / 63.6 s** |
| LCOV (raporlanan tüm dosyalar) | 6660/8306 satır, %80.18 |
| `.g.dart` ve üretilmiş l10n hariç | 5978/6551 satır, %91.25 |
| Yerel kanıt | `build/eng26/coverage.log`, `coverage/lcov.info`, `build/eng26/coverage-summary.json` |
| Yeni Android / iOS / fiziksel profil | NOT RUN / BLOCKED / NOT RUN |

Denominator yalnız LCOV içinde raporlanan satırlardır; hiç import edilmemiş
dosyaların tamamını kapsadığı iddia edilmez. Oran güvenlik veya native kabulü
yerine geçmez. Codegen/token/APK son birleşik snapshot'ta doğrulanır.

Yeni generation'da controller kuyruğu sıfırlanır; önceki generation'ın bekleyen
IO'su yeni repository yüklemesini geciktirmez. Eski cevaplar ve queued işler
generation kontrolüyle reddedilir. Dört yeni kontrollü regresyon bu pakette geçti.

## Açık kabul ve riskler

Android ENG-19 gerçek sistem iptali/onayı/Activity kabulü henüz tamamlanmadığı
için üretim taşıma kapısı false kalır. Yeni host suite, bu kapıyı açmaz veya
cihaz matrisini PASS yapmaz. Sonuç ve geçmiş testleri sentetik DB kullanır;
kişisel fotoğraf içerikleri, yolları veya kimlikleri loglanmaz.

ENG-27 fake E2E/gerçek cihaz/privacy matrisi, ENG-28 profile ölçümleri ve
ENG-29/30 CI/signing/politika/beta kabulü ayrı takip edilir. Önceki cihaz
kanıtları kendi ortam/tarihiyle geçerlidir; birleşik yeni ürün sürümü için
tekrarlanmış sayılmaz. iOS native/DB/backup desteği BLOCKED kalır.

Repository replacement, yeni bağımlılığın yeni generation'da çalışmasını
gerektirir. Önceden başlamış bir eski port IO'su fiziksel olarak iptal
edilemeyebilir; controller yalnız eski cevabın yayınlanmasını ve başlamamış
eski komutların çalışmasını engeller. Port/DB işleminin kalıcı yan etkisi
varsa bunun sonucu daha sonra doğru repository üzerinden okunmalıdır.

Rollback test/doküman katkısını kaldırabilir; ürün DB'si, journal veya native
receipt silinmez. Kaynakta concurrency düzeltmesi yapılırsa rollback'in eski
generation problemini geri getirmediği ayrıca değerlendirilmelidir.

## PR açıklaması taslağı

**Başlık:** `test: trace product requirements and cover stale preference generations (ENG-26)`

FR/NFR gereksinimlerini mevcut test senaryoları ve platform sınırlarıyla eşleyen
izlenebilirlik matrisi ekler. Kontrollü Future testleri repository değişimi
sırasında eski IO'nun yeni tercihlere engel olmamasını, geç eski başarı/hata
cevabının state'i ezmemesini ve queued eski yazımların başlamamasını doğrular.
Failed preference patch'inden sonra bağımsız language/onboarding kuyruğunun
ilerlemesi de korunur.

Doğrulama: root son analyze/full suite/coverage sonuçlarını ekleyecek. Bu
taslakta coverage PENDING, yeni Android cihaz kabulü NOT RUN ve iOS BLOCKED.
Üretim taşıma kapısı kapalı kalır; şema/paket/native değişikliği yoktur.

Taban: son yerel `feature/eng-25` ve önceki bağlı ENG teslimleri. Kaynak
düzeltmeleri ve son test sayıları gerçek koşudan sonra PR metnine eklenmelidir.
Bu metin GitHub'da PR açıldığı veya issue kapatıldığı anlamına gelmez.

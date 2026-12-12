> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-24 teslimi — Sonuç ve geçmiş

12 Aralık 2026. Yerel çalışma `feature/eng-24` dalındadır; ENG-23 ve önceki
bağımlı yerel teslimlerin üzerinde hazırlanır. Önceki görevlerin bekleyen
platform kabulü korunur. Kullanıcının GitHub kapanışlarını kendisinin yapacağı
talimatı geçerlidir; bu belge commit/push/PR/merge veya issue kapatma yapıldığı
anlamına gelmez.

## Davranış

Sonuç ekranı son Tut/Aday/kararsız item sayılarını, ayrı native sonuçları ve
yalnız doğrulanmış success metadata'sının potansiyel boyutunu gösterir.
UNKNOWN başarı sayılmaz, null boyut sıfır diye sunulmaz ve sistem çöp kutusunun
alanı hemen boşalttığı iddia edilmez. Decision event/undo sayısı istatistiği
şişirmez; aggregate item'ları iki kez sayılmaz.

Yerel geçmiş 20'lik timestamp/id cursor sayfalarında gösterilir. Kullanıcı
sonucu salt okunur açabilir veya ayrıca onaylayarak terminal yerel geçmişi
temizleyebilir. Global unresolved işlem bu temizlemeyi engeller; transaction
FK sırasını ve korunan oturumlarla paylaşılan medya referanslarını korur.
Galeri/izin/native API çağrısı yapılmaz.

[Sonuç sözleşmesi](session-results.md) hesapları, null boyut anlamını,
sayfalama, temizleme ve riskleri ayrıntılandırır.

## Değişen dosyalar

| Dosya / grup | Teknik gerekçe |
|---|---|
| `lib/features/cleaning/domain/session_results_repository.dart` | Saf Dart summary, cursor, immutable sayfa ve detail/history/clear portu. |
| `lib/features/cleaning/data/drift_session_results_repository.dart` | Son karar SQL aggregate'ı, çocuk receipt doğrulaması/dedup, verified metadata boyutu, stable keyset sayfası ve FK-safe temizleme transaction'ı. |
| `lib/features/cleaning/session_results_providers.dart` | Port composition, ayrı detail/page okumaları ve recovery sonrası yenilenme. |
| `lib/features/cleaning/presentation/result_screen.dart` | Salt okunur DB sonucu, bilinmeyen boyut ve ayrı native sayılar; güvenli Home/geçmiş çıkışı. |
| `lib/features/cleaning/presentation/history_screen.dart` | Mevcut sayfa, önceki/sonraki cursor, read-only ayrıntı, açık temizleme onayı ve single-flight. |
| `test/features/cleaning/session_results_repository_test.dart` | Gerçek SQLite ile final karar, null boyut, partial/cancel/unknown, aggregate/duplicate receipt, paging, shared ref, unresolved ve rollback sınırları. |
| `test/features/cleaning/session_results_screen_test.dart` | Sentetik portlarla izin/galeri/native bağımsızlığı, okuma retry'sı, açık onay/iptal, tek temizlik ve TR/EN küçük ekran. |
| `docs/session-results.md`, bu teslim belgesi | Veri sözleşmesi, cihaz kabulü, riskler ve PR taslağı. |

AppRouteScreen gerçek sonuç/geçmiş ekranlarına bağlandı. 18 TR/EN anahtarı,
ARB, üretilen l10n ve copy eşlemeleri tamamlandı.

Ürün v1 şeması, paket sürümü, lockfile ve native/iOS kaynakları değiştirilmez.
Üretim taşıma kapısı false kalır. History okuyucusu recovery yerine geçmez;
tanınmayan journal veya UNKNOWN sonucu yeniden göndermez/onarmaz.

## Yerel otomatik doğrulama

| Komut/kontrol | Sonuç |
|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS; paket/lockfile değişmedi |
| `flutter gen-l10n` ve `dart format lib test integration_test test_driver` | PASS |
| `flutter analyze --no-pub` | PASS / 6.2 s |
| Hedefli feature/navigasyon testleri | PASS / 28 test / 6.4 s |
| `flutter test --no-pub --reporter expanded` | **746/746 PASS / 28.5 s** |
| Loglar | `build/eng24/` (ignored, yerel doğrulama çıktısı) |
| Codegen/token/debug APK/yeni verification snapshot | Son birleşik kaynakta tekrar doğrulanacak; bu aşamada ayrıca PASS iddiası yok |
| Gerçek Android manuel kabul/TalkBack | NOT RUN |
| iOS build/cihaz/VoiceOver | BLOCKED — Mac/Xcode ve doğrulanmış native destek yok |

İlk hedefli koşudaki 4 hata; gerçek DB açılışı/kapanışı, lazy liste görünürlüğü ve scope teardown düzeltilerek giderildi.

Üretim taşıma kapısı false kalır. Yeni commit/push/merge veya issue kapanışı yapılmadı.

## Manuel kabul

Yalnız sentetik geçmiş ve üretilmiş fixture kullanılarak şunlar denenmelidir:

1. Completed, partial, cancelled, UNKNOWN ve boş oturum sonuçları DB ile
   karşılaştırılır; karar geçmişi/undo çift sayılmamalıdır.
2. Bilinmeyen boyut açıkça belirtilmeli; bayt birimi ve potansiyel ifade görünür
   olmalıdır. Sistem çöp kutusuna taşınma hemen boşalan alan diye sunulmaz.
3. Fotoğraf izni kapalıyken geçmiş ve sonuç okunabilmeli; fotoğraf/thumbnail
   yüklenmemeli veya yeni izin/sistem onayı açılmamalıdır.
4. Eşit tarihli 20'den fazla satırda ileri/geri ve read-only ayrıntı doğru
   oturumu göstermelidir. Recovery sonrası sonuç yenilenmelidir.
5. Temizleme diyaloğunda iptal kaydı korumalıdır; açık onay yalnız terminal
   yerel geçmişi kaldırmalı, aktif/paused/review ve paylaşılan metadata kalmalıdır.
6. Bekleyen native kayıt veya recovery olduğunda temizleme durmalı; gerçek
   fotoğraflar ve sistem çöp kutusu etkilenmemelidir.
7. TR/EN, 320px/%200, iki tema ve ekran okuyucu odak/duyurusu cihazda kontrol
   edilmelidir. Host widget sonuçları insan cihaz kabulünün yerine geçmez.

Bu manuel adımlar **NOT RUN**. Native journal unresolved iken test için veri
temizlenmez veya kayıtları atlatmak amacıyla APK değiştirilmez. Gerçek fixture
taşıması gerekirse öncesinde ayrı açık kullanıcı yetkisi alınır; kişisel
fotoğraf kullanılmaz. Bu görev iOS desteği eklemez veya üretim kapısı açmaz.

## Risk ve rollback

Metadata boyutu tahmindir; retention ve sonradan medya değişikliği gerçek
depolama etkisini değiştirebilir. Timestamp/id cursor sayfalama tüm gezinme
boyunca değişmez snapshot değildir; recovery tarihi değiştirirse liste ilk
sayfadan yenilenmelidir. Büyük tek oturumun receipt okuma maliyeti ayrıca
profil gerektirir; 20 satır sınırı tek oturumun receipt sayısını sınırlamaz.

Başarılı geçmiş temizliği yerel kayıtları kalıcı kaldırır; kod revert'i bu
kayıtları geri getirmez. Transaction hatasında bütün değişiklikler rollback
olur. Rollback yeni ekran/provider/route bağlarını geri alırken kalan
journal ve unresolved engelini korumalıdır. Galeri veya native receipt
depolarına dokunulmaz.

## PR açıklaması taslağı

**Başlık:** `feat: show honest session results and local history (ENG-24)`

Sonuç/geçmiş ekranlarını kalıcı DB özetlerine bağlar. İstatistikler son item
kararlarından türetilir; undo/event sayısı sonucu şişirmez. Aggregate
item'ları ve yinelenen receipt'ler çift sayılmaz; doğrulanmış taşıma, iptal,
başarısız, belirsiz ve gönderilmemiş sonuçlar ayrılır. Boyut yalnız doğrulanmış
success metadata'sının potansiyel bayt tahminidir; null boyutlar ayrıca
gösterilir ve hemen boşalan alan iddiası yoktur.

Geçmiş timestamp/id ile 20'lik sayfalarda okunur. Ayrı uygulama onayı sonrası
terminal yerel geçmiş FK sırasıyla temizlenebilir; global pending gate ve
korunan oturumlarla paylaşılan referanslar korunur. Galeri/native API çağrısı,
şema/paket değişikliği ve taşıma kapısını açan kod yoktur.

Doğrulama: analiz temiz, 28 hedefli ve 746/746 tam host test PASS. Route/l10n
entegrasyonu tamamlandı. Gerçek Android manuel kabulü NOT RUN, iOS BLOCKED.

Taban: yerel `feature/eng-23` teslimi ve önceki bağımlı ENG dalları.
Yayımlama/birleştirme sırası ayrı çözülmelidir. Bu metin GitHub'da PR açıldığı
veya issue kapatıldığı anlamına gelmez.

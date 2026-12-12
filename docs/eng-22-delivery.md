> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-22 teslimi — Hata kurtarma ve doğrulama

12 Aralık 2026. Yerel çalışma `feature/eng-22` dalındadır; önceki ENG-21
tesliminin üzerinde geliştirilir. Önceki işlerin bekleyen platform kabulü bu
görevle kapanmaz. Kullanıcı GitHub kapanışlarını kendisinin yapacağını belirtti.
Bu teslim belgesi commit/push/PR/merge veya issue kapatma yapıldığını iddia etmez.

## Son davranış

Başlangıç ve foreground dönüşünde bekleyen journal okunur; yeni taşıma isteği
gönderilmez. Gönderilmemiş partiler durdurulur, REQUESTED/UNKNOWN partiler
aynı sabit kimlikleriyle salt okunur kontrol edilir. Kalıcı lease eski
kontrolün geç cevabını engeller; mevcut terminal receipt'ler korunur. İzin,
destek veya kanıt yetersizse UNKNOWN ve yeni işlem engeli sürer. Kullanıcı
yalnızca **İşlem durumunu kontrol et** aksiyonunu kullanabilir.

Canlı sistem onayıyla recovery aynı sahiplik kilidini kullanır; sistem
penceresinden foreground dönüşü, sonuç yazmayı bekleyen executor'ın journal'ını
erken devralmaz. Doğrulama tamamlandığında oturum raporu/revision atomik
güncellenir ve uygulamadaki belirsizlik kilidi kalıcı sonuçla eşleştirilir.

[Kurtarma sözleşmesi](trash-recovery.md), durumlar, kanıt kuralları, lifecycle
sınırları ve cihaz kabul adımlarını ayrıntılandırır.

## Değişen dosyalar ve gerekçe

| Dosya / grup | Amaç |
|---|---|
| `lib/features/cleaning/domain/trash_recovery_repository.dart` | Saf Dart inventory, immutable recovery snapshot/rapor, lease ve apply portu. |
| `lib/features/cleaning/data/drift_trash_recovery_repository.dart` | v1 journal doğrulaması, STAGED durdurma, kalıcı lease, item/aggregate/session transaction'ı. |
| `lib/features/cleaning/application/reconcile_trash.dart` | Güncel izin/capability ve yalnız read-only reconcile; yetersiz kanıtta UNKNOWN. |
| `lib/features/cleaning/application/trash_work_lock.dart` | Canlı executor/recovery ortak sahiplik kilidi. |
| `lib/features/cleaning/application/execute_trash.dart` ve `trash_execution_providers.dart` | Mevcut yürütmeyi aynı kilide bağlar; üretim kapısı false kalır. |
| `lib/features/cleaning/trash_recovery_providers.dart` | Repository/use case composition, tek kontrol, busy/blocked/failure/rapor durumu. |
| `lib/app/presentation/app_trash_recovery.dart`, `lib/app/gallery_cleaner_app.dart` | İlk frame ve resumed olayında salt okunur kontrol. |
| `lib/features/cleaning/application/swipe_controller.dart` | Recovery sırasında yazım engeli, doğrulama sonrası kalıcı raporla `trashInDoubt` çözümü. |
| `lib/features/cleaning/presentation/widgets/trash_recovery_panel.dart` | Tekrarlanan sistem isteği olmadan belirsizlik, loading, hata ve manuel kontrol. |
| Home, Review, swipe/undo ve `lib/app/presentation/app_route_screen.dart` | Recovery görünürlüğü, yazım/yeni oturum engelleri, izin reddinde de durum paneli ve salt okunur sonuç yüzeyi. |
| `lib/l10n/app_{tr,en}.arb`, üretilen l10n çıktıları | Dört yeni recovery metni; TR/EN eşleşmesi. |
| `docs/design/copy.md`, `docs/design/l10n-key-map.json` | Yeni metinlerin envanteri ve eşlemesi. |
| `test/features/cleaning/trash_recovery_test.dart` | Fake native/izin portları ve gerçek SQLite ile crash, receipt, lease, UNKNOWN ve hata sınırları. |
| `test/features/cleaning/trash_recovery_panel_test.dart` | İzole UI durumu, manuel kontrol, busy engeli, TR/EN 320px/%200. |
| Uygulama/controller testleri | Startup/resume entegrasyonu ve canlı yürütmeyle recovery yarışının regresyonları. |
| `docs/trash-recovery.md`, bu teslim belgesi | Sözleşme, cihaz kabulü, riskler ve PR taslağı. |

DB tablosu, migration, lockfile, paket sürümü veya native/PhotoKit davranışı
değiştirilmez. Kaynak manifesti ve son değişen dosya dökümü, root doğrulama
kaydına eklenmelidir; önceki ENG teslimlerinden taşınan değişiklikler ENG-22'ye
aitmiş gibi gösterilmemelidir.

## Doğrulama kaydı

Flutter 3.44.0 / Dart 3.12.0 / Windows host üzerinde son ENG-22 kaynaklarıyla
aşağıdaki kontroller geçti. Bu sonuçlar yerel kaynak ağacınındır; henüz yeni bir
commit'in bağımsız temiz checkout doğrulaması, kaynak manifesti veya APK hash'i
kaydedilmedi. Önceki ENG-21 sonuçları ENG-22 sonucu olarak kullanılmaz.

| Kontrol | Sonuç |
|---|---|
| `flutter analyze --no-pub` | **No issues found / PASS / exit0 / 6,3 s**. |
| Hedefli recovery application/SQLite/widget testleri | **85 PASS**; tam paketle örtüşür. |
| Hedefli navigation/undo/composition testleri | **56 PASS**; tam paketle örtüşür. |
| `flutter test --no-pub --reporter expanded` | **681/681 PASS / exit0 / 31,6 s**. |
| `flutter build apk --debug --no-pub --target lib/main.dart` | **PASS / exit0 / 61,5 s**; Gradle **57,6 s**. Kurulum yapılmadı. |
| Lockfile/pub, build_runner, gen-l10n, format ve token kontrolünün ayrı kanıtı | Bu kayıtta ayrı sonuç eklenmedi; yeni commit/temiz checkout doğrulaması bekliyor. |
| Gerçek Android sistem onayı/iptali, foreground/background ve süreç ölümü | **NOT RUN**; cihaz kabulü gerekli. |
| iOS native ve gerçek iPhone | **BLOCKED**; Mac/Xcode erişimi ve platform desteği gerekli. |
| İnsan TalkBack ve mağaza/CI kabulü | **NOT RUN**; iOS/VoiceOver **BLOCKED**. |

İlk analiz **FAIL** verdi: yeni kodda brace lint'leri düzeltildi. İlk tam test
koşusu route/harness ve composition beklentileri nedeniyle başarısızdı. Başlangıç
artık gerçekten recovery journal okuduğundan eski DB-free startup beklentisi,
üretim composition + gerçek in-memory SQLite ile güvenli tarama testine
dönüştürüldü. Navigation testlerinin bağımsız sentetik oturum deposuna boş bir
recovery deposu verildi; gerçek DB hatası bu testleri ilgisiz biçimde bloklamaz.
Confirmation kontrolleri kaydırılarak görünür hale getirildi ve panel testi
gerçek uygulama temasıyla çalıştırıldı. Önceki assertion'lar kaldırılmadı, test
skip edilmedi; son tam koşu yukarıdaki **681/681 PASS** sonucudur.

Recovery sonrasında ek router refresh listener'ı kaldırıldı;
`lib/app/router.dart` ENG-22 kaynak değişikliği içermez. Startup/resume kontrolü
`AppTrashRecovery` ve controller üzerinden, mevcut route/izin akışı korunarak
yürür. İzin reddedilmiş olsa da permission ekranında recovery açıklaması ve
salt okunur durum kontrolü görünür. Testler sentetik fixture kullanır; fotoğraf
içeriği, kimliği veya dosya yolu ürün loglarına yazılmaz.

## Manuel kabul ve açık sınırlar

**Üretim taşıma kapısı kapalıdır.** Android'in gerçek sistem iptali/onayı ve
lifecycle kabulü henüz yoktur. Bu belge yeni APK'nın telefona kurulduğunu veya
gerçek fotoğraf taşındığını iddia etmez. Yalnız üretilmiş fixture'larla ve açık
fixture taşıma yetkisiyle [manuel plan](trash-recovery.md#doğrulama-ve-manuel-kabul)
uygulanmalıdır. Native journal unresolved iken veri temizliği veya kayıtları
atlatmak için APK değiştirme yapılmaz.

UNKNOWN, geçersiz/legacy journal veya desteklenmeyen platformda yeni işlem
açılmaz. Manuel durum kontrolü sistem onayı açmaz. İzin kaybı ve görünmeyen
fotoğraf başarı/iptal kanıtı değildir. Sonuç/geçmiş ürün ekranları ENG-24,
yeniden açılışta aktif/paused oturum keşfi ENG-23 kapsamındadır.

## Risk ve rollback

Journal okuyucuları `RECOVERING:<lease>` ve NOT_REQUESTED ayrımını korumalıdır.
Bozuk/legacy veri için güvenli duruş kalıcı olabilir; kullanıcıya veri silerek
veya UNKNOWN'u failed/success yaparak geçiş sunulmaz. Aynı oturumun önceki
native geçmişi yeni işlem/düzenleme kurallarına tabi kalır; recovery bu
geçmişi silmez. Yerel ENG-18/19/20/21 bağımlılıkları yayımlanmadan bu dalın
tek başına main'e alınması doğru tabanı oluşturmaz.

Rollback yeni UI/lifecycle bağını kaldırabilir; üretim kapısı kapalı ve journal
korunur. Önceki sürümün UNKNOWN/RECOVERING kayıtlarını güvenli biçimde blokladığı
doğrulanmadan geri sürüm dağıtılmaz. Revert sistem çöp kutusuna taşınmış bir
fotoğrafı geri getirmez.

## PR açıklaması taslağı

**Başlık:** `feat: reconcile pending trash operations safely (ENG-22)`

Uygulama açılışında, foreground dönüşünde ve manuel durum kontrolünde önceki
trash journal'ını salt okunur doğrular. Gönderilmemiş partileri durdurur;
REQUESTED/UNKNOWN partilerin sabit item kümesini reconcile eder. Kalıcı lease
geç sonuçları engeller ve doğrulanmış receipt'leri korur. İzin/destek kaybı,
timeout, hatalı cevap veya DB hatasında belirsizlik ve yeni işlem kilidi sürer;
hiçbir taşıma isteği yeniden gönderilmez.

Canlı sistem yürütmesi ve recovery ortak kilit kullanır. Home/Review/sonuç ve
izin yüzeylerinde TR/EN durum kontrolü sunulur. Üretim taşıma kapısı Android gerçek
cihaz kabulüne kadar false; iOS native desteği BLOCKED kalır. Şema/paket/native
değişikliği yoktur.

Doğrulama: **681/681 host test PASS**, analiz temiz; normal Android debug APK
derlendi. Yeni commit'in temiz checkout doğrulaması henüz yoktur. Gerçek Android
lifecycle/sistem onayı **NOT RUN**, iOS **BLOCKED**. Bu kabul maddeleri
tamamlanmadan issue kapanışı veya üretim kapısının açılması önerilmez.

Taban/bağımlılık: yerel `feature/eng-21` teslimi ve onun önceki ENG dalları;
yayımlama/birleştirme sırası ayrı çözülecektir. Bu metin PR'ın GitHub'da
açıldığını ifade etmez.

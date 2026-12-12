> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# MVP 1 yerel geliştirme teslimi

12 Aralık 2026. Birleşik kaynak `feature/eng30` dalında, `.worktrees/eng-30`
çalışma ağacındadır. Önceki bağımlı ENG kaynakları korunarak bir araya getirildi.
Yeni commit/push/merge/PR veya issue kapanışı yapılmadı. Taban commit
`ae4dbe213707f8680827b84ef7f55d8969ad856a`; bekleyen değişiklikler ayrıca kaynak
manifestiyle tanımlanır. Bu HEAD hash'i yeni geliştirmenin commit'i değildir.

Normal uygulama ilk açılış/izin, filtre, gerçek fotoğraf swipe, karar/undo,
Review, kalıcı resume, sonuç/geçmiş ve ayar ekranlarını bağlar. ENG-22 recovery
pending journal'ı salt okunur uzlaştırır; belirsiz sistem isteğini tekrar
göndermez. Kişisel fotoğraf veya fiziksel native işlem kullanılmadı.

## Kapsam ve teknik gerekçe

| Alan | Dosyalar/sözleşme | Sonuç |
|---|---|---|
| Recovery | `reconcile_trash.dart`, `drift_trash_recovery_repository.dart`, recovery provider/panel/lifecycle | Lease, immutable batch ve terminal receipt koruması; live native işiyle ortak kilit |
| Resume | `resume_session.dart`, `drift_resume_repository.dart`, launch source ve kayıtlı oturum listesi | DB discovery, permission/scope pin, CAS ve NULL karar koruyan skip |
| Sonuç/geçmiş | `drift_session_results_repository.dart`, `result_screen.dart`, `history_screen.dart` | Final kararlar, ayrı native sonuçlar, potansiyel bayt/null ve onaylı yerel clear |
| Ayarlar | `features/settings/`, `preferences_welcome_state_source.dart`, app composition | Seri key patch, kalıcı tema/TR/EN/welcome ve sabit router/kilit |
| Kalite | `traceability.md`, generation/E2E/50k testleri | Yarış, no-resend recovery ve büyük sentetik DB doğrulaması |
| CI/yayın hazırlığı | `.github/workflows/ci.yml`, release/privacy taslakları | Read-only doğrulama/debug artefact; yayın kapıları açık |

SQLite/Drift, saf Dart domain, Riverpod/GoRouter ve frozen v1 şema korunur.
Paket sürümü, uygulama kimliği ve üretim taşıma kapısı değiştirilmedi.

## Birleşik doğrulama

İzole çalışma ağacı `.worktrees/verification-eng30-20261212`, temiz taban commit'i
üzerine bekleyen kaynak snapshot'ı kopyalanarak oluşturuldu. İlk 780-test snapshot'ı
üzerine son iki geçmiş koruma regresyonu ve app-scoped native CI hedefi aktarıldı;
son kaynağın tüm sırası aşağıda tekrar geçti. Bu, yeni commit'in temiz checkout'u
değildir; uncommitted kaynak manifestiyle izlenen ayrı verification ağacıdır.

Flutter **3.44.0**, revision `559ffa3f75e7402d65a8def9c28389a9b2e6fe42`, Dart **3.12.0**.

| Komut | Sonuç | Süre |
|---|---|---:|
| `flutter pub get --offline --enforce-lockfile` | PASS / exit 0 | 3.8 s |
| `dart run build_runner build` | PASS / exit 0 | 25.6 s |
| `flutter gen-l10n` | PASS / exit 0 | 2.0 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / exit 0 | 2.0 s |
| `flutter analyze --no-pub` | PASS / exit 0 | 7.3 s |
| `flutter test --no-pub --coverage --reporter expanded` | PASS / exit 0; 782/782 test | 66.5 s |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit 0 | 1.9 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` | PASS / exit 0 | 14.9 s |
| `android/gradlew.bat :app:testDebugUnitTest --offline --no-daemon` | PASS / exit 0; 25 JUnit test | 25.3 s |

Kaynak manifesti: **325 dosya**, SHA-256
`5313479e901dc2868f2718b531280e2ea6178dead9f53dc49dd2b56188097592`. Kapsam: Git'in izlediği/yeni kaynak ve konfigürasyon;
Markdown/docs hariç, UTF-8 CRLF→LF normalizasyonu, binary byte'lar değişmez.
Source/verification eşitliği ve altı protected dosyanın HEAD ile eşitliği ayrıca
kontrol edilir. Codegen/l10n sonrası kaynak/lockfile/frozen v1 drift'i yoktur.

LCOV raporlanan tüm satırlar: **6686/8301 (%80.54)**;
`.g.dart` ve üretilen l10n hariç **6004/6546 (%91.72)**.
Hiç raporlanmamış dosyalar denominator'a eklenmiş sayılmaz; oran native/cihaz
güvenlik kabulü değildir. Native JUnit: **25 test, 0 failure/error/skip**.

Normal debug APK: `build/delivery/gallery-cleaner-eng30-debug.apk`
(168745812 byte), SHA-256 `08e25ec60d3bf4fe483e75d126adacb16302c1e5a8a92cb5438b32b55675a005`. Bu artefact son manifestle
eşleşen verification kaynağından üretildi; telefona kurulmadı. Release signing,
AAB/IPA veya mağaza upload yapılmadı.

Yerel kanıt: `build/eng30/verification-summary.json`, `verification-logs/`,
`build/delivery/source-manifest.json`, `lcov.info` ve APK digest'i. Bu build
çıktıları Git dışıdır. Yeni kod commit/push edilmedi; `main` değiştirilmedi.

Son iki regresyon, terminal etiketine rağmen UNKNOWN/tanınmayan receipt içeren
geçmişin hiçbir event/item/receipt/metadata kaybetmeden korunduğunu doğrular.
Önceki aşama hata/düzeltmeleri ilgili ENG teslimlerindedir. İlk genel Gradle
`testDebugUnitTest --offline` komutu uygulama dışındaki integration_test plugin
testlerine de gitti ve cache'te olmayan Mockito 5.8.0 nedeniyle FAIL oldu;
test assertion'ı kaldırılmadı. CI ve yerel hedef uygulama testlerine
`:app:testDebugUnitTest` olarak düzeltildi ve yukarıdaki JUnit paketi geçti.
İlk loglar verification `build/eng30/initial-verification/` altında korunur.
Mevcut photo_manager KGP/deprecation uyarısı derlemeyi durdurmadı; sürüm yükseltme
bu kapsama eklenmedi. GitHub workflow YAML/pin/contents-read kontrolü PASS;
uzaktaki GitHub runtime NOT RUN.

## Açık kabul ve yayın kararı

**NO-GO.** Gerçek Android sistem iptal/onay/lifecycle ve ürün akışı, profile/
TalkBack, uzak Linux CI, kalıcı kimlik ve signing/politika kapıları açık.
iOS Mac/Xcode/PhotoKit/cihaz doğrulaması BLOCKED. Ürün taşıma kapısı false kalır.
[Açık işler](known-issues.md), [kabul listesi](release-checklist.md),
[resmî yayın kaynakları](release-sources.md) ekibin takip listesidir.

## İnceleme ve PR taslağı

Başlık: `feat: complete persisted MVP flows and verification tooling`.

Kurtarma, kaldığı yerden devam, dürüst sonuç/geçmiş ve kalıcı tercihler normal
uygulamaya bağlanır. Sentetik tam akış, eski preference cevabı ve 50k metadata/
receipt regresyonları; gereksinim eşleştirmesi ve SHA pinli CI eklenir. Swipe
karar kaydeder; native yürütme yalnız test override'ında açılır. Üretim/native ve
mağaza kapıları gerçek kabul gelene kadar kapalıdır.

Önceki yerel ENG-18–29 bağımlılıkları bu snapshot içindedir; main'e teslim
edilmeden ekip diff'i ve birleştirme sırasını incelemelidir. Bu metin PR açıldığı
veya yayımlama onayı verildiği anlamına gelmez. Rollback yerel kodu geri alır;
sistem çöp kutusundaki bir fotoğrafı veya kullanıcı onayıyla temizlenmiş yerel
geçmişi kendiliğinden geri getirmez.

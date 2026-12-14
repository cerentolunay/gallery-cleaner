# Gereksinim–test eşleştirmesi

12 Aralık 2026; kaynak gereksinimler [PRODUCT_REQUIREMENTS](PRODUCT_REQUIREMENTS.md),
çalışma sırası [DEVELOPMENT_ROADMAP](DEVELOPMENT_ROADMAP.md), yöntem
[TEST_STRATEGY](TEST_STRATEGY.md). Bu envanter testin bulunduğunu ve hangi
davranışı hedeflediğini gösterir; tek başına PASS veya platform kabulü değildir.
ENG-26 coverage koşusunda **776/776 test PASS**; gerçek sonuçlar
[ENG-26 teslimine](eng-26-delivery.md) ve [test kanıtına](test-evidence.md)
eklenmelidir. Önceki ENG sonuçları yeni birleşik snapshot'ın yerine kullanılamaz.

## Ürün gereksinimleri

| ID | Beklenen davranış ve kritik örnek | Otomatik kaynaklar | Platform kabul sınırı |
|---|---|---|---|
| FR-01 | Denied/limited/revoked ayrımı; ilk açılış ve resume izin istemez; eski erişim cevabı yeni durumu ezmez. | [gallery_permission_controller_test](../test/features/gallery/gallery_permission_controller_test.dart): eski cevap, background kapısı, tekrar resume'da sıfır request, ayarlardan ret. [gallery_permission_gate_test](../test/features/gallery/gallery_permission_gate_test.dart), [swipe_permission_regression_test](../test/features/cleaning/swipe_permission_regression_test.dart), [app_router_test](../test/app/app_router_test.dart). | Önceki Android kısmi izin kanıtı [cihaz regresyonunda](android-device-regression.md); yeni birleşik cihaz matrisi NOT RUN. Gerçek limited seçimi/üretici farkları ayrı kabul; iOS BLOCKED. |
| FR-02 | Albüm/tarih yalnız erişilebilir küme; stabil sıra, tekrar yok; tarih sınırları ve null tarih dürüst ele alınır. | [gallery_filter_test](../test/features/gallery/gallery_filter_test.dart): son gün/sonraki gece yarısı, leap day, UTC+3/DST ve boş albümde tüm galeriye fallback olmaması. [paged_gallery_controller_test](../test/features/gallery/paged_gallery_controller_test.dart), [paged_filter_test](../test/features/gallery/paged_filter_test.dart), [device_gallery_repository_test](../test/features/gallery/device_gallery_repository_test.dart), [session_repository_test](../test/features/cleaning/session_repository_test.dart). | Host sahte galeri platform enumerasyonunu kanıtlamaz. Önceki fixture kanıtı korunur; son cihaz regresyonu NOT RUN, iOS BLOCKED. |
| FR-03 | Swipe/buton aynı karar yoluna gider; çift giriş tek event; kararın kendisi native taşıma başlatmaz. | [photo_card_test](../test/features/cleaning/photo_card_test.dart): gesture/buton, animasyon sırasında tekrar, semantic action ve klavye. [decision_repository_test](../test/features/cleaning/decision_repository_test.dart): aynı event replay, payload çakışması, aynı revision'da yarış, rollback. [decision_screen_integration_test](../test/features/cleaning/decision_screen_integration_test.dart), [swipe_controller_test](../test/features/cleaning/swipe_controller_test.dart). | Host fake-native sayaçları ile cihazın sistem API kabulü farklıdır. Yeni cihaz testi NOT RUN. |
| FR-04 | Son geçerli karar LIFO telafi eventiyle geri alınır; yeni native geçmişi undo ile geri getirilmiş sayılmaz. | [undo_test](../test/features/cleaning/undo_test.dart): ilk kartta hedef yok, telafi event'ini undo etmeme, aynı ID replay, native durumlarında ret, paused/Review davranışı. [undo_controller_test](../test/features/cleaning/undo_controller_test.dart), [undo_screen_integration_test](../test/features/cleaning/undo_screen_integration_test.dart), [undo_navigation_test](../test/app/undo_navigation_test.dart). | Fiziksel swipe/geri dönme ve ekran okuyucu kabulü NOT RUN. Sistem çöp kutusundan geri yükleme bu uygulamanın işlemi değildir. |
| FR-05 | Review adayları tek/toplu çıkarır; stale revision ve izin/favori değişimiyle eski onay kullanılamaz. | [review_repository_test](../test/features/cleaning/review_repository_test.dart): 103 aday, atomik clear/replay, çıkarılan adayın snapshot'a girmemesi, commit fence/rollback. [review_screen_integration_test](../test/features/cleaning/review_screen_integration_test.dart), [review_write_controller_test](../test/features/cleaning/review_write_controller_test.dart). | Gerçek Android albüm/izin değişimiyle yeni Review kabulü NOT RUN; iOS BLOCKED. |
| FR-06 | Açık uygulama onayı ve OS yetkisi; kalıcı silme fallback'i yok; iptal/partial/UNKNOWN ayrı; belirsizlikte yeni istek yok. | [trash_execution_test](../test/features/cleaning/trash_execution_test.dart): REQUESTED önce commit, 201 öğe/100'lük partiler, çift onay, iptalde kalanların durması, lost ACK, timeout/geç cevap. [trash_execution_screen_test](../test/features/cleaning/trash_execution_screen_test.dart), [trash_channel_test](../test/platform/trash_channel_test.dart), [trash_recovery_test](../test/features/cleaning/trash_recovery_test.dart), [trash_recovery_lifecycle_test](../test/app/trash_recovery_lifecycle_test.dart), [unsupported_trash_gateway_test](../test/features/cleaning/unsupported_trash_gateway_test.dart), [trash_gateway_factory_test](../test/platform/trash_gateway_factory_test.dart). Native core ayrıca [TrashCoreTest](../android/app/src/test/kotlin/test/gallerycleaner/gallery_cleaner/TrashCoreTest.kt) ve [TrashProbePolicyTest](../android/app/src/test/kotlin/test/gallerycleaner/gallery_cleaner/TrashProbePolicyTest.kt). | Android ENG-19 gerçek sistem iptali/onayı/Activity kabulü NOT RUN; ürün kapısı false. JVM/fake test bunu açmaz. iOS PhotoKit/native ve gerçek iPhone BLOCKED. |
| FR-07 | Cold start cursor/kararları korur; mevcut snapshot'a yeni galeri öğesi eklenmez; görünmezliği hatalı karar veya başarı saymaz. | [resume_session_test](../test/features/cleaning/resume_session_test.dart): cold discovery, paused resume, yalnız kesin eksikte cursor atlama/NULL karar, ret/revoked durumunda atlamama, stale cursor, commit rollback ve SQLite yeniden açılışı. [resume_screen_integration_test](../test/features/cleaning/resume_screen_integration_test.dart), [drift_launch_state_source_test](../test/app/drift_launch_state_source_test.dart), [session_controller_test](../test/features/cleaning/session_controller_test.dart). | Dosya close/reopen testi gerçek OS force-stop değildir. Yeni Android foreground/force-stop kabulü NOT RUN; iOS BLOCKED. |
| FR-08 | Güncel favori true veya bilinmiyorsa aday kapalı; Tut güvenli kalır; koruma kapatılabilir ayar gibi sunulmaz. | [decision_repository_test](../test/features/cleaning/decision_repository_test.dart): fresh favorite true/null. [swipe_screen_test](../test/features/cleaning/swipe_screen_test.dart), [review_repository_test](../test/features/cleaning/review_repository_test.dart), [trash_execution_test](../test/features/cleaning/trash_execution_test.dart): OS onayı sırasında sonraki partide favori değişimi. [settings_screen_test](../test/features/settings/settings_screen_test.dart): koruma açıklaması, switch/checkbox olmaması. | Üreticiye özgü favori metadata desteği gerçek cihazda doğrulanmalı; bilinmeyen metadata güvenli kapatır. Yeni kabul NOT RUN. |
| FR-09 | Sonuç son item kararlarından türetilir; aggregate/event/undo çift sayılmaz; verified success/iptal/failed/UNKNOWN/gönderilmemiş ayrı, null boyut ayrı. | [session_results_repository_test](../test/features/cleaning/session_results_repository_test.dart): final kararlar, mixed/cancel/null, STAGED/UNKNOWN, aggregate ve duplicate receipt, keyset, paylaşılan ref, global pending ve clear rollback. [session_results_screen_test](../test/features/cleaning/session_results_screen_test.dart): fotoğraf izni/galeri/native bağımsızlığı, açık temizleme onayı/iptali ve single-flight. | Çöp kutusu alanını hemen boşaltma iddiası yok. Yeni fiziksel sonuç/geçmiş kabulü NOT RUN; iOS BLOCKED. |
| FR-10 | TR/EN, büyük yazı, metinli durum, klavye/semantics, azaltılmış hareket ve yeterli tap target; tercihler kalıcı. | [gallery_components_test](../test/shared/gallery_components_test.dart), [theme_and_l10n_test](../test/shared/theme_and_l10n_test.dart), [photo_card_test](../test/features/cleaning/photo_card_test.dart), [settings_screen_test](../test/features/settings/settings_screen_test.dart): iki tema/dil 320px/%200 ve guideline kontrolleri. Review/result/recovery widget testleri küçük ekranı kapsar. [preferences_app_test](../test/app/preferences_app_test.dart): kayıtlı görünüm, router/kilit korunması, SQLite/new scope. [preferences_generation_test](../test/features/settings/preferences_generation_test.dart): eski repository cevabının yeni tercihi ezmemesi. | Host semantics/guideline testi insan TalkBack/VoiceOver kabulü değildir. Yeni insan cihaz kabulü NOT RUN; iOS VoiceOver BLOCKED. |
| NFR-01 | Fotoğraf upload/kişisel log yok; offline çekirdek; yerel hassas metadata backup kapsamı kontrollü. | [backup_policy_test](../test/infrastructure/database/backup_policy_test.dart): legacy/cloud/device-transfer DB dizini/sidecar dışlaması. Native/galeri exception'ları için router, swipe, permission ve kanal testlerinde sentetik özel ayrıntının UI'ya sızmaması. Sonuç ekranı testleri galeri/native bağımlılığı okunursa hata verir. | [ENG-27](eng27-safety-acceptance.md): Android sentetik offline 5/5 ve kendi UID/zaman penceresinde bilinen log marker denetimi PASS. Kaynak XML denetimi gerçek OS restore kanıtı değildir; offline/log marker sonucu ağ paketi yakalama veya tüm OS logları kanıtı değildir. iOS DB opener/backup BLOCKED. |
| NFR-02 | Bounded metadata/thumbnail cache, stabil paging; gerçek cihazda hedef 60 FPS/16,7 ms. | [paged_gallery_controller_test](../test/features/gallery/paged_gallery_controller_test.dart), [thumbnail_loader_test](../test/features/gallery/thumbnail_loader_test.dart), [paged_filter_test](../test/features/gallery/paged_filter_test.dart), [50k host senaryosu](../test/performance/large_library_test.dart). [ENG-28 Android profile](../integration_test/android_eng28_performance_test.dart): üretim UI/dosya SQLite + sentetik PNG; 2 normal ve 1 gerçek azaltılmış hareket koşusu PASS. [Kontrat testi](../test/security/eng28_profile_contract_test.dart) eksik frame/VM/latency örneklerini reddeder. | [Ölçüm ve JSON](performance.md): gerçek profile modunda frame, decoded/encoded cache, main heap ve RSS ayrı. Kare/elapsed ile FPS çıkarılmaz. Native galeri/Glide, gerçek 50k cihaz decode, Result/dolu History, cold-start, düşük RAM ve uzun süreli sızıntı kabulü NOT RUN; iOS BLOCKED. |
| NFR-03 | Tekrarlanabilir CI, imzalı beta, cihaz kabulü ve güncel mağaza/privacy denetimi. | [migration_test](../test/infrastructure/database/migration_test.dart), [product_schema_test](../test/infrastructure/database/product_schema_test.dart), [schema_constraints_test](../test/infrastructure/database/schema_constraints_test.dart): frozen v1/FK/idempotent altyapı. Derleme/analiz/test komutları CONTRIBUTING sırasıyla root tarafından kaydedilir. | Yerel debug build imzalı beta veya uzaktaki yeşil CI değildir. ENG-29 kalıcı ID/signing/politika/CI ve ENG-30 beta kabulü açık; iOS yayın BLOCKED. |

Tablodaki dosya/senaryo eşleşmeleri kaynak incelemesidir. Son koşunun sayısı,
coverage ve varsa başarısızlık düzeltmeleri root doğrulamasına bağlıdır.
Ürün kapısı, host suite geçse dahi gerçek native kabul olmadan açılmaz.

## Roadmap ve teknik güvenlik kapsamı

| ENG aralığı | Mevcut otomatik sınır | Açık takip |
|---|---|---|
| ENG-05–10 | İzin adaptörü/controller, galeri metadata kimliği, tarih/albüm filtre ve güvenli hata. | Yeni birleşik Android API/üretici matrisi, gerçek limited seçim; iOS desteği. |
| ENG-11 | Metadata sayfa penceresi, cache eviction, geç thumbnail cevabı/izin invalidation. | [ENG-28](performance.md) sentetik PNG/üretim UI profile ölçümü PASS; native büyük galeri ve düşük RAM ölçümü açık. |
| ENG-12–14 | DB bağlantı sahipliği, frozen şema/FK/migration, snapshot cancellation, transaction ve lifecycle. | OS backup/restore ve gerçek ürün force-stop ayrı cihaz kabulü. |
| ENG-15–18 | Gesture/buton/semantics, karar/undo idempotency, Review tam küme/revision ve rollback. | Tam app akışıyla fake E2E ENG-27; insan erişilebilirlik kabulü. |
| ENG-19–22 | Typed kanal, JVM core, kalıcı native/Dart receipt, batch claim, lease, read-only recovery; UNKNOWN retry yok. | Android gerçek onay/iptal/Activity yeniden oluşumu; iOS PhotoKit/cihaz BLOCKED. |
| ENG-23 | Kalıcı keşif/cursor, kesin missing atlama, read scope/permission fence, cold SQLite reopen. | Fiziksel foreground/force-stop ve stale media kabulü. |
| ENG-24 | Final item istatistiği, null boyut, stable history, yerel clear onayı ve FK rollback. | Gerçek sonuç/geçmiş gezinmesi ve büyük journal profili. |
| ENG-25 | Kalıcı tema/dil/onboarding, güvenli seçim UI'sı, app router/kilit korunması. | Yeni cihazda app restart, insan TR/EN/semantics kabulü. |
| ENG-26 | Bu matris, yeni generation/queue regresyonları; root coverage çalıştırması. | Coverage PASS; raporlanan tüm satırlarda %80.18. Oran tek başına kabul değil. |
| ENG-27–30 | Bu envanter kabul kanıtı değildir. | Fake E2E, cihaz/privacy matrisi; profile ölçüm; CI/signing/politika; beta/regresyon. |

## Kritik durum ve transaction kontrolleri

Durum geçişleri yalnız enum değerlerinin varlığıyla test edilmiş sayılmaz.
[session_repository_test](../test/features/cleaning/session_repository_test.dart)
ve [session_controller_test](../test/features/cleaning/session_controller_test.dart)
izin verilen/engellenen session geçişlerini; karar/undo/Review testleri ilgili
revision ve olay kaydını; execution/recovery testleri EXECUTING ve
RECOVERY_REQUIRED sonuçlarını transaction düzeyinde kontrol eder.

Rollback/idempotency, [schema_constraints_test](../test/infrastructure/database/schema_constraints_test.dart)
ile FK/atomiklikte, feature repository testleriyle gerçek işlem sınırında
doğrulanır. Lost ACK, aynı operation/event ID'nin farklı payload'la kullanımı,
geç sonuç ve iki eşzamanlı çağrı ayrı senaryolardır; yalnız başarılı yolun
coverage alması yeterli değildir.

Ekranların loading/error/empty kapsamı permission gate/router, swipe screen,
Review integration ve result/history testlerinde dağıtılmıştır. Sonuç ekranının
izin bağımsızlığı, boş geçmiş ve no-operation/unknown boyut ile gerçeğe uygun
boş durum ayrımı korunmalıdır. Yeni regresyon eklenirken mevcut implementation'ı
satır satır tekrar eden veya yalnız assertion sayısı artıran test yazılmaz.

## Coverage kaydı ve kanıt biçimi

ENG-26 için hedef komut `flutter test --no-pub --coverage --reporter expanded`.
Root, çalıştırılan tam komutu ve exit code'u doğrulama kaydına yazmalıdır.
`coverage/lcov.info` gerçekten oluşursa toplam LF/LH ve kullanılan generated
kaynak filtreleri açıklanabilir; koşu yapılmadan yüzde veya artifact yazılmaz.
Generated DB/l10n coverage'ı ürün iş kuralı kapsamı gibi sunulmaz.

Coverage, native Kotlin/PhotoKit, gerçek sistem penceresi, OS backup, ağ trafiği,
logcat veya insan ekran okuyucu kabulünü içermez. Denominator'a dahil olmayan
platformlar ve çalıştırılmayan senaryolar NOT RUN/BLOCKED olarak kalır.

Bir kanıt satırında en az kaynak snapshot/branch, ortam, gerçek komut,
beklenen/gerçek sonuç, PASS/FAIL/NOT RUN/BLOCKED ve hassas veri içermeyen log
konumu bulunmalıdır. Parent teslimleri aynı son kaynak snapshot'ı üzerinde
yeniden çalıştırılmış sayılmaz. Coverage/CI/host testi cihaz onayı değildir.

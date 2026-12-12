# Changelog

## Unreleased
- ENG-23–25: kalıcı oturum keşfi/devamı, NULL kararı koruyan eksik öğe atlama, dürüst sonuç/geçmiş, onaylı yerel geçmiş temizliği ve kalıcı tema/TR/EN/onboarding; gerçek özellik ekranları normal uygulamaya bağlandı.
- ENG-26–28: gereksinim–test eşleştirmesi, preference generation yarış regresyonları, tam sentetik uygulama/recovery E2E ve 50.000 metadata/receipt benchmark; sonuç üyelik kontrolü tek geçişle indekslenir.
- ENG-29–30: SHA pinli read-only CI kaynağı, debug artefact akışı, yayın/gizlilik taslakları ve açık NO-GO kabul kapıları. Signing/yayın/uzak CI yapılmadı; gerçek cihaz kabulü açık. [Teslim](docs/eng-30-delivery.md).
- ENG-22: startup/foreground ve manuel durum kontrolünde salt okunur journal recovery; kalıcı lease, gönderilmeyen partilerin durdurulması, terminal receipt'lerin korunması ve UNKNOWN kapısı. Canlı sistem isteğiyle ortak kilit; izin reddinde de belirsizlik açıklaması görünür. 681/681 host test ve Android debug derlemesi PASS; gerçek cihaz NOT RUN, iOS BLOCKED, üretim taşıma kapısı false. [Sözleşme](docs/trash-recovery.md).
- ENG-21: açık uygulama onaylı `ExecuteTrash`, kalıcı aggregate/100'lük parti snapshot'ı, REQUESTED-before-native, tek kullanımlık claim ve öğe bazlı sonuç. İptal/hata/UNKNOWN kalanları durdurur; ortak yazma kilidi ve belirsizlik kapısı korunur. Android cihaz kabulü gelene kadar ürün aksiyonu kapalı; iOS BLOCKED. [Sözleşme](docs/trash-orchestration.md).
- ENG-20: iOS/web/desktop için native çağrısız unsupported TrashGateway ve platform seçimi; geçmiş işlem reconciliation sonucu UNKNOWN kalır. Android köprüsü korunur. PhotoKit/iPhone kabulü Mac/Xcode yokluğunda BLOCKED. [Plan](docs/ios-trash-validation.md).
- ENG-19: sürümlü Android TrashGateway, kalıcı native receipt, serial IO, Activity Result lifecycle, tek istek/busy ve read-only reconciliation. Ayrı debug hedefi yalnız 100 hash doğrulanan sentetik PNG kullanır; ürün sistem aksiyonu ENG-21/22'ye kadar kapalıdır. [Sözleşme](docs/android-trash-bridge.md).
- ENG-18: gerçek sayfalı aday incelemesi, atomik tek/toplu çıkarma, boyut/bilinmeyen özeti, güncel favori/erişim kontrolü ve salt okunur onay önizlemesi. Sistem taşıması kapalı; cihaz kabulü ertelendi. [Sözleşme](docs/review-candidates.md).
- ENG-17: geçmişi koruyan atomik geri alma, çoklu LIFO karar telafisi, REVIEW durumundan fotoğrafa dönüş, ortak karar/geri alma kilidi ve belirsiz sonuç için açık aynı-command retry. Sistem taşıma geçmişinde geri alma kapalıdır. Android cihaz kabulü ertelendi. [Sözleşme](docs/undo-decisions.md).
- ENG-16: atomik Tut/Aday event ve cursor kaydı, revision/idempotency koruması, izin dönüşünde tek yazım kilidi ve belirsiz depolama sonucu için açık aynı-command retry. Native taşıma eklenmedi. [Sözleşme](docs/decision-engine.md).
- ENG-15: gerçek fotoğraf/ilerleme, özel kaydırma ve erişilebilir karar girişleri; favori koruması ve önizleme retry. Üretimde kalıcı karar motoru ENG-16'ya kadar kapalıdır.
- UI-03: sade Home, gerçek oturum kartı, güvenli devam/izin durumları ve TR/EN erişilebilir yerleşim. Cold-start oturum keşfi ENG-23 kapsamında kalır.
- ENG-14: metadata snapshot hazırlığı, atomik oturum kaydı, cursor okuma ve korumalı lifecycle geçişleri; filtrede yükleniyor/iptal/hata akışı. Swipe ve açılış kurtarması ayrı görevlerdir. Doğrulama: [test kanıtı](docs/test-evidence.md).
- Onaylı mimari ve MVP 1 engineering backlog dokümantasyonu.
- Özellik bazındaki doğrulama ve platform sınırları [test kanıtında](docs/test-evidence.md) izlenir; tüm ürünün kabulü tamamlanmış sayılmaz.

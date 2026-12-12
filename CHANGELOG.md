# Changelog

## Unreleased
- ENG-17: geçmişi koruyan atomik geri alma, çoklu LIFO karar telafisi, REVIEW durumundan fotoğrafa dönüş, ortak karar/geri alma kilidi ve belirsiz sonuç için açık aynı-command retry. Sistem taşıma geçmişinde geri alma kapalıdır. Android cihaz kabulü ertelendi. [Sözleşme](docs/undo-decisions.md).
- ENG-16: atomik Tut/Aday event ve cursor kaydı, revision/idempotency koruması, izin dönüşünde tek yazım kilidi ve belirsiz depolama sonucu için açık aynı-command retry. Native taşıma eklenmedi. [Sözleşme](docs/decision-engine.md).
- ENG-15: gerçek fotoğraf/ilerleme, özel kaydırma ve erişilebilir karar girişleri; favori koruması ve önizleme retry. Üretimde kalıcı karar motoru ENG-16'ya kadar kapalıdır.
- UI-03: sade Home, gerçek oturum kartı, güvenli devam/izin durumları ve TR/EN erişilebilir yerleşim. Cold-start oturum keşfi ENG-23 kapsamında kalır.
- ENG-14: metadata snapshot hazırlığı, atomik oturum kaydı, cursor okuma ve korumalı lifecycle geçişleri; filtrede yükleniyor/iptal/hata akışı. Swipe ve açılış kurtarması ayrı görevlerdir. Doğrulama: [test kanıtı](docs/test-evidence.md).
- Onaylı mimari ve MVP 1 engineering backlog dokümantasyonu.
- Özellik bazındaki doğrulama ve platform sınırları [test kanıtında](docs/test-evidence.md) izlenir; tüm ürünün kabulü tamamlanmış sayılmaz.

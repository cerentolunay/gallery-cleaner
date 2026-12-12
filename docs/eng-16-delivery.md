# ENG-16 kod teslimi ve cihaz kabul takibi

**Son Android kabul güncellemesi · 12 Aralık 2026:** Ürün/test kaynağı23ec0d4,544 host test ve normal/%200 yazı-yatay konfigürasyonlarında üçer cihaz senaryosu PASS. Gerçek Samsung favorisi, Android izin iptali ve yalnız5 fixture ile sınırlı regrant doğrulandı. [Güncel rapor](android-eng16-18-acceptance.md). Aşağıdaki ertelendi/NOT RUN ifadeleri önceki teslimin tarihsel durumudur; güncel Android sonucu PASS. iOS, sesli erişilebilirlik ve UI-04 tamamlandı sayılmaz.


Dal: `feature/eng-16`, ürün/test commit'i `e20b8356bc8782e4758ce553d845db5587ea5529`, geliştirme tabanı `927425f`. **12 Aralık güncellemesi:** [PR #67](https://github.com/cerentolunay/gallery-cleaner/pull/67) ile kod main'e alındı. Ayrı temiz checkout'ta 471/471 host test ve temiz analiz doğrulandı. Android cihaz kabulü ertelenmiş ve bu oturumda ADB listesi boştur; #17 açık tutulur. Kod teslimi fiziksel kabul veya yayın onayı değildir.

Önceki commit öncesi manifest kanıtı: `build/eng16/source-manifest.json`, SHA-256 `3073ed70d2e09195494870202d82e65aa4891ef2a2c29222e0eb4b46d177f7d8`. Aşağıdaki geliştirme/test notları tarihsel kapsamını korur; güncel Git checkout doğrulaması test-evidence.md içindedir.
## PR başlığı

`feat: persist atomic swipe decisions (ENG-16)`

## Issue / ENG ID

Refs #17 — Android cihaz kabulü tamamlanana kadar açık.

## Değişiklik ve teknik gerekçe

Tut/Aday eylemleri artık gerçek application controller ve Drift karar portuna bağlıdır. Yeni event, session_item kararı ve cursor/revision tek transaction'da commit edilir; commit bitmeden UI sonraki kartı kesinleştirmez. Son karar cursor'ı NULL ve oturumu REVIEW yapar. Fotoğraf dosyasına dokunulmaz.

Event ID, ilk revision + secure random nonce içerir. Aynı ID ve payload receipt replay yapar; farklı payload/revision conflict üretir. ACTIVE/current-item/revision ve bitmemiş sistem işlemi kontrol edilir. Güncel resolve metadata'sında favori true/null ise aday reddedilir. İzin/read scope değişirse transaction fence rollback sağlar. Galeri IO'su transaction dışında kalır.

Uygulama kapsamındaki tek yazım kilidi kart/izin/route yenilenmesinde kaybolmaz. Önceki ENG-15 izin dönüşü çift-callback regresyonu kapandı. Belirsiz storage sonucunda özgün command tutulur; açık retry aynı ID ile çalışır, otomatik tekrar ve farklı karar kapalıdır. Hata/retry kontrolleri sınırlı eager kaydırılabilir ekran grubunda erişilebilir kalır.

Ana dosyalar: `domain/decision_repository.dart`, `application/record_decision.dart`, `application/swipe_controller.dart`, `data/drift_decision_repository.dart`, `presentation/swipe_screen.dart`. Feature testleri, TR/EN metinleri, Android fixture hedefi/driver ve [sözleşme](decision-engine.md) aynı kapsamdadır.

## Test kanıtı

- Flutter3.44.0 / Dart3.12.0: analiz temiz, **471/471 host test PASS**; taban439 +32 yeni test.
- SQLite event/payload idempotency, iki eşzamanlı command, stale/ACTIVE/current tuple, fresh favorite, iki yazı aşamasında rollback, son commit fence iptali, kayıp commit acknowledgement, canonical parent ve file close/reopen.
- Üretim controller→ekran→gerçek SQLite akışı TR/EN; hata sonrası açık retry, buton/gesture, üç committed karar ve REVIEW.
- Android sentetik test APK ve normal APK derlemeleri PASS. Fiziksel Android testi **NOT RUN**: ADB bağlı cihaz yok; bağlantı yanıtı bekleniyor. Cihaza kurulum yapılmadı.
- Ayrı checkout'ta commit öncesi aynı manifest kaynaklarıyla doğrulama ve gerçek komut/sonuçlar [test kanıtında](test-evidence.md).

## Riskler / migration / rollback

DB schema/frozen snapshot, lockfile, paket ve native kod değişmez. Undo ENG-17, review içeriği ENG-18, cold-start discovery/retry kurtarma ENG-23'tür. iOS **BLOCKED**: Mac/Xcode yok. İnsan erişilebilirlik incelemesi, profil/uzun oturum ve CI **NOT RUN**. Native fotoğraf taşıma çağrısı eklenmez. Rollback kaynak değişikliğini geri alır; kullanıcı DB/medya verisini silmez.

- [x] Kapsam/ADR ve gizlilik sınırları incelendi
- [x] Analiz, host test ve APK derlemeleri kaydedildi
- [x] Güvenli silme kuralları korundu
- [ ] Fiziksel Android cihaz kabulü
- [x] Commit / push / PR kod teslimi

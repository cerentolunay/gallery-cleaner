# ENG-16 · Atomik karar kaydı

**Son Android kabul güncellemesi · 12 Aralık 2026:** Ürün/test kaynağı23ec0d4,544 host test ve normal/%200 yazı-yatay konfigürasyonlarında üçer cihaz senaryosu PASS. Gerçek Samsung favorisi, Android izin iptali ve yalnız5 fixture ile sınırlı regrant doğrulandı. [Güncel rapor](android-eng16-18-acceptance.md). Aşağıdaki ertelendi/NOT RUN ifadeleri önceki teslimin tarihsel durumudur; güncel Android sonucu PASS. iOS, sesli erişilebilirlik ve UI-04 tamamlandı sayılmaz.


Issue #17, taban `927425f` (ENG-15 / PR #66). ADR-003/004/005/006; spec0.8/token0.2 ve mevcut Drift v1 şeması korunur. Yeni paket, tablo, migration veya native taşıma API'si yoktur.

## Akış ve sahiplik

`SwipeScreen` → `SwipeController` → `RecordDecision` → `DecisionRepository` → `DriftDecisionRepository`. Domain ve use case saf Dart'tır. Controller uygulama kapsamındaki tek bekleyen yazımı tutar; kartın kaldırılması, izin değişimi veya route yeniden oluşturulması kilidi kaldırmaz. Ekran ayrıca test callback'lerinin izin dönüşünde tekrar gönderilmesini önler. Buton, gesture ve semantik aynı karar yolundan geçer.

Fotoğrafın erişilebilirliği ve favori bilgisi `resolve` ile yeniden okunur; galeri IO'su transaction dışında kalır. Favori true/null iken aday kaydı reddedilir. İzin revision'ı ve kütüphane read scope'u native okuma öncesinde/sonrasında ve transaction yazıları arasında senkron commit fence ile doğrulanır. Geçerli bir SQLite commit kazandıysa daha sonra gelen izin iptali kararı geri alınmış gibi göstermez; ekran erişim kapısını korur.

Yeni karar için ACTIVE oturum, beklenen revision, cursor'daki kanonik medya tuple'ı ve henüz karar verilmemiş session_item gerekir. Bitmemiş sistem işlemi varken yazılmaz. Aynı transaction:

1. Tekrarlanmış event'i kontrol eder.
2. Artan session-local sequence ile decision_event ekler.
3. session_item.decision ve güncel favorite metadata'sını yazar.
4. Cursor/revision/updatedAt alanlarını compare-and-set ile günceller.
5. Son kartta cursor NULL ve status REVIEW yapar; inceleme içeriği ENG-18'dir.

Herhangi bir yazı/fence hatası exception ile transaction dışına çıkar; önceki yazılar rollback olur. Başarı ancak transaction tamamlandıktan sonra receipt olarak döner. UI cursor tahmin etmez; DB position yeniden okunur. Hızlı çift giriş hem application lock hem revision/current-item doğrulaması ile engellenir. Yeni thumbnail decode edilmeden sonraki karar açılmaz. Undo ENG-17 kapsamındadır.

## Event kimliği ve belirsiz sonuç

Event kimliği `d1:<expectedRevision>:<128-bit secure random hex>` biçimindedir; medya kimliği içermez. Revision'ın kimliğe bağlanması frozen v1 şemasına yeni alan eklemeden retry'nin ilk precondition'ını korur. Nonce, testte enjekte edilir. Aynı event ID + aynı session/native tuple/decision, eski receipt/sequence döndürür; yeni event/ilerleme yapmaz. Farklı payload veya farklı revision `eventConflict` döndürür. Eşleşen replay, fotoğraf erişimi artık yoksa da yalnız kayıtlı receipt'i okur.

Depolama hatasında commit yanıtı kaybolmuş olabilir. Controller özgün command'ı tutar, düzenleme eylemlerini kapatır ve açık Yeniden dene sunar. Otomatik retry yoktur; açık retry aynı event kimliğini kullanır. Farklı karar gönderilmez. DB commit edilmişse receipt tekrar okunur; edilmemişse aynı komut güvenle uygulanır. Süreç ölürse SQLite'daki event/cursor/revision kanoniktir; RAM'deki retry command'ı kalıcı cold-start discovery yerine geçmez (ENG-23).

Bekleyen yazımda uygulama geri/ana sayfa eylemleri kapalıdır. İzin kaybı görüntüyü kaldırır. Depolama belirsizliği metni, “kaydedilmedi” veya “silindi” iddiasında bulunmaz. Sonuç/hata metinleri kimlik, dosya yolu ve ham exception içermez. Ekranın sınırlı kontrol grubu eager ve kaydırılabilir tutulur; hata/retry semantik ağacından lazy build nedeniyle kaybolmaz.

## Doğrulama ve sınırlar

[Gerçek test kanıtı](test-evidence.md), [teslim / PR taslağı](eng-16-delivery.md). Host testleri SQLite rollback, aynı/farklı ID concurrency, payload collision, revision/ACTIVE/current-item, fresh favorite, canonical parent, permission fence, kayıp commit acknowledgement, close/reopen ve üretim controller→UI→SQLite akışını kapsar. Önceki ENG-15 izin dönüşü regresyonu özellik testi olarak korunur.

Android hedefi `integration_test/android_decision_test.dart` yalnız cache altındaki ayrı fixture dosyasını ve üretilmiş PNG kullanır. Özel ürün DB'sine, galeriye veya native taşıma portuna erişmez. Test sonunda kendi bağlantıları kapanır ve doğrulanmış cache parent'ı içindeki kendi temp klasörü kaldırılır. Normal APK geri kurulur. Cihaz testinin gerçekten çalıştırılıp çalıştırılmadığı test kanıtında ayrı belirtilir.

iOS **BLOCKED** (Mac/Xcode yok). İnsan TalkBack/VoiceOver, performans/profil/uzun oturum ve process-death acceptance **NOT RUN**. CI/insan reviewer/yayın kabulü iddia edilmez. Özellik galeride dosya değiştirmez; rollback kod değişikliğini geri alır, kayıtlı kararlar korunur.

Kaynaklar: [Drift transaction ve rollback sözleşmesi](https://drift.simonbinder.eu/dart_api/transactions/), [Drift koşullu yazılar](https://drift.simonbinder.eu/dart_api/writes/), kurulu Drift2.36.0 / Flutter3.44.0 / Dart3.12.0 kaynakları ve lockfile.

# ENG-17 · Kararları geri alma

**Son Android kabul güncellemesi · 12 Aralık 2026:** Ürün/test kaynağı23ec0d4,544 host test ve normal/%200 yazı-yatay konfigürasyonlarında üçer cihaz senaryosu PASS. Gerçek Samsung favorisi, Android izin iptali ve yalnız5 fixture ile sınırlı regrant doğrulandı. [Güncel rapor](android-eng16-18-acceptance.md). Aşağıdaki ertelendi/NOT RUN ifadeleri önceki teslimin tarihsel durumudur; güncel Android sonucu PASS. iOS, sesli erişilebilirlik ve UI-04 tamamlandı sayılmaz.


ENG-17 (#18), ENG-16 karar motorunun üzerinde çalışır. ADR-002/003/004/005/006 ve mevcut Drift/SQLite v1 şeması korunur. Bu özellik yalnız uygulamadaki Tut/Aday kararını geri alır; sistem çöp kutusundaki bir fotoğrafı geri getirmez.

## Hedef ve transaction

`UndoRepository.latest`, ACTIVE, PAUSED veya REVIEW oturumundaki en yüksek sequence değerli, henüz telafi edilmemiş normal kararı seçer. Normal olayın `undo_target` alanı NULL olmalıdır. Ona referans veren bir telafi olayı varsa tekrar seçilmez. İlk kartta ve bütün kararlar geri alındığında hedef yoktur. Art arda geri alma son karardan ilk karara doğru ilerler; telafi olayları geri alınmaz.

`UndoDecision`, hedef event ve beklenen revision ile `u1:<revision>:<32 hex nonce>` kimliğini bir kere üretir. `DriftUndoRepository` tek transaction içinde:

1. Aynı command için kayıtlı receipt varsa onu döndürür; payload farklıysa conflict verir.
2. Oturum durumunu, revision ve hâlâ en son uygun event olduğunu tekrar doğrular.
3. `previous_decision = hedef.new_decision`, `new_decision = hedef.previous_decision`, `undo_target = hedef.event_id` olan yeni olay ekler.
4. Item kararını önceki değere, cursor'ı hedef ordinal'e getirir; revision'ı artırır. REVIEW → ACTIVE olur, PAUSED korunur.

Eski olaylar silinmez. Item ve oturum güncellemeleri beklenen değerle koşulludur; ara yazım hatası veya izin/read scope fence iptali tüm transaction'ı geri alır. Sonraki karar yeni event oluşturur. Native IO transaction içinde çalışmaz. Önceki değer CANDIDATE ise güncel metadata çözülür; favori true/bilinmiyor olduğunda aday geri yüklenmez. Olağan swipe geri alması NULL kararını geri yükler ve galeri okuması gerektirmez. Fotoğraf artık erişilemiyorsa DB cursor geri gelir, ekran mevcut eksik fotoğraf durumunu sunar.

Aynı oturumun herhangi bir native taşıma geçmişi veya herhangi bir oturumun bitmemiş native işlemi geri almayı kapatır. EXECUTING/COMPLETED/PARTIAL/RECOVERY_REQUIRED oturumlarında geri alma yoktur. Native taşıma ya da kalıcı silme çağrısı eklenmez.

## Controller ve ekran

`SwipeController` karar ve geri alma için uygulama ömründeki aynı kilidi kullanır. İşlem beklerken yeni karar/geri alma kabul edilmez; izin reddi ve tekrar verilmesi kilidi açmaz. Depolama sonucu belirsizse özgün command saklanır ve yeni karar kapatılır. Yalnız açık “Tekrar dene” aynı event kimliğini tekrar kullanır; otomatik retry yapılmaz. Receipt replay, arada izin kaybolmuş olsa bile yeni mutation yapmaz. Kalıcı command keşfi/uygulama yeniden açılışı ENG-23 kapsamındadır.

Fotoğraf ekranında geri alma, son kararın REVIEW durumunda da erişilebilirdir. Commit onayı sonrasında position ve thumbnail yeniden okunur; sonraki kart önceden kesinleştirilmez. Mevcut inceleme rotasına da aynı `UndoAction` bağlanmıştır; onaydan ve güncel izin kontrolünden sonra fotoğraf rotasına döner. İşlem sürerken bu rotanın geri/önizleme kontrolleri kilitlidir. İnceleme aday listesi ve gerçek onay akışı ENG-18 kapsamında kalır.

TR/EN metinleri mevcut spec 0.8/token 0.2 üzerinde busy, uygun hedef yok, okuma hatası, bilinen hata ve belirsiz sonuç durumlarını açıklar. Teknik hata içeriği ve fotoğraf kimliği/yolu ekrana veya loga yazılmaz.

## Doğrulama sınırı

ENG-18 entegrasyonu: `r1` review edit olayını geri alma önceki CANDIDATE kararını taze favori kontrolüyle geri yükler; cursor ve oturum durumu korunur. İnceleme ekranı listede kalır. Yukarıdaki REVIEW→ACTIVE/karta dönüş davranışı swipe olayları içindir. Toplu review iptali öğe bazında LIFO geri alınır. [Review sözleşmesi](review-candidates.md).

Sentetik galeri portları ve gerçek SQLite ile repository, controller, widget, TR/EN ekran ve router testleri vardır. Cihaz kabulü kullanıcı tarafından ertelendi: Android **NOT RUN**. iOS **BLOCKED**: Mac/Xcode erişimi yok. Host testleri gerçek sistem izin penceresi veya cihaz performansı kanıtı değildir. Gerçek komutlar ve sonuçlar [test kanıtında](test-evidence.md), teslim/PR taslağı [ENG-17 tesliminde](eng-17-delivery.md) tutulur.

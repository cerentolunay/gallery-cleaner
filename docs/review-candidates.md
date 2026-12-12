# ENG-18 · Aday inceleme sözleşmesi

**Son Android kabul güncellemesi · 12 Aralık 2026:** Ürün/test kaynağı23ec0d4,544 host test ve normal/%200 yazı-yatay konfigürasyonlarında üçer cihaz senaryosu PASS. Gerçek Samsung favorisi, Android izin iptali ve yalnız5 fixture ile sınırlı regrant doğrulandı. [Güncel rapor](android-eng16-18-acceptance.md). Aşağıdaki ertelendi/NOT RUN ifadeleri önceki teslimin tarihsel durumudur; güncel Android sonucu PASS. iOS, sesli erişilebilirlik ve UI-04 tamamlandı sayılmaz.


12 Aralık 2026. Issue #19; base main cee1a6f (ENG-16/17 dahil).

`ReviewRepository` metadata okuma/yazma portudur; native TrashGateway yetkisi taşımaz. Riverpod composition, Drift adaptörü ve application kapsamlı SwipeController kilidi kullanılır. DB şeması, bağımlılıklar ve platform dosyaları değiştirilmez.

- Yalnız `session_item.decision = candidate` listelenir. Ordinal keyset ile sayfa başına en fazla 50 metadata öğesi okunur; devam sayfası aynı session revision'ını gerektirir. UI yalnız geçerli sayfayı ve küçük ordinal geri dönüş geçmişini tutar. Thumbnail'ler ortak 4 MB/48 giriş, iki eşzamanlı okuma ve sınırlı kuyruk altyapısından geçer. Orijinaller okunmaz.
- Adet, bilinen toplam byte ve boyutu NULL olan öğe adedi, sayfayla aynı SQLite transaction'ında hesaplanır. 0 byte bilinmeyen boyut sayılmaz. Bunlar kayıtlı metadata tahminidir; kazanılan alan veya başarılı sistem işlemi diye sunulmaz.
- Tek aday çıkarma ve tümünü iptal etme `candidate → keep` olarak kaydedilir. Önce/sonra kararları append-only decision_event'e yazılır. `r1:<revision>:<nonce>:<kind>:<ordinal>` namespace'i, session revision CAS, full MediaId tuple, statü ve native işlem fence'leri kullanılır. Clear 50'lik gruplarla tek transaction'da tamamlanır; her grup/öğe sonrasında erişim fence'i kontrol edilir. Hata bütün event/item/revision yazılarını geri alır.
- Aynı request ve payload, kayıp commit yanıtından sonra önceki makbuzu döndürür. Başka hedef veya edit türü eventConflict'tir. Replay toplamı SQLite'ta hesaplanır; tüm event batch'i RAM'e alınmaz. Storage sonucu belirsizse yalnız aynı command ile açık retry mümkündür. Yeni karar, Undo, Review edit'i ve mod geçişi ortak kilitte bekler. Otomatik retry yoktur.
- Review edit'leri Undo hedefi değildir. Açıkça çıkarılan bir öğenin önceki swipe'ı da Undo listesinden düşer; böylece çıkarılan fotoğraf yeniden aday yapılmaz. Diğer uygun swipe'ların LIFO geri alınması sürer. Mevcut bozuk karar eşleşmesi kontrolü korunur; tutarsız DB satırları sessizce atlanmaz.
- Seçimi kontrol et, yalnız mevcut adaylardan immutable `ReviewSelection` hazırlar. Her öğe transaction dışında fresh resolve edilir. Favori true/unknown öğeler ve erişilemeyenler dışarıda kalır; resolve hatası bütün hazırlığı güvenli biçimde durdurur. Sayfa başına ve sonunda revision/erişim/library epoch/native işlem tekrar doğrulanır. Hazırlık sırasında aday değişirse eski seçim teslim edilmez.
- Snapshot native işlem yetkisi değildir. Üretim ekranında yalnız açıkça kullanılmaz durumdaki devam butonuyla önizleme sunulur. Fake continuation yalnız izole widget testinde en az bir uygun öğe olduğunda kullanılır. Son kullanıcı onayı, yeniden doğrulama, operasyon kaydı ve sistem sunumu ENG-21/#22'ye aittir. Kalıcı silme, çöp kutusunu boşaltma veya native otomatik tekrar eklenmez.
- Mevcut oturumda herhangi bir native işlem geçmişi veya herhangi bir oturumda bitmemiş işlem varsa liste değişiklikleri ve seçim hazırlığı bloke edilir. Boş liste ilerleyemez.
- Fotoğraf ekranından Review'a girildiğinde cursor korunur. İnceleme sırasında geri, kalan kararsız fotoğraf varsa ACTIVE'e döner; cursor NULL ise oturum REVIEW kalır ve Home'a dönülür. Tamamlanmış liste için sahte aktif cursor üretilmez. Undo'nun gerçek receipt'i alınırsa doğru fotoğraf rotasına dönülür.
- Liste değişince/galeri erişim kapsamı yenilenince ilk sayfaya dönülür. İşlem veya belirsiz command varken geri/yeniden karar kapalıdır. Loading, error/retry, empty, limited, favorite/missing, busy ve operation-blocked durumları yerelleştirilmiştir.

Doğrulama ve platform sınırları [test kanıtında](test-evidence.md), ertelenen cihaz adımları [ortak kabul planında](eng16-18-device-acceptance.md) tutulur. Kod incelemesi bağımsız insan reviewer veya cihaz onayı olarak sunulmaz.

Native işlem geçmişiyle bloke olmuş Review'dan geri, kalan cursor olsa da ACTIVE'e geçmez; Home'a güvenli çıkış yapılır.

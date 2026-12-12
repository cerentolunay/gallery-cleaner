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


## Sonraki yerel geliştirme kaydı

# ENG-18 · Adayları inceleme

ENG-18 (#19), ENG-17 üzerine kuruludur. ADR-002/003/004/006, feature-first yapı, Riverpod/GoRouter ve Drift v1 şeması korunur. İnceleme mevcut REVIEW oturumuna açılır; tüm fotoğraf kararları tamamlandığında fotoğraf ekranından ve Home oturum kartından erişilebilir. Aktif oturumun inceleme rotasına doğrudan girmesini engelleyen mevcut route politikası değiştirilmez.

## Tek kaynak ve sayfalama

`ReviewRepository` adayları yalnız `session_item.decision = CANDIDATE` koşuluyla okur. Sayfa ve adet/bilinen bayt/bilinmeyen boyut özeti aynı SQLite read transaction'ından gelir. Sabit ordinal sırası, en çok 50 metadata satırı, ileri/geri sayfa ve revision'a bağlı cursor kullanılır. Sonraki sayfa için revision zorunludur. Değişmiş revision'da eski ve yeni liste birleştirilmez; kullanıcı yeniler. UI yalnız mevcut sayfayı ve önceki ordinal sınırlarını tutar; orijinal fotoğraf yüklemez.

Application `ReviewController` mevcut sayfanın metadata'sını galeri portundan tazeler. İzin/read scope iptalinde kalan resolve çağrıları durur; geç yanıt eski görüntüyü geri getirmez. Thumbnail mevcut boyutlu/cache portundan 192px olarak istenir. Erişilemeyen fotoğraf ve favori true/bilinmiyor ayrı metinle belirtilir. Böyle bir öğe listeden çıkarılabilir; uygunluğu doğrulanmadan onay kapsamına girmez.

Liste özeti kayıtlı metadata'ya dayalı tahmindir. Bilinmeyen boyutlar sıfır sayılmaz; ayrı adet gösterilir. Önizleme hazırlığında bütün adaylar sayfalı olarak yeniden çözülür, boyut/favori/erişim yeniden doğrulanır. Aday artık favoriyse, favori durumu bilinmiyorsa veya erişilemiyorsa hazırlık durur; kullanıcı listeden çıkarıp tekrar deneyebilir. Sessizce kısmi kapsam gönderilmez.

## Listeden çıkarma ve toplu iptal

Tek aday çıkarma CANDIDATE → KEEP yapar. Toplu iptal için uygulama onayı alınır; mevcut adayların hepsi KEEP olur. Her öğe için önceki/yeni karar olayı eklenir; tüm item değişiklikleri ve tek revision artışı aynı transaction'dadır. Cursor ve REVIEW durumu korunur. Büyük toplu iptalde metadata 50'şer okunur; ilk veya son yazı hatasında tüm grup rollback olur.

Command kimliği `r1:<beklenen revision>:<32 hex nonce>`; her olay kimliği command + `one/all:<ordinal>` şeklindedir. Aynı command/payload kayıtlı receipt'i döndürür. Aynı kök kimlikle başka öğe, başka mod veya revision kullanılamaz. Aynı oturumda herhangi bir native işlem geçmişi ve global bitmemiş işlem varlığı düzenlemeyi kapatır. İzin/read scope fence ve revision CAS transaction içinde tekrar kontrol edilir.

Karar, undo ve review edit `SwipeController` içindeki aynı uygulama ömürlü kilidi paylaşır. Bekleyen veya belirsiz komut varken başka yazım yoktur. Belirsiz storage yanıtında özgün command tutulur; yalnız açık tekrar deneme aynı kimlikle çalışır. Otomatik retry yoktur. Command'ın süreç yeniden açılışında keşfi ENG-23 kapsamındadır.

Review olayının Undo'su önceki CANDIDATE kararını taze favori korumasıyla geri yükler; cursor ve REVIEW değişmez. Böylece karar verilmiş bir kart düzenlenebilir ACTIVE cursor olarak açılmaz. Gerçek swipe olayının Undo'su mevcut ENG-17 davranışıyla kartı geri getirir. Telafi olayları tekrar hedef seçilmez. Toplu iptal olayları öğe bazında ters sırayla geri alınır.

## Onay önizlemesi ve güvenlik sınırı

Boş liste, bekleyen/belirsiz yazım veya kilitli oturumda Onaya geç kapalıdır. Mevcut sayfada bilinen koruma/erişim sorunu varken de kapalıdır. Hazırlık tüm adayları kontrol eder; baştaki revision tekrar doğrulanır. Listeden çıkarılmış öğeler immutable `ReviewSnapshot.media` listesine girmez. Snapshot yalnız referans ve tahmini boyut içerir; fotoğraf BLOB'u/yolu veya kişisel log yoktur.

ENG-18 gateway'i yalnız salt okunur önizleme portudur. Testlerde kaydeden fake port kullanılır; normal uygulamadaki `PreviewOnlyReviewGateway` de native yürütme yeteneği taşımaz. Dialog sistem taşımasının bu sürümde kullanılamadığını söyler ve sistem onayına geçişi kapalı tutar. Gerçek `TrashGateway`, operasyon journal'ı veya sistem isteği çağrılmaz. Bu önizleme, ENG-19/20'deki kalıcı operasyon snapshot'ı/onay-yürütme zincirinin yerine geçmez; gelecekte yürütme öncesi tekrar revision/izin doğrulaması gerekir.

## Kabul

Sentetik metadata/görsel ve gerçek SQLite testleri: aday çıkarma, toplu iptal, 103 aday/50'lik sayfalar, summary, immutable kapsam, fresh favori, native kapıları, rollback, lost acknowledgement/replay, undo ayrımı, ortak kilit, izin kaybı, TR/EN ve 320px/%200 iki tema. Sonuçlar [test kanıtında](test-evidence.md), dosyalar ve PR taslağı [teslim belgesinde](eng-18-delivery.md).

Android cihaz **NOT RUN**: PM cihaz bağlantısı olmadığı için erteledi. iOS **BLOCKED**: Mac/Xcode yok. İnsan ekran okuyucu/profil/performance kabulü ve gerçek native taşıma bu teslimde yapılmış sayılmaz. Issue bu sınırlar kapanmadan tamamlandı olarak işaretlenmez.

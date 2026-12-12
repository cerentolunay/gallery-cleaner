# ENG-21 — Toplu onay ve sistem işlemi

## Kapsam ve ürün kapısı

Review → açık uygulama onayı → kalıcı işlem kaydı → sıralı native sistem
onayı → öğe bazlı sonuç kaydı. `ExecuteTrash` saf Dart application use case'idir;
UI yalnız uygulama controller'ını çağırır. Galeri, DB ve platform bağımlılıkları
portlarla ayrılır. Yeni paket, native kod veya ürün şeması değişikliği yoktur.

`trashExecutionEnabledProvider` ürün için **false** kalır. Bu sürümde Android
ENG-19 sistem iptali/onayı ve Activity yeniden oluşturma cihaz kabulü henüz
tamamlanmamıştır. Capability yalnız API kullanılabilirliğidir. iOS ENG-20
unsupported kapısında, Mac/Xcode ve PhotoKit doğrulaması BLOCKED durumundadır.
Kapı yalnız sentetik testlerde fake gateway ile override edilir; kullanıcı
ayarlarından veya derleme bayrağından açılmaz. Kabul kanıtından sonra kapıyı
açan kod değişikliği ayrıca incelenmelidir.

## Onay ve doğrulama

1. Review hazırlığı adayları sayfalı olarak tekrar çözümler; erişilemeyen ve
   favori durumu bilinmeyen öğeler işaretlenir, sessizce listeden çıkarılmaz.
2. Diyalog adet/boyut özetini, yalnız sistem çöp kutusu politikasını ve ayrı
   parti onaylarını açıklar. Uygulama onayını iptal etmek DB/native işlemi yaratmaz.
3. Onaydan sonra use case capability ve tüm adayları yeniden kontrol eder.
   Eksik, yanlış kimlikli, favori veya favori durumu bilinmeyen tek öğe bile
   başlangıcı durdurur; kullanıcı listeyi yenileyip yeniden onaylamalıdır.
4. `begin` transaction'ı REVIEW/revision ve **tam sıralı aday kümesini** karşılaştırır.
   Kümeyi dondurur, REQUESTED kaydını ve EXECUTING oturumunu birlikte commit eder.
   Başka bir unfinished işlem veya aynı oturumda geçmiş işlem varsa başlangıç reddedilir.
5. Her partiden önce öğeler yeniden çözümlenir. Native köprü kendi güncel
   izin/favori kontrollerini de yapar. Galeri okumaları DB transaction'ı dışında kalır.

## v1 journal sözlüğü

Mevcut `trash_operation` ve `trash_item` kullanılır; frozen v1 korunur.

| Kayıt | Kimlik biçimi | İçerik / durum |
|---|---|---|
| Uygulama onayının aggregate kaydı | `t1:<32 hex nonce>` | Oturumu ve bütün partilerin yaşam döngüsünü tutar; kendisine ait item yoktur; **native'e gönderilmez**. REQUESTED → SUCCESS / PARTIAL / UNKNOWN. |
| Native parti | `<aggregate>.b<8 hex sıra>` | En fazla 100 öğe, sıra 0'dan başlar. STAGED → REQUESTED → SUCCESS / CANCELLED / FAILED / UNKNOWN. |
| Gönderilmeyen parti | Aynı native parti kimliği | STAGED → NOT_REQUESTED; `finished_at` doldurulur. Hiç sistem isteği yapılmamıştır. |
| Parti öğesi | `(parti kimliği, media_id)` | Snapshot kimlikleri begin transaction'ında bir kez yazılır; success/cancelled/failed/unknown, error_code, verified_at sonradan kaydedilir. |

Snapshot tüm partiler için baştan kalıcıdır; yeni native parti için farklı,
deterministik operationId kullanılır. Android kanalının sürüm/100 öğe sınırı
korunur. Native yalnız parti kimliklerini tanır; Dart aggregate kimliği ile
reconcile çağrısı yapılamaz.

STAGED/NOT_REQUESTED öğeleri v1'in mevcut `unknown` değerini, NULL error ve NULL
verified_at kullanır. **Partinin durumu okunmadan bunlar belirsiz bir native
sonuç sayılamaz.** Sonuç raporu bunları ayrı `notRequested` sayar. Gönderilmiş
REQUESTED/UNKNOWN partilerindeki unknown ise gerçek belirsizliktir.

`requested_at` kayıt oluşturma zamanıdır; STAGED için sistem isteği yapıldığını
iddia etmez. SUCCESS/CANCELLED item doğrulamasında UTC `verified_at` yazılır.
Aggregate ve UNKNOWN parti `finished_at=NULL` bırakır; mevcut global DB kapıları
yeni oturum/yazım/taşıma başlamasını engeller. Fotoğraf kimliği/yolu loglanmaz.

## Concurrency ve hata sınırları

`SwipeController` swipe, undo, Review düzenlemesi ve taşıma için aynı uygulama
kilidini kullanır. Use case ayrıca single-flight'tır. Transaction içindeki tek
kullanımlık parti claim'i farklı use case instance'larını da sınırlar. İkinci
ve sonraki partiler önceki partilerin tamamı SUCCESS olmadıkça claim edilemez.
REQUESTED veya UNKNOWN tekrar claim edilemez; onay ekranını tekrar açmak native
işlemi yeniden gönderme yetkisi sağlamaz.

Native çağrı DB transaction'ının dışındadır. Sonuç, izin kaybı/ekran kapanması
sonrasında da yazılmaya çalışılır; olmuş bir sistem işlemi yok sayılmaz.
Tamamlanan sistem penceresinden sonra sonraki partiye geçmeden **salt okunur**
izin refresh yapılır. Ret veya loading/foreground kaybında kalanlar durur;
kendiliğinden izin penceresi açılmaz.

İptal, failed, karışık sonuç veya UNKNOWN kalan partileri durdurur. Hiçbir
`session_item.decision` veya karar eventi silinmez/değişmez; aday geçmişi korunur.
Kısmi/iptal sonucu `partial` oturumdur; mevcut oturumda yeni istek/düzenleme
açılmaz. Sonuç/geçmiş ekranları ENG-24 kapsamındadır.

Kanalın native timeout'una ek 65 saniyelik use case sınırı vardır. Timeout,
exception, yanlış operationId, eksik/fazla item veya geçersiz başarı cevabı
UNKNOWN'a çevrilir. Geç gelen cevap yeni parti başlatmaz, kayıtlı UNKNOWN'u
kendiliğinden başarıya çevirmez. Kalıcı silme fallback'i ve otomatik retry yoktur.

Begin/claim/record/finish commit yanıtı kaybolursa DB sonucu belirsiz olabilir:
native yeniden çağrılmaz; application `trashInDoubt` kilidi korunur. Başarısız
transaction rollback eder; önceki kalıcı journal yine engel olarak kalır.

## ENG-22 devir sözleşmesi

Başlangıçta unresolved aggregate/çocuk kayıtlarını okuyup **yalnız gönderilmiş
parti kimliği ve onun sabit item kümesiyle** read-only reconcile yapılmalıdır.
Aggregate native'e gönderilemez. STAGED partiler otomatik gönderilemez; yalnız
REQUESTED kaydı bile sistem işleminin yapıldığını kanıtlamaz. NOT_REQUESTED
bilinmeyen native sonuç olarak gösterilmez. UNKNOWN'da yeni işlem açılmaz.

Bu görev recovery worker, başlangıçta journal tarama veya arka planda otomatik
reconciliation eklemez. Uygulama yeniden açıldıktan sonra DB engeli devam eder;
kullanıcıya kapsamlı kurtarma akışı ENG-22'de bağlanacaktır. Kapının açılması
öncesinde bu açık kabul maddeleri tamamlanmalıdır.

## Manuel kabul — NOT RUN / BLOCKED

Android: yalnız üretilmiş fixture albümü ve önceden doğrulanmış test köprüsüyle
uygulama iptali (0 native), sistem iptali, 101+ öğede ardışık onay ve ikinci
partide iptal, arada izin/favori değişimi, çift dokunma, force-stop ve belirsiz
sonuç doğrulanmalıdır. Native journal unresolved ise yeni APK kurulmamalı veya
veri temizlenmemelidir. Kişisel fotoğraf kullanılmaz; taşımadan önce kullanıcının
fixture'a özel yetkisi gerekir. Bu oturumda telefon kurulumu/taşıma yapılmadı.

iOS: Mac/Xcode ve gerçek iPhone yok; native destek ve cihaz kabulü BLOCKED.
Host testleri veya Android APK derlemesi iOS kabul kanıtı değildir.

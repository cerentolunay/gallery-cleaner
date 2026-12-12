# ENG-22 — Bekleyen işlemleri doğrulama ve kurtarma

## Kapsam ve ürün kapısı

Uygulama başlangıcında, yeniden foreground olduğunda veya kullanıcının açık
durum kontrolüyle önceki sistem işleminin kalıcı kaydı okunur. Kurtarma yalnızca
`TrashGateway.reconcile` çağırabilir; `requestTrash`, izin isteme, kalıcı silme
veya yeni parti gönderme yolu içermez. Fotoğrafın artık görünmemesi, silindiği
ya da çöp kutusuna taşındığı anlamına gelmez.

ENG-21'in üretim kapısı `trashExecutionEnabledProvider=false` olarak korunur.
Android ENG-19 sistem iptali/onayı ve lifecycle cihaz kabulü tamamlanmadan bu
özellik açılmaz. iOS PhotoKit desteği, Mac/Xcode ve gerçek iPhone doğrulaması
**BLOCKED** durumundadır. Host testleri bu platform kabulünün yerine geçmez.

## Katmanlar ve çağrı akışı

- `TrashRecoveryRepository`: saf Dart inventory, lease ve sonuç uygulama portu.
- `DriftTrashRecoveryRepository`: mevcut v1 journal'ını doğrular ve sonuçları
  transaction içinde uygular. Yeni tablo, migration veya paket eklenmez.
- `ReconcileTrash`: güncel izin/capability kontrolünü ve salt okunur native
  sorgulamayı yönetir. UI, native API veya DB'ye doğrudan erişmez.
- `TrashWorkLock`: canlı yürütme ve kurtarma için ortak sahiplik kilididir.
- `TrashRecoveryController`: tek kontrolün UI durumu; busy, blocked, hata ve
  oturum bazında doğrulanmış raporları tutar.
- `AppTrashRecovery`: ilk frame sonrasında ve `AppLifecycleState.resumed`
  geçişinde kontrol ister. Arka plan görevi, timer veya otomatik retry eklenmez.
- `TrashRecoveryPanel`: Home, Review, swipe, izin ve salt okunur sonuç
  yüzeylerinde bekleme, belirsizlik, hata ve manuel durum kontrolünü gösterir.
  İzin reddi veya restricted durum, belirsizlik açıklamasını gizlemez.

Kurtarma yeni bir sistem onayı açmaz. Başlangıç/foreground kontrolü otomatik
olabilir; **önceki taşıma isteğinin yeniden gönderilmesi otomatik veya manuel
olarak sunulmaz**. Kullanıcı yalnızca mevcut işlemin durumunu yeniden okuyabilir.

## Journal'ın tanınması ve güvenli duruş

ENG-21 [journal sözlüğü](trash-orchestration.md#v1-journal-sözlüğü) korunur.
Aggregate kimliği `t1:<32 hex>`, çocuk parti kimliği
`<aggregate>.b<8 hex sıra>` biçimindedir. Aggregate item içermez ve native'e
gönderilmez; yalnızca sabit çocuk parti kimliği ve o partinin değişmeyen medya
kümesi salt okunur sorgulanır.

Inventory, bitmemiş kayıtları ve `executing`/`recoveryRequired` oturumlarını
inceler. Recovery aile doğrulaması şunları kontrol eder:

- Tek oturumdaki aggregate/çocuk ilişkisi ve sıralı parti kimlikleri.
- Başlangıç zamanının, oturumun ve item referanslarının tutarlılığı.
- Adayların tam sıralı kümesiyle eşleşme; yinelenen veya eksik kimlik olmaması.
- En fazla 100 item; son parti dışındakilerin tam 100 item olması.
- Durum, `finished_at`, hata kodu ve `verified_at` tutarlılığı.

Eski journal biçimi, sahipsiz çocuk, bilinmeyen durum, bozuk aile veya journal'la
eşleşmeyen bekleyen oturum `unrecognized` olarak kapıyı kapalı tutar. Bunlardan
tahmini operationId veya yeni istek üretilmez. Kayıtlar temizlenmez; sessizce
başarı sayılmaz. Tanınmayan kayıtların veri onarımı bu görevin kapsamında değildir.

## Transaction ve lease sınırı

`take` önce aggregate'a `RECOVERING:<32 hex lease>` yazar. Bu lease kalıcıdır;
yeni süreç veya yeni kontrol başka lease alırsa önceki kontrolün geç cevabı
`apply` aşamasında reddedilir. İşlem bir kez daha kontrol edilebilir; sistem
isteğinin bir kez daha gönderilmesine izin verilmez.

| Alınan çocuk durumu | Kurtarmanın davranışı |
|---|---|
| `STAGED` | Hiç gönderilmemiştir; aynı transaction içinde `NOT_REQUESTED` ve bitiş zamanı yazılır. Native çağrı yoktur. |
| `REQUESTED` | Sistemin isteği alıp almadığı belirsizdir; `UNKNOWN` olarak alınır ve yalnız reconcile yapılır. |
| `UNKNOWN` | Sabit operationId/item kümesiyle salt okunur kontrol edilir. |
| `SUCCESS` / `CANCELLED` / `FAILED` | Mevcut terminal receipt korunur; bu parti için native kontrol yapılmaz. |
| `NOT_REQUESTED` | Gönderilmemiş sayısına katılır; native kontrol yapılmaz. |

`take` sonrasında süreç kapanırsa sonraki başlangıç `RECOVERING` kaydını tekrar
alabilir. Eski lease ile sonuç yazılamaz. Canlı executor'ın kayıt yolu da
aggregate `REQUESTED` durumundan çıktığında eski sonucu yazamaz.

Native gözlem DB transaction'ının dışında yapılır. `apply` lease'i, sabit item
kümesini ve önceki receipt'leri yeniden karşılaştırır. Item değişiklikleri,
parti/aggregate sonucu ve oturum durumuyla revision güncellemesi aynı
transaction'da tamamlanır. Kesin transaction hatası rollback eder; commit
yanıtı kaybolmuşsa kalıcı sonuç sonraki inventory ile yeniden okunmalıdır.
UI hata durumunda engeli korur; sonucu belirsiz kayıt nedeniyle sistem isteği
tekrarlanmaz.

## Hangi kanıt sonucu değiştirebilir?

Önceden kaydedilmiş `success`, `cancelled` ve `failed` receipt'lerinin durumu,
hata kodu ve doğrulama zamanı değiştirilmez. Yalnızca `unknown` item, tam
eşleşen native cevabındaki doğrulanmış `success` veya `cancelled` kanıtıyla
terminal olabilir. Başarı/iptal cevabında hata kodu bulunamaz.

`failed`, `unsupported`, `missingAsset`, izin reddi, exception, timeout,
uyumsuz operationId veya eksik/fazla item geçmişteki sistem işleminin başarısız
olduğunu kanıtlamaz. Bu nedenle mevcut belirsizlik korunur. Galeri `resolve`
veya fotoğrafın görünmezliği başarı/iptal çıkarmak için kullanılmaz.

Her bekleyen parti öncesinde izin salt okunur kontrol edilir ve platformun
reconcile capability'si sorgulanır. Erişim veya destek yoksa native kontrol
yapılmaz; işlem UNKNOWN kalır. İzin/capability/native beklemeleri için 65
saniyelik sınır vardır. Geç cevap, timeout sonrası kaydedilmiş belirsizliği
kendiliğinden değiştirmez ve yeni kontrol başlatmaz.

Rapor ayrı `success`, `cancelled`, `failed`, `unknown`, `notRequested`
sayılarından türetilir. UNKNOWN varsa oturum `recoveryRequired`; tüm istenen
item'lar doğrulanmış başarıysa `completed`; diğer kesin sonuçlar `partial`
olur. Gönderilmemiş partilerin v1 item durumu `unknown` olsa da parti durumu
okunarak ayrı sayılır. Boşalan alan iddiası üretilmez.

## Canlı sistem penceresi ve UI

`ExecuteTrash` ve `ReconcileTrash` aynı `TrashWorkLock` instance'ını kullanır.
Kilit tek sahiplik token'ıyla açılır; başka token kilidi bırakamaz. Canlı sistem
onayı dönerken foreground olayı gelirse controller kontrolü atlar. Böylece
executor'ın henüz sonuç yazacağı REQUESTED kaydı kurtarma tarafından erken
devralınmaz. İlgili canlı iş bitmeden otomatik ikinci kontrol kuyruğa alınmaz.

Controller busy veya blocked iken Home yeni oturum, Review düzenleme ve sistem
onayı, swipe/undo yazımları engellenir. Kullanıcı güvenli biçimde ekrandan
çıkabilir. Kontrol başarılı ve tüm belirsizlikler çözülmüşse controller
`trashInDoubt` kilidini ilgili kalıcı raporla kaldırır; DB'nin mevcut oturum
geçmişi ve yeni işlem kuralları ayrıca geçerlidir. Recovery özel bir router
refresh listener'ı eklemez; mevcut route ve izin admission davranışı korunur.

Panel ilk kontrol öncesinde ve açık sorun kalmadığında görünmez. Kontrol
sürerken salt okunur durum metni ve loading görünür; manuel düğme sunulmaz.
Blocked durumda belirsizlik açıklaması ve **İşlem durumunu kontrol et** vardır.
Okuma hatasında hata metni eklenir, engel devam eder. TR/EN metinleri fotoğraf
kimliği/yolu, sistem taşıma onayı veya geri kazanılan alan iddiası içermez.

## Doğrulama ve manuel kabul

Otomatik testlerin gerçek komut/sonuçları [ENG-22 teslimine](eng-22-delivery.md)
ve [test kanıtına](test-evidence.md) kaydedilir. Fake gateway ile gerçek SQLite
testleri; claim öncesi/sonrası kapanmayı, sonuç yazılmışken finish öncesi
kapanmayı, lease yarışını, terminal receipt korunmasını, UNKNOWN, hatalı
cevap, izin kaybı, timeout/geç cevap ve DB rollback sınırlarını kapsar.
Widget testleri manuel kontrolü, busy engelini ve TR/EN 320px/%200 düzenini
kontrol eder. Bunlar gerçek native lifecycle kabulü değildir.

Son yerel doğrulama: **681/681 host test PASS / 31,6 s**, analiz **No issues
found / 6,3 s**, normal debug APK **PASS / 61,5 s**. Hedefli recovery **85** ve
navigation **56** test koşuları tam paketle örtüşür; toplam olarak eklenmez.
İlk analizdeki brace lint'leri ve ilk paketteki route/harness/composition
hataları giderildi; başarısız ilk koşular teslim kaydında korunur. Yeni commit'in
temiz checkout veya artifact hash doğrulaması bu kayıtta henüz yoktur.

Gerçek Android foreground/background, sistem iptali/onayı ve süreç ölümü
testleri **NOT RUN**. Bu kabul, yalnız üretilmiş fixture albümü ve incelenmiş
ayrı test harness'iyle yapılmalıdır; gerçek fixture taşıması için açık
kullanıcı yetkisi gerekir. Testte şu koşullar kaydedilmelidir:

1. Canlı sistem penceresinden dönüşte recovery'nin executor'ı devralmaması.
2. Claim sonrası süreç sonlanıp tekrar açılınca yeni taşıma isteği sayısının
   sıfır kalması; yalnız aynı sabit partinin reconcile edilmesi.
3. Doğrulanmış sistem iptali/başarısının kalıcı sonuca yansıması; sonraki
   gönderilmemiş partilerin sistem onayı açmadan durması.
4. İzin iptali veya görünmeyen fixture'ın başarı sayılmaması; UNKNOWN
   durumunda yeni işlem düğmesinin kapalı kalması.
5. Manuel durum kontrolünün yeni sistem penceresi açmaması ve doğru terminal
   kanıt gelince engelin kaldırılması.

Bekleyen native journal varken uygulama verisi temizlenmez veya eski kayıtları
atlatmak amacıyla APK değiştirilmez. Kişisel fotoğraflarla test yapılmaz. iOS
native/gerçek cihaz kabulü **BLOCKED**; Android sonuçlarından türetilmez.

## Sınırlar ve rollback

Bu görev iOS PhotoKit desteği, yeniden açılışta tüm aktif oturumların keşfi
(ENG-23), tamamlanmış sonuç/geçmiş ürün ekranları (ENG-24) veya bozuk journal
için yönetici onarımı eklemez. UNKNOWN'un çözülememesi güvenli duruştur;
kayıtları silerek veya başarısız sayarak kapı açılmaz.

Rollback üretim kapısını kapalı tutar ve recovery UI/lifecycle bağını geri
alabilir; journal ve receipt'ler korunur. Önceki okuyucu `RECOVERING:<lease>`
durumunu terminal saymamalı, unresolved kapısını korumalıdır. Revert yapılmış
sistem değişikliğini geri almaz; geri yükleme sistem galerisinin kontrolündedir.

# ENG-23 — Kalıcı oturumdan devam

## Başlangıç ve keşif

Oturumun kaynak verisi SQLite'tır; widget state veya süreç içi son oturum
referansı kalıcı kaydın yerine geçmez. `DriftLaunchStateSource`, açılışta yalnız
metadata okur. `executing`/`recoveryRequired` oturum ya da bitmemiş trash journal
varsa unresolved oturum kimliğini; normal durumda en son güncellenen
active/paused/review oturum referansını başlangıç projeksiyonuna koyar.

Keşif oturum başlatmaz, cursor ilerletmez, galeri taramaz, fotoğraf yüklemez ve
izin/native taşıma isteği göndermez. Unresolved işlem önceliklidir; güvenli
salt okunur sonuç/recovery yolu kullanılır. ENG-22 recovery kesin sonuca
ulaştığında launch projeksiyonu yeniden okunur. UNKNOWN veya tanınmayan journal
yeni düzenleme/temizleme için engel olmaya devam eder.

Welcome bilgisi ayrı `LaunchStateSource` portundan birleştirilir. ENG-23'ün
oturum keşfi, welcome tamamlanmasının cihaz yeniden açılışında kalıcı olduğunu
iddia etmez; o bağlantı ENG-25 kapsamındadır.

## Home sayfalaması ve sabit fotoğraf kümesi

`ResumeRepository.page` yalnız active, paused ve review oturumlarını listeler.
Varsayılan sayfa **20**, izin verilen limit **1–50**'dir. Sıralama
`updated_at DESC, id DESC`; devam anahtarı UTC updatedAt ve sessionId çiftidir.
Eşit zamanlar ikinci sıralama alanıyla kararlı ayrılır; offset kullanılmaz.
Home yalnız o sayfanın metadata kartlarını gösterir, sonraki/önceki sayfaya
cursor ile geçer. Bu okumalar fotoğraf önizlemesi tutmaz veya oturumu aktive
etmez. İzin revision'ı değiştiğinde sayfa başlangıcına dönülür; okuma hatası
açık kullanıcı retry eylemiyle yeniden okunabilir.

Temizlik oturumunun fotoğraf üyeliği mevcut `session_item` snapshot'ıdır.
Devam işlemi yeni galeri fotoğraflarını enumerate etmez veya bu snapshot'a
eklemez. Karttaki toplam ve pozisyon mevcut sabit listedendir; galerinin güncel
toplamı değildir. Yeni fotoğrafları incelemek için yeni oturum başlatılır.
Güncellenen oturumun Home'daki sırası değişebilir; liste bütün zamanlar için
değişmeyen tek bir snapshot olarak sunulmaz.

## Açık Devam/erişilemeyen öğeyi atla akışı

`ResumeSession` yalnız açık uygulama eylemiyle çağrılır. UI DB veya native API
çağırmaz; normal devam ve erişilemeyen öğeyi atlama aynı application yolunu
kullanır:

1. Kalıcı SessionPosition okunur; açık atlama eylemi eski revision/cursor/öğe
   snapshot'ından geldiyse güncel kayda karşı karşılaştırılır.
2. Güncel fotoğraf izni salt okunur kontrol edilir. İzin isteme, seçici açma
   veya sistem ayarına kendiliğinden gitme yoktur.
3. Active/paused oturumdaki mevcut referans galeri portunda yeniden çözülür.
   Galeri okuması DB transaction'ı dışında kalır.
4. Çözümlemeden sonra izin tekrar kontrol edilir. İzin kaybı, permission türü
   değişimi, hata, yanlış dönen kimlik veya access scope değişimi işlemi durdurur.
5. Referans güncelse paused oturum active yapılır; active aynı konumda kalabilir.
   Review oturumu review olarak döner; karar ekranına zorla taşınmaz.
6. Yalnız güncel izin/scope altında `Success(null)` dönen erişilemeyen referans
   için kalıcı cursor ilerletilir. Sonraki erişilebilir/kararsız öğe bulunana
   veya liste bitene kadar aynı açık eylem içinde tekrar kontrol edilir.

`Success(null)` fotoğrafın silindiğinin kanıtı değildir. Atlanan kayıt
snapshot'ta kalır, `decision=NULL` korunur; KEEP/CANDIDATE veya karar/telafi
event'i üretilmez. Atlanan öğe incelenmiş, tutulmuş veya çöp kutusuna taşınmış
sayılmaz. Sonraki cursor yalnız daha büyük ordinal'deki NULL kararlardan
seçilir; kalmadığında cursor NULL ve oturum review olur. Mevcut karar/event
geçmişi değiştirilmez. Uygun Undo yolu daha sonra bu NULL öğeye dönebilir;
erişilebilirlik o anda yeniden kontrol edilir.

## Transaction ve yarış sınırları

`DriftResumeRepository.activate/skipUnavailable`, beklenen revision, cursor,
status, current identity, toplam ve ordinal'i transaction içinde tekrar
karşılaştırır. Mevcut ordinal'in kararının NULL olması gerekir. Cursor
güncellemesi id/revision/status/cursor koşullu compare-and-set ile tek kaydı
değiştirir; revision ve updatedAt aynı commit'te ilerler. Stale veya hatalı
giriş, varsayımsal ilerleme üretmez. Kesin transaction hatasında değişiklik
rollback eder; sonuç belirsizse gerçek DB konumu yeniden okunur.

Global bitmemiş işlem veya executing/recoveryRequired oturum ve bu oturumun
native işlem geçmişi, resume/skip yazımını engeller. Bu yol trash journal'ını,
kararları veya snapshot üyeliğini temizlemez.

`SwipeController.resumeSaved`, swipe/undo/review ve belirsizlik kapılarıyla aynı
application durumunu kullanır. Ayrıca canlı native yürütme/recovery ile ortak
`TrashWorkLock` alır. Home'da normalde photo reader olmadığı için işlem boyunca
gallery read scope aboneliği tutulur; permission revision ve scope identity
sabitlenir. İzin, library epoch, route veya provider sahipliği değişirse geç
sonuç eski ekranı ilerletemez. Tek use case instance'ı da single-flight'tır.

Başarı sonrası ilgili position, Undo/Review ve kayıtlı oturum sayfaları yeniden
okunur. Navigation yalnız halen seçili oturum, geçerli izin ve doğru route için
uygulanır. Okuma, resume veya skip için timer/arka plan otomatik retry yoktur.
Recovery'nin salt okunur durum kontrolü kendi ENG-22 sözleşmesinde kalır.

## Gizlilik ve kabul sınırı

UI kayıtlı fotoğraf/album native kimliği veya dosya yolu göstermez. Home kartı
yalnız oturum durumu, filtre türü, sabit toplam ve uygun pozisyon özetini sunar.
Private exception, medya kimliği, içerik veya yol log/mesajlara taşınmaz.
Bu özellik native taşıma veya kalıcı silme yapmaz; üretim taşıma kapısını açmaz.

Otomatik kanıt [ENG-23 tesliminde](eng-23-delivery.md) tutulur. Gerçek Android
force-stop → cold start → devam, izin ayarlarından dönüş ve süreç ölümü kabulü
**NOT RUN**. Testlerde yalnız sentetik fixture kullanılır. Mac/Xcode ve gerçek
iPhone olmadan iOS derleme/native/lifecycle kabulü **BLOCKED**. Host SQLite
close/reopen testi cihaz force-stop kabulünün yerine geçmez.

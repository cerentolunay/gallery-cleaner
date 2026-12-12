# ENG-24 — Sonuç ve yerel geçmiş

## Amaç ve sınırlar

Son yerel güvenlik kontrolü: history clear yalnız terminal etiketine güvenmez.
Sonuç özeti UNKNOWN veya tanınmayan journal içeriyorsa, finished_at dolu olsa
bile kayıtları korur. Gerçek SQLite regresyonları tutarsız terminal işaretinde
event, üyelik, metadata ve receipt'lerin silinmediğini doğrular.

Sonuç, kullanıcının kalıcı son kararlarını ve doğrulanmış sistem sonuçlarını
ayrı gösterir. Tut/Aday kararı bir taşıma sonucu değildir. Sistem çöp kutusuna
taşımak, aynı miktarda depolamanın hemen boşaldığını kanıtlamaz. UNKNOWN başarı
sayılmaz; bilinmeyen dosya boyutu sıfır olarak sunulmaz.

Ekranlar yalnız yerel metadata okur. Fotoğraf izni, galeri, thumbnail veya
native taşıma çağrısı yapmaz. İzin geri alınmış olsa da geçmiş sonuç okunabilir.
ENG-19 Android sistem/lifecycle kabulü henüz tamamlanmadığı için üretim taşıma
kapısı kapalı kalır. iOS PhotoKit/gerçek iPhone doğrulaması Mac/Xcode erişimi
olmadığından **BLOCKED** durumundadır.

## API ve katmanlar

`SessionResultsRepository` saf Dart portudur:

```dart
Future<Result<SessionResult?>> detail(String sessionId);
Future<Result<SessionHistoryPage>> history({
  SessionHistoryCursor? after,
  int limit = 20,
});
Future<Result<int>> clear();
```

`DriftSessionResultsRepository` mevcut v1 şemasını kullanır. Okuma ve temizleme
transaction sınırındadır; paket, tablo veya migration eklenmez. UI doğrudan
DB/native API çağırmaz; Riverpod sağlayıcıları bu portu sunar:

- `sessionResultsRepositoryProvider`
- `sessionResultProvider(sessionId)`
- `sessionHistoryPageProvider(after)`

Read provider'ları recovery durumunu izler; kalıcı receipt değiştiğinde
özet yeniden okunur. Otomatik taşıma veya temizleme retry'sı yoktur. Okuma
hatası kişisel ayrıntı içermeyen genel metinle gösterilir ve yalnız okuma
yenilenebilir.

`ResultScreen(sessionId, onHome, onHistory)` ve
`HistoryScreen(onBack, onOpenResult)` kendi Scaffold/AppBar'ını içerir.
`SessionResultSummary` iki ekranda aynı kalıcı sayıları sunar. Home,
aktif/duraklatılmış/Review oturumlarını yönetmeye devam eder; bunlar geçmiş
listesine taşınmaz.

## Kararların hesaplanması

Karar sayıları `decision_event` toplamından değil `session_item.decision`
değerinin son halinden SQL aggregate ile türetilir. Böylece tekrar kayıt ve
undo olayları sayıyı şişirmez. SQL aggregate, tüm session_item satırlarını UI
belleğine taşımadan bu sayıları hesaplar.

| Alan | Hesap |
|---|---|
| `total` | Oturumdaki sabit item sayısı. |
| `kept` | Son kararı `keep` olanlar. |
| `candidates` | Son kararı `candidate` olanlar; taşındı anlamına gelmez. |
| `unreviewed` | Son kararı NULL olanlar; başlangıca geri alınan item buna dahildir. |
| `processed` | `kept + candidates`; non-NULL karar sayısı. |

Oturumun tarihleri ve durumu da DB'den gelir. UI tarihi seçili dilde ve cihazın
yerel zamanına dönüştürerek gösterir; cursor UTC zamanını kullanır. Oturum veya
fotoğraf kimliği kullanıcıya yazılmaz; sonuçta fotoğraf içerikleri yoktur.

## Aggregate, parti ve item sonuçları

[ENG-21 journal'ında](trash-orchestration.md#v1-journal-sözlüğü) uygulama onayına
ait `t1:<nonce>` aggregate item içermez. Sistem sonuçları yalnız
`<aggregate>.b<8 hex sıra>` çocuk partilerinin item receipt'lerinden sayılır.
Aggregate'a yanlışlıkla item yazılmışsa istatistiğe eklenmez ve kayıt
doğrulanamadı uyarısı gösterilir. Aynı medya birden fazla receipt'te görünürse
iki kez başarı sayılmaz; bir belirsiz item olarak sınıflanır ve uyarı üretilir.

| Sonuç | Gereken kalıcı kanıt |
|---|---|
| `success` | Tanınan çocuk partide success, hata kodu NULL ve `verified_at` mevcut. |
| `cancelled` | Tanınan çocuk partide cancelled, hata kodu NULL ve `verified_at` mevcut. |
| `failed` | Gönderilmiş tanınan partinin failed receipt'i; doğrulama zamanı yok. |
| `unknown` | Gönderilmiş partinin unknown sonucu veya doğrulanamayan receipt. |
| `notRequested` | `STAGED` veya `NOT_REQUESTED` partinin henüz gönderilmemiş item'ı. |

STAGED/NOT_REQUESTED item'ları v1'de `unknown`, NULL hata ve NULL doğrulama zamanı
taşır. Parti durumu okunmadan bunları belirsiz bir native sonuç olarak saymak
yanlıştır. REQUESTED ise sistem isteğinin alınıp alınmadığı belirsiz olduğundan
unknown olarak gösterilir. Karışık sonuçların tamamı başarıya çevrilmez.

Reader; aggregate/çocuk biçimini, receipt'in oturum aday üyeliğini, temel
durum/bitiş zamanı ve doğrulama alanlarını kontrol eder. Tanınmayan veya eksik
journal'da uyarı görünür; sonuç ekranı onarım, yeniden gönderme veya kapı açma
yolu sunmaz. Ayrıntılı kurtarma doğrulaması [ENG-22](trash-recovery.md)
sorumluluğundadır. Bu özet okuyucusu recovery'nin yerine geçmez.

## Boyutun dürüst gösterilmesi

`knownBytes` yalnız `success` olarak doğrulanmış item'ların kayıtlı
`media_ref.bytes` metadata'sından toplanır. Bu kümede bytes NULL olan her item
`unknownSizes` sayısına eklenir. İptal, başarısız, belirsiz veya gönderilmemiş
öğe için potansiyel alan eklenmez. Null metadata başarı sayısını değiştirmez;
yalnızca tahminin kapsamını sınırlar.

UI açıkça **bayt/bytes** birimini ve bilinmeyen boyut sayısını gösterir. MB/GB
dönüşümü veya kesin boşalan alan iddiası yoktur. Potansiyel boyut açıklaması,
sistem çöp kutusunun alanı hemen serbest bırakmayabileceğini belirtir. Hiç
işlem kaydı yoksa ayrıca sistem isteği kaydı olmadığı açıklanır.

## Geçmiş sayfalaması

Geçmiş yalnız `completed`, `partial`, `executing` ve `recoveryRequired`
oturumlarını listeler. Başka oturum türleri Home üzerinden ele alınır.
Varsayılan sayfa 20, portun üst sınırı 50 kayıttır. 1–50 dışındaki limit ve boş
cursor kimliği reddedilir.

Sıralama `updated_at DESC, id DESC` biçimindedir. Cursor hem UTC `updatedAt`
hem `sessionId` içerir; eşit zamanlı satırlar da kararlı biçimde sıralanır.
Bir sonraki sayfa bu ikiliden daha küçük kayıtları okur; OFFSET kullanılmaz.
Ekran yalnız mevcut sayfayı tutar ve geri gitmek için cursor'ları saklar.
Her sayfanın satırları ve özetleri tek DB transaction'ında okunur.

Cursor tüm gezinme boyunca tarihsel bir snapshot oluşturmaz. Recovery bir
oturumu güncellerse sırası değişebilir; en güncel liste için ilk sayfa yeniden
okunmalıdır. Yeni gelen son kayıtlar daha eski cursor'ın arkasına eklenmez.

## Geçmiş temizleme

Temizleme varsayılan veya lifecycle eylemi değildir. Kullanıcı önce geçmiş
ekranındaki eylemi seçer, sonra uygulama diyaloğunda açıkça onaylar. İptal DB
çağrısı yapmaz. Aynı eylem sürerken ikinci temizlik ve ilgili gezinme kapalıdır;
belirsiz yazma sonucu otomatik tekrar edilmez.

Repository transaction'ı yeniden kontrol eder:

1. Herhangi bir unfinished operation, tanınmayan nonterminal operation durumu
   veya `executing`/`recoveryRequired` oturumu varsa **tüm temizleme durur**.
2. Yalnız `completed`/`partial` oturumlar seçilir. Aktif, paused ve review
   oturumları ile bunların kayıtları korunur.
3. Önce undo referanslarının uçlarındaki decision event'ler silinir; sonra
   hedef event'ler silinebilir. Korunan bir oturumdan referans veya döngü
   varsa ilerleme durur ve transaction tamamen rollback olur.
4. Seçili geçmişin trash item'ları, operation'ları, session item'ları ve
   oturumları FK sırasıyla kaldırılır.
5. Yalnız temizlenen oturumların metadata referansları değerlendirilir.
   Korunan session/event/trash item tarafından kullanılan `media_ref`
   silinmez; artık referansı kalmayanlar 500'lük gruplarla temizlenir.

Silme hatası bütün DB değişikliklerini geri alır. Yerel geçmiş temizliği
galeriye veya sistem çöp kutusuna dokunmaz, fotoğrafı geri getirmez ve native
receipt depolarını değiştirmez. UI başarı sonrasında geçmiş/ayrıntı okumalarını
invalidate eder; başarısızlıkta önceki liste korunur.

## Route entegrasyonu ve kabul

Bu dokümanın ilk taslağında ekranlar ve portlar hazırlanmıştır. Result/history
route bağlantısı root tarafından ayrı entegre edilmektedir; bu cümle route
entegrasyonunun tamamlandığı veya test geçtiği iddiası değildir. Son durum ve
gerçek komut/sonuçlar [teslim kaydına](eng-24-delivery.md) eklenmelidir.

Sentetik SQLite/application testleri; final kararlar, karışık/iptal/boş sonuç,
null boyut, aggregate'ın çift sayılmaması, keyset sayfalama, paylaşılan
referanslar, unresolved engeli ve temizleme rollback'i için hazırlanmıştır.
Widget testleri portun galeri/izin/native bağımlılığına erişmediğini,
onay/iptali, tek temizlik ve TR/EN 320px/%200 düzenini kontrol eder. Gerçek
çalıştırma kanıtı sonuç tablosuna aittir; test dosyasının varlığı PASS değildir.

Gerçek cihazda sonuç/geçmiş gezinmesi, izin reddinde okuma, ekran okuyucu ve
foreground dönüşü **NOT RUN**. iOS native/cihaz kabulü **BLOCKED**. Cihaz kabulü
yalnız üretilmiş fixture ve sentetik yerel geçmişle yapılmalıdır. Fotoğraf
kimliği/içeriği/yolu loglanmaz. Bu görev üretim taşıma kapısını açmaz.

## Risk ve rollback

Boyut metadata tahminidir; sonradan düzenlenmiş medya veya platform retention
kuralları gerçek depolama etkisini değiştirebilir. Tanınmayan journal uyarısı
veri onarımı sağlamaz; güvenli recovery kuralları yürürlükte kalır. Büyük
journal'ların bütün item receipt'leri doğrulanırken kullanılan bellek ve
history query maliyeti performans kabulünde ölçülmelidir; sayfa sınırı tek
oturumdaki receipt sayısını sınırlandırmaz.

Geçmiş temizliği açık onay sonrası yerel kayıtları kalıcı kaldırır; DB
rollback yalnız başarısız transaction'a uygulanır. Başarılı temizlik bir kod
revert'iyle geri getirilemez. Rollback yeni ekran/provider bağlarını kaldırıp
önceki salt okunur yüzeye dönebilir; kalan journal, terminal receipt ve
unresolved güvenlik engeli korunmalıdır.

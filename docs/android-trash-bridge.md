# ENG-19 — Android native çöp kutusu köprüsü

ENG-18 yerel aday incelemesine bağımlıdır. Bu görev native portu hazırlar;
ürün Review ekranındaki sistem aksiyonunu açmaz. Kalıcı Drift operasyonu,
review snapshot → EXECUTING geçişi ve batch orkestrasyonu ENG-21/22 kapsamındadır.

## Sözleşme

`lib/platform/trash_channel.dart`, saf Dart `TrashGateway` portunu uygular.
Kanal `app.gallery/platform.v1`; `capabilities`, `requestTrash`, `reconcile`
payload'ları `version: 1` taşır. Request/reconcile: `operationId` ve
`refs: [{platform, nativeId, volume}]`. Sonuç: aynı operationId ve eksiksiz,
tekrarsız item listesi; status/error kodları domain enum'larıyla eşleşir.
SUCCESS/CANCELLED için `verified: true` zorunludur. Uyumsuz cevap UNKNOWN.

OperationId en fazla 80 karakter, ilk karakter alfanümerik; sonraki karakterler
alfanümerik, `.`, `_`, `:`, `-`. Medya kimliği pozitif canonical signed-64-bit
ondalık sayıdır. Yalnız Android Images, external/external_primary veya takılı
harici volume'un canonical adı kabul edilir. `external`, mevcut photo_manager
adaptörünün aggregate volume'udur; dosya yolundan fiziksel volume türetilmez.
URI/path payload'ı alınmaz. Native URI yalnız MediaStore + ContentUris ile kurulur.
Aynı native ID'yi iki volume alias'ıyla göndermek de reddedilir.

Batch 1–100 öğe; bölme/otomatik tekrar yoktur. 100 uygulamanın ihtiyatlı üst
sınırıdır, Android'in tüm sürümlerdeki evrensel limiti değildir. Android API 30
altında unsupported; eksik kanal unsupported; transport/timeout UNKNOWN.
60 saniyelik Dart timeout sistem isteğini iptal etmez.

## Güvenlik ve yaşam döngüsü

- Tüm kayıt için izin, görünürlük, MIME image, IS_TRASHED=0 ve IS_FAVORITE=0
  tekrar kontrol edilir. Eksik/bilinmeyen/favori bir öğede bütün preflight durur;
  erişilebilir alt küme sessizce gönderilmez.
- Android yalnız `MediaStore.createTrashRequest(..., true)` kullanır. Açık
  uygulama onayını çağıran use case sağlamalıdır; native sistem yetkilendirmesini
  atlamaz. Kalıcı silme, delete fallback veya çöp kutusunu boşaltma yoktur.
- Process başına tek IO executor ve tek aktif native istek vardır. MediaStore,
  journal ve metadata işlemleri UI thread'inde çalışmaz. Sistem launcher main
  thread'indedir. ENG-06 debug prototipiyle karşılıklı busy kapısı vardır.
  Canlı lease operationId sahibine bağlıdır; null veya eski Activity callback'i
  başka isteğin lease'ini serbest bırakamaz. Kalıcı UNKNOWN kapısı lease'ten ayrıdır.
- Sistem penceresinden önce private `noBackupFilesDir/trash-v1` altında
  operationId'nin SHA-256 dosya adıyla AtomicFile pending kaydı yazılır.
  Bu minimal native receipt, ürünün Drift operasyon kaydının yerine geçmez.
  Payload eşleşmeden aynı kimlik başka medya için kullanılamaz. Terminal
  receipt'ler korunur; aynı kimlikle yeniden request sistem çağrısı üretmez.
- Journal okunamaz/bozuksa veya yazılamazsa süreç fail-closed olur. Kayıt
  silinerek UNKNOWN gizlenmez. AtomicFile backup dosyaları da okunur.
- MainActivity, FlutterFragmentActivity kullanır. AndroidX
  StartIntentSenderForResult launcher her Activity oluşumunda sabit sırada
  kaydedilir. OperationId savedInstanceState ile taşınır; callback yalnız
  eşleşen operasyonu tamamlar. Activity dispose bekleyen Dart cevaplarını
  UNKNOWN ile tamamlar, journal korunur. Yeni Activity/process otomatik request
  göndermez. Native runtime Activity tutmaz.
- Onay + aynı öğede IS_TRASHED=1 → SUCCESS; iptal + IS_TRASHED=0 → CANCELLED.
  Görünmezlik, eksik kayıt, izin kaybı ve çelişki UNKNOWN'dır. Kayıp callback
  sonrasında reconcile yalnız IS_TRASHED=1 kanıtıyla SUCCESS'e geçebilir;
  IS_TRASHED=0 iptal kanıtı sayılmaz. Bir UNKNOWN bütün yeni operasyonları bloklar.
- Ham hata, görsel, kimlik, URI, dosya yolu veya EXIF loglanmaz. Journal yalnız
  cihazın özel, yedeklenmeyen alanındadır; sandbox şifreleme garantisi değildir.

Receipt dosyaları idempotency için korunur; uzun vadeli güvenli saklama/pruning
ve ürün DB ile recovery politikası sonraki orkestrasyon/recovery işlerinde
değerlendirilmelidir. Kurulum kaldırılır/veri temizlenirse native kayıt da
kaybolur; bu işlemler testin parçası veya recovery çözümü değildir.

## 12 Aralık 2026 Android kabulü için sağlamlaştırma

İlk taban PR #71 / `2466af8`, teslimde PR #72 / `0f13a4c` esas alındı. Sistem callback'indeki onay/iptal,
MediaStore sorgusundan **önce** aynı AtomicFile makbuzuna yazılır. İptal anında
izin veya görünürlük kaybolursa sonuç UNKNOWN kalır; yeniden erişim verildiğinde
salt okunur reconcile, kalıcı iptal + IS_TRASHED=0 ile CANCELLED doğrulayabilir.
Çelişen geç callback önceki kararı değiştiremez. Canlı sistem penceresi varken
reconcile durumu sonuçlandırmaz; UNKNOWN/busy döner. Native kanal yoksa da
reconcile UNKNOWN/unsupported döner; pending işlem FAILED gibi çözülmez.

Yeni işlemlerde her öğenin fiziksel volume'u, `MediaStore.getVersion` değeri ve
`GENERATION_ADDED` bilgisi sabitlenir. Aggregate `external` yalnız ilk referanstır;
gerçek sistem isteği fiziksel Images URI'leriyle oluşturulur. Version sorgudan
önce/sonra aynı olmalı; yeniden oluşturulan medya veritabanı veya yeniden
kullanılan sayısal ID, eski fotoğrafın başarısı gibi yorumlanmaz. Sistem isteği
oluşturulmadan hemen önce bütün öğelerde kimlik/izin/favori kontrolü tekrarlanır.
Bu kontrolden geçmeyen istek hiç başlatılmadığı kesin olduğunda FAILED olur.
Launcher çağrısı başladıktan sonraki belirsizlik UNKNOWN olarak korunur.

Native v1 makbuzuna opsiyonel `approval` ve `identities` alanları eklendi.
Eski terminal makbuzları değişmeden okunur ve yeniden taşıma başlatmadan döner.
Kimlik kanıtı olmayan eski UNKNOWN makbuzları otomatik başarıya çevrilmez;
veri/journal silme veya tekrar gönderme ile çözülmez. Ürün Drift şeması değişmedi.

Testte Activity recreation, 100 öğenin hazırlanması sürerken başlatılmaz.
Operation sahibiyle eşleşen launcher çalıştıktan sonra test Activity'si yeniden
oluşturulur. Başlangıç ve son dispatch anında Activity görünür/RESUMED olmalı;
kapanmış Activity için henüz çağrılmayan launcher, bilinen FAILED/busy makbuzu verir.

Gerçek sonuçlar [Android kabul kaydında](eng-19-android-acceptance.md) tutulur.

## Fixture doğrulaması

Güncel lifecycle düzeltmesi, salt okunur yeniden yükleme ve eski APK'ya
dokunmadan kullanılan debug sandbox için [12 Aralık cihaz kaydı](eng19-lifecycle-recovery.md).
Mevcut private katalog artık canlı medyaya bağlı olmadan okunabilir; yeni
request öncesi orijinal-byte hash ve aynı snapshot kontrolü ayrıca zorunludur.

`flutter run --debug --target lib/main_android_trash_bridge_probe.dart -d DEVICE_ID`

Teknik ekran ürün UI'sinden ayrıdır. Debug-only yardımcı 100 adet 64×64 cyan/
magenta kareli PNG üretir; yalnız kendi private kataloğunda sabitlediği kayıtları,
dedike albüm/MIME ve orijinal-byte hash eşleşmesiyle kullanır. Kişisel galeri
enumeration yapılmaz. Görsel kimlikleri ekrana veya loga yazılmaz. Fixture üretim
hatasında otomatik medya temizliği veya kalıcı silme yoktur.

1. Capability kontrol et, gerekiyorsa kullanıcı eylemiyle fotoğraf okuma izni ver.
2. `Prepare or load 100 synthetic fixtures` ile sentetik kataloğu hazırla.
3. Uygulama içi `Keep fixtures` sistem isteği başlatmamalı.
4. Uygulama onayı sonrası Android'de önce İptal seç. 100 CANCELLED ve ikinci
   eşzamanlı çağrı için busy beklenir.
5. Ayrı denemede `Recreate Activity after native launch and pause` seçeneğiyle yine iptal et; geri açılınca
   katalog ve read-only reconcile kullan. Otomatik yeniden istek olmamalı.
6. Ancak kullanıcının ayrıca verdiği fixture taşıma onayıyla yeni denemede
   Android sistem onayını ver. 100 SUCCESS, 0 UNKNOWN beklenir.
7. Process yeniden açılışında aynı katalog + reconcile terminal receipt'i
   korumalı; yeni sistem penceresi açılmamalı. Normal APK'ya dönmeden native
   pending/UNKNOWN bulunmamalı. Sistem çöp kutusunu kullanıcı elle gözleyebilir;
   kişisel çöp kutusu içeriği dump/screenshot alınmaz.

Gerçek cihaz sonuçları `docs/test-evidence.md` içinde kaydedilir. Daha eski API,
diğer üretici, limited/revoked, gerçek process-death-during-prompt ve iOS ayrı
kabul kapsamlarıdır; fake test bunların gerçek cihaz karşılığı değildir.

## Kaynaklar

- [MediaColumns generation ve MediaStore version ilişkisi](https://developer.android.com/reference/android/provider/MediaStore.MediaColumns#GENERATION_ADDED)

- [MediaStore.createTrashRequest / SDK ve URI sınırları](https://developer.android.com/reference/android/provider/MediaStore#createTrashRequest(android.content.ContentResolver,%20java.util.Collection%3Candroid.net.Uri%3E,%20boolean))
- [Activity Result: yeniden yaratılmada kayıt ve callback](https://developer.android.com/training/basics/intents/result)
- [FlutterFragmentActivity / ActivityResultCaller](https://api.flutter.dev/javadoc/io/flutter/embedding/android/FlutterFragmentActivity.html)
- [IS_TRASHED](https://developer.android.com/reference/android/provider/MediaStore.MediaColumns#IS_TRASHED)

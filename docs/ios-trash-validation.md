# ENG-20 — iOS destek kapısı ve native kabul planı

Durum: **BLOCKED — Mac/Xcode ve gerçek iPhone kabulü yok**. Bu belge PhotoKit
implementasyonu veya iOS yayın onayı değildir. PM'nin sıradaki göreve devam
talebiyle, roadmap'in Mac yokken izin verdiği Dart unsupported kapsamı hazırlanır.
ENG-19'un açık Android cihaz kabulü kapanmış sayılmaz.

## Şimdiki uygulama

- `UnsupportedTrashGateway` saf Dart'tır; Flutter, MethodChannel, PhotoKit veya
  DB çağrısı yapmaz. Capability `unsupported` döner.
- `requestTrash`: çağrı native'e gönderilmediği için her öğe `failed/unsupported`.
- `reconcile`: önceden gönderilmiş bir işlemin sonucunu kanıtlayamadığı için
  her öğe `unknown/unsupported`. Destek eksikliği geçmiş işlemi failed/cancelled
  veya başarı saymak için kullanılmaz.
- OperationId ve opaque iOS MediaId olduğu gibi korunur. Android ondalık ID,
  volume ve IS_TRASHED kuralları iOS kimliğine uygulanmaz. Sonuç map'i immutable.
- Composition root `createTrashGateway`: yalnız native Android `TrashChannel`
  kullanır. iOS, web ve desktop unsupported kalır. Bir kanalın yüklü olması veya
  supported dönmesi iOS kapısını açamaz. Riverpod da aynı seçimi uygular.
- Ürün Review aksiyonu hâlâ kapalıdır. İzin ekranı, iCloud açıklaması veya sahte
  native başarı eklenmedi. Paket/lockfile, Swift, Info.plist ve DB şeması değişmez.

## Mac geldiğinde hazırlanacak ortam

1. Gerçek Mac, Xcode, fiziksel iPhone/iOS sürümü ve Flutter/Dart sürümünü kaydet.
   `flutter doctor -v`, `xcodebuild -version` ve `flutter devices` sonuçlarını
   yalnız gerekli ortam bilgileriyle kanıta ekle. Cihaz seri numarası yayımlama.
2. ENG-07 fizibilite ve ENG-08 iOS izin adaptörünü tamamla. Şimdiki Info.plist'te
   `NSPhotoLibraryUsageDescription` yok; PhotoKit erişiminden önce TR/EN gerekçe
   metnini ekle ve izin/veri erişimi başlangıçta kendiliğinden açılmasın.
3. İmzasız derlemeyi `flutter build ios --debug --no-codesign` ile doğrula.
   Signing ve cihaz kurulumu ayrıca kullanıcı yetkisiyle yapılır. Windows
   analyze/test veya platform override, Swift derleme/iPhone sonucu değildir.
4. Teste ayrılmış kütüphane/hesap kullan; yalnız geometrik PNG fixture üret.
   Fixture referanslarını uygulamanın private kataloğunda sabitle. Gerçek fotoğraf,
   localIdentifier, path, EXIF ve ham native hata logu/screenshot'ı alma.
5. Limited testte genel albüm enumeration'a dayanma: Apple, limited erişimde
   kullanıcı albümlerinin fetch/create edilemediğini belirtir. Katalogdaki
   fixture'lar ve kullanıcının seçtiği referanslar üzerinden test et.

## Native tasarım ve kabul kapıları

Swift handler aynı domain portunu, sürümlü payload ve typed hata kodlarıyla
karşılar. iOS localIdentifier opaque'tir; Android URI veya fiziksel dosya yolu
değildir. Android adaptörünün ref doğrulayıcısı veya sabit 100 sınırı iOS'a
kopyalanmaz; iOS batch sınırı ayrıca belirlenip cihazda doğrulanır.

`.readWrite` erişimi ve limited kapsamı native çağrıdan hemen önce yeniden
kontrol edilir. PHAsset fetch sonucu eksikse görünmezlik silme kanıtı sayılmaz;
favori true/bilinmeyen korunur. Nihai kapsam uygulama onayına bağlı immutable
snapshot'tır; alt küme sessizce gönderilmez.

Kullanıcı uygulama onayı verdikten sonra tek operasyon kaydı kalıcı yazılır;
PhotoKit değişikliği `performChanges` içinde başlatılır ve completion yalnız
bir kez eşleşen operationId'ye işlenir. Native/system yetkilendirmesi korunur;
kalıcı silmeye veya başka yazma API'sine fallback eklenmez. Aynı operasyon
yeniden gönderilmez. Timeout, izin kaybı veya process death halinde UNKNOWN,
yalnız read-only reconcile; otomatik native retry yoktur.

Android'in IS_TRASHED kolonu iOS'ta varsayılmaz. PhotoKit completion sonucu,
uygulamanın desteklenen iOS sürümünde ayrıca doğruladığı Recently Deleted
davranışıyla birlikte değerlendirilir. Asset'in fetch'ten kaybolması tek başına
başarı/iptal kanıtı değildir. Gerekli gözlem yoksa UNKNOWN korunur. Ürün kapısını
açmak için gerçek fixture davranışı ve açık sonuç semantiği Tech Lead tarafından
incelenmelidir.

## Cihaz test matrisi — şu an tamamı NOT RUN / ortam BLOCKED

| Senaryo | Beklenen kabul |
|---|---|
| İzin reddi / restricted / kapsamdan çıkarma | Yazma yok, typed hata, erişim kaybı başarı sayılmaz |
| Limited seçim | Yalnız seçilmiş sentetik fixture erişilebilir; diğer referanslar korunur |
| Uygulama içi iptal | PhotoKit mutasyon sayısı sıfır |
| Sistem iptali | Doğrulanmış iptal sonucu; fixture galeride kalır |
| Ayrı fixture taşıma onayı + sistem onayı | Completion ve Recently Deleted gözlemi, sayı/kapsam eşleşir |
| İki eşzamanlı onay | Tek native operasyon; diğerine busy, çift completion yok |
| Favori / bilinmeyen favori / eksik asset | Sessiz alt küme veya yanlış başarı yok |
| Arka plan / foreground / process death / timeout | Kalıcı kimlik ve UNKNOWN korunur; yeniden yazma yok |
| Aynı operationId, farklı payload | Reddedilir; aynı kimlik tekrar taşıma yapmaz |
| iCloud açık / çevrim dışı iCloud-only fixture | Erişilemeyen medya hata/UNKNOWN; tümünü başarı gösterme yok |
| Yeniden açılış ve reconcile | Salt okunur gözlem; kayıp callback iptal varsayılmaz |
| TR/EN, Son Silinenler/iCloud açıklaması | Senkronizasyon etkisi anlatılır; süre/geri yükleme/boş alan garantisi yok |

iCloud Photos kullanan fotoğrafların işlemi diğer bağlı cihazlara yansıyabilir.
Bu deneme kişisel hesap/fotoğrafla yapılmaz. Recently Deleted içeriğini uygulama
boşaltmaz; geri yükleme ve saklama süreleri garanti edilmez. Test sonunda native
unresolved kontrolü yapılmadan kurulum/veri sıfırlama veya APK/uygulama değişimi
recovery çözümü olarak kullanılmaz.

## Açılma şartı ve kanıt

Swift derlemesi, ENG-07/08 izin kabulü, fixture cancel/approve/busy/lifecycle ve
Recently Deleted/iCloud gözlemi olmadan iOS `supported` yapılmaz. Her satır için
cihaz/OS, kaynak commit veya snapshot, komut, sonuç ve yorum kaydedilir. Durum
PASS olamıyorsa NOT RUN/BLOCKED açık kalır. Bu Dart teslimi iOS issue'sunu DONE
veya native implementasyon tamamlandı saymak için gerekçe değildir.

## Resmi kaynaklar

- [Apple: Photo Library değişiklikleri ve sistem yetkilendirmesi](https://developer.apple.com/documentation/photokit/requesting-changes-to-the-photo-library)
- [Apple: readWrite, limited erişim ve usage description](https://developer.apple.com/documentation/photokit/delivering-an-enhanced-privacy-experience-in-your-photos-app)
- [Apple: fotoğraf silme, Recently Deleted ve iCloud etkisi](https://support.apple.com/en-us/104967)

Bu kaynaklar test planını destekler; repository'deki Swift kodunun derlendiği
veya PhotoKit çöp kutusu davranışının cihazda doğrulandığı anlamına gelmez.

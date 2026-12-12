# ENG-15 · Fotoğraf ve özel kaydırma ekranı

ENG-16/17 güncellemesi: Bu belgedeki callback-null / karar kullanılamıyor sınırları ENG-15 tesliminin tarihsel kapsamıdır. Güncel dalda üretim callback'i atomik karar controller'ına bağlıdır; ENG-17 geri alma bağlantısı da vardır. İnceleme aday listesi ENG-18 kapsamında kalır. [Güncel karar sözleşmesi](../decision-engine.md), [geri alma](../undo-decisions.md).

Issue #16; taban main 271a768 / UI-03 PR #65. Onaylı spec0.8/token0.2;
SWP, SWP-IMAGE, SWP-MISSING, SWP-FAVORITE, SWP-NO-FAVORITE ve SWP-DB.
Tasarım sahibi/Tech Lead kullanıcı atamasıyla @ozgurdagli. Kod incelemesi bağımsız
insan reviewer onayı veya tam ürün kabulü değildir.

| Tasarım | Uygulama |
|---|---|
| SWP | SwipeScreen: gerçek SessionPosition, mevcut ordinal+1/toplam, fotoğraf ve albüm kapsamı; 608px azami tek sütun, güvenli alan ve dikey kaydırma |
| Fotoğraf | Yalnız ENG-11 boyutlu thumbnail/cache portu (192–1024px), BoxFit.contain; orijinal dosya/EXIF yolu yok, decode tamamlanmadan karar kapalı |
| SWP-IMAGE | Yükleme, eksik thumbnail, decode hatası; açık yenilemede yalnız o cache girdisi evict edilir, native istek/oturum kararı yok |
| SWP-MISSING | Resolve sonucu erişilemiyorsa eski görüntü kaldırılır; açık retry ve güvenli Home dönüşü. Sahte skip/ilerleme yok |
| SWP-FAVORITE / NO-FAVORITE | Snapshot yerine güncel resolve metadata kullanılır. true/null favori durumunda sol aday yolu kapalı; hazır callback varsa sağ Tut açık |
| SWP-DB | Callback başarısızsa aynı kart merkeze döner, hata live-region ile sunulur; açık yeniden deneme dışında tekrar yok |
| İzin/galeri değişimi | Permission revision ve gallery read epoch tüm eski frame'i iptal eder; geç yanıt/animasyon eski fotoğrafı geri getiremez |
| Busy / readonly | Animasyon ve callback tek uçuş kilidi; recovery/completed/review vb. durumlarda fotoğraf içeriği yüklenmez ve düzenleme yok |

## Karar bağlantısı ve sınırlar

ENG-15 fotoğraf ve etkileşim sunumudur. PhotoCard.onDecision ve
SwipeScreen.onDecision testlerde kontrollü callback ile doğrulanır. Üretimde
callback null'dır: Tut/Aday kapalıdır ve kararın kullanılamadığı açıkça yazılır.
Sahte karar kaydı, sahte ilerleme veya fotoğrafı değiştirmiş gibi başarı yoktur.
Gerçek kalıcı karar motoru ENG-16, undo ENG-17, review ENG-18 kapsamında bağlanır.
Bu nedenle Undo/Review yerleri görünür fakat kapalıdır. Üretimde fotoğraflar
kaydırılarak henüz ilerlemez; bu issue'nun fake callback kabulü gerçek kayıt
olarak gösterilmez. Yakınlaştırma, prefetch optimizasyonu ve son performans kabulü
bu teslimde eklenmedi. Cold-start discovery ENG-23 olarak kalır.

Buton, özel semantik eylem ve yatay hareket aynı PhotoCard karar yolunu kullanır.
Callback, kabul animasyonu bittikten sonra çağrılır; DB kaydı ve yeni identity
verme sorumluluğu çağırandadır. false/exception kartı geri getirir. true aynı
identity'yi kilitler; yeni fotoğraf gelmeden ikinci karar gönderilmez. İzin
kapatılıp açılması outstanding callback kilidini kaldırmaz; geç başarılı sonuç
aynı fotoğrafı tekrar açmaz. Disposal/animasyon iptali özel hata ayrıntısı yaymaz.

SwipeMotion token verisini tek yerden okur: %25 mesafe veya aynı yönde en az
%10 +800 logical px/s; yatay baskınlık zorunlu. GestureDetector yalnız yatay
hareketi alır, dikey ListView davranışı korunur. Snap-back160ms, kabul180ms;
reduced motion0ms. AnimationController.dispose/orCancel ile bekleyen ticker
sonlandırılır. Renk yanında görünür eylem metinleri, Material buton odağı ve
custom semantics bulunur. Fotoğraf kimliği veya dosya yolu metne/loga yazılmaz.

## Test sınırları

Sentetik host fixture'ları, bağımsız PNG renkleri ve gerçek SQLite Home akışı
kullanılır. Widget callback'leri üretime taşınmaz. Native hedef
integration_test/android_swipe_test.dart iki gerçek fixture-albüm→snapshot→SWP→
Home/resume testi ve ayrı üç renkli kart callback testinden oluşur. Gerçek
üretim ekranında callback null doğrulanır; gerçek fotoğraflar için karar/native
trash gönderilmez. Home fixture temizliği yalnız bu koşunun satırlarını etkiler.

Cihaz komutu:

```sh
flutter test integration_test/android_swipe_test.dart -d DEVICE_ID --no-uninstall --dart-define=EXPECT_LIMITED=true --dart-define=EXPECT_LARGE_TEXT=true --dart-define=EXPECT_LANDSCAPE=true --reporter expanded
```

Son gerçek PASS/FAIL sonuçları docs/test-evidence.md içinde kayıtlıdır.
TalkBack kullanıcı tercihiyle kapalı; host semantik testleri gerçek sesli okuma
kabulü değildir. iOS/VoiceOver build ve cihaz kabulü Mac/Xcode olmadığı için
BLOCKED. Bu çalışma UI-04 final MVP kabulü veya yayın onayı değildir. Rollback
kod değişikliğini geri alır; kullanıcı DB/galeri dosyalarını silmez.

Resmî davranış kaynakları: [GestureDetector](https://api.flutter.dev/flutter/widgets/GestureDetector-class.html),
[AnimationController/orCancel](https://api.flutter.dev/flutter/animation/AnimationController-class.html),
[Image.memory/contain/decode callbacks](https://api.flutter.dev/flutter/widgets/Image/Image.memory.html).
Kurulu Flutter3.44.0/Dart3.12 ve mevcut lockfile kullanılır; yeni paket yoktur.

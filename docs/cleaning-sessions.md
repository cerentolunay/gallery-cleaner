# ENG-14 · Kalıcı temizlik oturumu

Issue #15; ENG-13 / PR #61 üzerine kurulu teslim. Ürün şeması v1 değişmez.

## Oluşturma ve sabit sıra

`SessionController` uygulama girişidir; `SessionRepository` saf Dart portu,
`DriftSessionRepository` veri adaptörüdür. Karar/undo portu bu teslimde taklit
edilmez. Navigasyon yalnız `SessionLifecycle` yeteneğine bağımlıdır.

Filtre, UTC başlangıç/bitiş ve albüm kimliğiyle saklanır. Kaynak 50 metadata
kaydıyla sayfalanır. Fotoğraf, dosya yolu, thumbnail veya EXIF saklanmaz.
Kimlik `(platform,nativeId,volume)` ile tekilleştirilir. Tarih azalan, bilinmeyen
tarihler sonda; eşitlikte platform, volume ve nativeId metin sırası kullanılır.
Var olan `media_ref.id` korunur; parent kaydı REPLACE ile silinmez.

Hazırlık `session_snapshot_stage.sqlite` adlı ayrı, özel ve Android yedekleme
kurallarıyla hariç tutulan dizindeki geçici DB'dedir. SQLite TEMP belleği veya
galerinin tamamını tutan Dart listesi kullanılmaz. Aynı uygulama kapsamındaki
staging sahibi eşzamanlı oluşturmayı engeller. Yeni hazırlık, önceki yarım
hazırlığın satırlarını temizler. Bu temizlik ürün DB'sini veya galeriyi silmez;
fiziksel güvenli silme garantisi vermez.

Son sayfa tamamlanana kadar ürün DB'sinde oturum yoktur. Tam metadata listesi
tek ürün transaction'ında sayfalarla kopyalanır; yoğun ordinal `0..n-1`,
`cursor=0`, `revision=0`, `ACTIVE` birlikte commit edilir. Galeri/native
okumaları ürün transaction'ının dışındadır. Boş sonuç, kaynak hatası, tekrar
eden cursor, izin/kaynak değişimi veya commit öncesi iptal yarım ACTIVE kayıt
bırakmaz. Otomatik yeniden başlatma yoktur.

İptal işbirliklidir: devam eden native sayfa çağrısı dönene kadar beklenebilir.
Transaction commit sınırına kadar görülen iptal rollback eder. Commit kazandıysa
sonuç oluşturulan oturumdur; kullanıcıya iptal edilmiş gibi sunulmaz. Geçici
temizliğin hatası commit edilmiş oturumu başarısız olarak raporlamamalıdır.

## Okuma ve geçişler

`position` yalnız saklanan oturum, toplam sayı ve cursor ordinal'indeki tek
metadata kaydını döndürür. Sonradan galeriye eklenen fotoğraflar mevcut oturuma
eklenmez. Sıradaki kararı kaydetme/cursor ilerletme ENG-16 kapsamındadır.

Tek geçiş politikası ve transaction içindeki revision kontrolü kullanılır:

| Komut | Kabul edilen başlangıç | Sonuç |
|---|---|---|
| pause | active, paused | paused |
| resume | paused, active | active |
| resume | review | review; incelemeyi korur |
| review | active, paused, review | review |
| returnToActive | review | active; açık düzenleme komutu |

Aynı duruma geçiş idempotenttir; gerçek durum değişimi revision'ı artırır.
Eski revision reddedilir. Executing/completed/partial/recoveryRequired durumları
bu komutlarla açılmaz. Bitmemiş native işlem varken aynı oturum düzenlenmez;
yeni oluşturma da bitmemiş işlem veya executing/recoveryRequired oturum
tarafından engellenir. Bu kontrol commit sırasında tekrar yapılır. İşlem
durumuna yeni enum anlamları uydurulmaz; belirsiz native işleme retry yapılmaz.

## Arayüz sınırı

Spec 0.8 / token 0.2: FIL önizlemesindeki Devam → HOM-LOADING hazırlık →
mevcut session route. `GalleryAction`, `GalleryLoadingIndicator`, `GalleryNotice`
ortak bileşenleri kullanılır. İptal/geri transaction sonucunu bekler; izin kaybı
ve widget kapanışı eski callback'in navigasyon yapmasını engeller. TR/EN
eşlemesi `design/copy.md` ve `design/l10n-key-map.json` içindedir.

Home tasarımı #49, fotoğraf kartı/swipe ENG-15, karar ENG-16, uygulama açılışında
kalıcı oturumu bulma/process-death kurtarma ENG-23 ve kalıcı onboarding ENG-25
bu teslimin dışındadır. Bu nedenle yeni oturum route'u hâlâ geliştirme
yer tutucusunu gösterir; başlatma verisinin kalıcı olması swipe'ın hazır olduğu
anlamına gelmez. Ürün backend sunucusu kullanmaz.

## Doğrulama

Host DB/domain ve widget testleri `test/features/cleaning` ve
`test/features/gallery/session_preparation_screen_test.dart` altındadır.
Android integration hedefi `integration_test/android_session_snapshot_test.dart`;
yalnız sentetik metadata kullanır, fotoğraf izni istemez. Gerçek komut/sonuçlar
`test-evidence.md` içindedir. iOS Mac/Xcode yokluğu nedeniyle BLOCKED; host test
başarısı iOS cihaz kabulü değildir. Süreç öldürme ve gerçek 50k cihaz performansı
bu teslimde doğrulanmış sayılmaz.

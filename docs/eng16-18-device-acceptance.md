# ENG-16 / ENG-17 / ENG-18 ortak Android cihaz kabulü

12 Aralık 2026: İlk erteleme kararından sonra tablet bağlandı ve ortak Android kabulü tamamlandı. **Android PASS**; güncel sonuçlar [kabul raporunda](android-eng16-18-acceptance.md). #17/#18/#19 kapanış kanıtı bu rapor ve test-evidence.md kaydıdır. Host/APK sonucu tek başına cihaz testi sayılmadı; gerçek tablet ve normal APK favori/izin kontrolleri ayrıca yapıldı.

Hedef: kullanıcının Android tableti; bağlanınca gerçek model/OS ve kurulacak commit kaydedilir. Önceki kayıt Samsung tablet/API36 olsa da yeni koşuda yeniden doğrulanır. Sadece beş geometrik ENG-05 fixture fotoğrafı kullanılır. Kişisel fotoğraflar seçilmez, kimlik/yol/içerik loglanmaz. TalkBack kullanıcı isteğiyle kapalı kalır; sesli kabul NOT RUN olarak kalır.

1. Native journal'da bekleyen/belirsiz taşıma bulunmadığı ve mevcut verilerin korunacağı doğrulanır. Normal ürün APK'sı install -r ile kurulur. Uninstall, uygulama verisini temizleme ve journal sıfırlama yapılmaz. Bekleyen işlem varsa kurulum durdurulur.
2. Sınırlı izin yalnız fixture'larla doğrulanır. Fixture albümü tekil ve erişilebilir değilse başka galeriye fallback yapılmaz. TR/EN sade ana akış ve albüm filtresi açılır.
3. ENG-16: üç ayrı fixture art arda aday yapılır; hızlı tekrar/gesture+buton yalnız tek karar üretir. Tut, cursor ve ilerleme kontrol edilir. Son fotoğraf sonunda Review'a erişilir; galeride hiçbir öğe taşınmaz.
4. ENG-17: birkaç karar art arda geri alınır; LIFO sırası, doğru fotoğraf/ilerleme, ilk öğede disabled ve kaydetme sırasında geri kilidi doğrulanır. Son kart geri alındığında fotoğraf ekranına geçilir.
5. ENG-18: yalnız adaylar listelenir; adet/bilinen boyut/bilinmeyen boyut özeti kontrol edilir. Tek aday çıkarılır; sayı güncellenir ve seçim kontrolünde çıkarılmış öğe görünmez. Geri al çıkarılan öğeyi yeniden aday yapmaz; kalan uygun swipe'lar geri alınabilir.
6. Tümünü iptal penceresinde önce Vazgeç/İptal, sonra onay denenir. İptalde liste değişmez; onayda aday sayısı sıfır olur, ilerleme kapanır ve fotoğraflar galeride kalır.
7. Kısmi Review'dan geri dönüşte aynı kararsız fotoğraf kalır. Son fotoğrafı bitmiş Review'dan geri Home'a gider; oturum REVIEW olarak korunur. App arka plan/ön plan ve sistem geri tuşu denenir. Process-death sonrası oturum keşfi ENG-23 kapsamındadır; burada tamamlanmış sayılmaz.
8. Kullanıcı yalnız sentetik fixture'ı native galeride favori yaparsa fresh favori dışlaması doğrulanır. Platform favorite unknown üretmiyorsa bu durumun host testi kaydedilir, fiziksel PASS uydurulmaz.
9. Android ayarlarından izin kapatılıp geri dönülür. Eski fotoğraf byte'ları gösterilmez; hazırlanmış önizleme kullanılamaz. Sınırlı fixture erişimi geri verilerek kayıtların korunduğu kontrol edilir.
10. Dar görünüm/büyük metin, yön ve açık/koyu tema kontrol edilir. Değiştirilen font, yön ve USB ekran açık tutma ayarları başlangıç değerlerine döndürülür; normal ürün uygulaması bırakılır.

Bu üç görevin kabulü **sistem çöp kutusuna taşıma gerektirmez**. ENG-18 üretim önizlemesi native çağrı yapmaz; son sistem onayı ENG-21'e aittir. Yeni bir taşıma testi gerekirse yalnız o test için oluşturulmuş fixture ve kullanıcının ayrıca verdiği onay kullanılır. iOS cihaz/Mac kabulü ayrı kalır; bu Android koşusu iOS PASS değildir.

Sonuç kaydı: her adım için PASS / FAIL / NOT RUN, commit/APK, cihaz/OS, varsa düzeltme ve tekrar koşusu docs/test-evidence.md ve ilgili issue'lara eklenir. Kabul gerçekten geçmeden issue'lar kapatılmaz.

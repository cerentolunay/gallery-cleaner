# Oturum ve gezinme sadeleştirmesi

17 Aralık 2026 · Kullanıcının sekiz UX talebi · Yerel dal: `feature/ux-flow-simplification` · Taban: `5ea77d1` (main/PR #81 merge'i `878bf6e` ile aynı kaynak ağacı).

## Uygulanan kapsam

| Sıra | İstek | Davranış |
|---|---|---|
| 1 | Çöp kutusu sonrası aynı inceleme penceresinde kalma | Kapalı taşıma sürümünde çıkmaz dialog ve taşıma düğmesi kaldırıldı. Açık doğrulama akışında ayrı “Çöp kutusuna taşınsın mı?” başlığı kullanılır |
| 2 | Uzun metinler | Ana açıklamalar kısaltıldı. Boyut, saklama ve kalıcı silmeme ayrıntıları açılabilir “Bilmen gerekenler” alanına taşındı. Grup iptali ve eşzamanlama etkisi onayda görünür kalır |
| 3 | Sürekli kaydırma yönergeleri | Her fotoğraf altında tekrarlanan sola/sağa kaydırma metni kaldırıldı. Adaya ekle/Geri al/Sakla etiketleri korunur |
| 4 | Oturumu kolay bitirme | Dört kareli inceleme simgesinin yerine görünür “Bitir ve gözden geçir” düğmesi eklendi |
| 5 | Düğmeler altındaki alan | Sabit inceleme eylemi kullanılır. Aday ekranındaki “Kaydet ve çık” kararları değiştirmeden ana ekrana döner |
| 6 | Aşağı kaydırarak kapatma | Fotoğrafta yeterli aşağı hareket, × ile aynı güvenli pause/çıkış yolunu kullanır. Kısa ve yukarı hareket çıkış veya karar oluşturmaz; yukarı hareket sayfayı kaydırabilir |
| 7 | Gezinmeyi yukarı alma | Home/Geçmiş/Ayarlar alt çubuğu kaldırıldı. Üstte erişilebilir hedefler, dar ekran/büyük yazıda simgeler bulunur |
| 8 | Gereksiz ana ekran başlığı | Ana ekrandaki “Ana Sayfa” başlığı kaldırıldı. Sekme state'i ve kaydırma konumu korunur |

## Teknik sınırlar

Değişiklik sunum ve navigasyon katmanındadır; DB şeması, bağımlılık sürümü, domain kararları veya native köprü değişmez. Aşağı kaydırma fotoğraf kararı yazmaz. Bekleyen yazma, izin revizyonu, yeni fotoğraf kimliği, favori koruması ve recovery kilitleri geçersiz devamı engeller.

Review'dan çıkış, `leaveReview` veya toplu iptal üzerinden yapılmaz: kayıtlı REVIEW/cursor/adaylar korunur. Toplu iptal hâlâ ayrı onay ister ve yalnız yerel kararları günceller. Uygulama onayı ve sistem yetkilendirmesi olmadan taşıma yoktur; kalıcı silmeye dönüş ve UNKNOWN otomatik retry yoktur.

**Taşıma bu sürümde kapalıdır.** Bu UX görevi ürün güvenlik kapısını açmaz. Açık taşıma akışı yalnız sentetik test ortamında etkinleştirilir. Yeni fiziksel Android/iOS kabulü bu işin yerel widget testlerinden çıkarılamaz.

## Doğrulama ve teslim

Gerçek komutlar ve sonuçları [test kanıtında](../test-evidence.md) kaydedilir. Sentetik görsellerle Windows golden'ları, 320 px/büyük yazı, üst gezinme state'i, adayların korunması, yatay/dikey gesture ayrımı ve geçersiz izin/UNKNOWN regresyonları kontrol edilir. Uygulama aşamasında uzak işlem yapılmadı; PM'nin sonraki talebi ayrı commit'lerle özellik dalına gönderimdir. PR, merge ve GitHub CI/CD bu gönderimin kapsamında değildir.

Değişen kod grupları: `GalleryTabShell`, `HomeScreen`, `SwipeScreen`, `PhotoCard`, `ReviewScreen`, `GalleryConfirmation`, route bağlantısı, TR/EN yerelleştirme ve ilgili test/golden'lar. CONTRIBUTING içindeki yerel format/analiz/test ve kaynak üretim sözleşmesi esas alınır.

Ana dosyalar: `lib/app/presentation/{tab_shell,app_route_screen}.dart`,
`lib/features/home/presentation/home_screen.dart`,
`lib/features/cleaning/presentation/{swipe_screen,review_screen}.dart`,
`lib/features/cleaning/presentation/widgets/photo_card.dart`,
`lib/shared/widgets/gallery_components.dart`, `lib/l10n/app_{tr,en}.arb` ve
üç generated yerelleştirme dosyası. İlgili Home, cleaning, router ve MVP
testleriyle Android review kabul testi güncellendi; üst menü golden testi
eklendi. Toplam 29 PNG golden referansının beşi yenilendi, dördü bu görevde eklendi.

Son doğrulama: **936/936 Flutter testi, 8/8 gizlilik testi, temiz analiz ve
format**. Kaynak üretimi ve lockfile kontrolü geçti. Ayrı UI Preview Android
APK'sı yerel çevrimdışı Gradle ile derlendi; ana çalışma klasöründe
`build/phone-download/GalleryCleaner-Latest.apk` hazırdır. Telefon kurulumu
ve gerçek cihaz kabulü yapılmadı.

## Ayrı commit'lerle repo teslimi

PM'nin “bunları ayrı ayrı repoya gönder” talebi dört konuya ayrılır:

1. `d384ecd` — İnceleme/onay akışı, kısa metinler ve adayları koruyan çıkış.
2. `3057933` — Görünür bitirme düğmesi, sade swipe ekranı ve aşağı kaydırarak çıkış.
3. `de657a0` — Üst gezinme ve yinelenen ana ekran başlığının kaldırılması.
4. `docs: record UX validation and separate delivery` — Tasarım sözleşmeleri ve test kanıtları.

Her kod commit'i ilgili test/golden değişikliklerini içerir. Ortak route ve
router test dosyaları hunk bazında ayrılır; son kaynak dosyalarının içeriği
936 testin geçtiği sürümle aynıdır. Son commit yalnız dokümantasyondur.
Teslim dalı [`feature/ux-flow-simplification`](https://github.com/cerentolunay/gallery-cleaner/tree/feature/ux-flow-simplification).
Ana dala gönderim veya PR açılması yoktur; workflow yalnız main push/PR/manual
olaylarında tanımlıdır ve bu özellik dalı push'u için çalıştırılmaz.

## PR açıklaması taslağı

Başlık: `fix: simplify session review and move navigation to the top`

Fotoğraf incelemesini bitirmek için keşfedilmesi gereken simgeyi görünür bir eylemle değiştirir; aşağı kaydırma mevcut kayıtlı çıkış yolunu kullanır. İnceleme ekranında uzun açıklamalar açılabilir, “Kaydet ve çık” adayları korur ve taşıma kapalıyken çalışmayan onay penceresi açılmaz. Home/Geçmiş/Ayarlar üstten erişilir; ana ekranın yinelenen başlığı kaldırılır.

Doğrulama: 936 Flutter ve 8 gizlilik testi geçti; analiz/format temiz, yerel
Android APK derlemesi başarılı. Fiziksel cihaz doğrulaması NOT RUN; iOS/Mac
erişimi BLOCKED. Üretim taşıma kapısı ve bütün onay/UNKNOWN güvenlik kuralları
korunur. Geri alma bu dalın sunum/navigasyon değişikliğini geri çevirmektir;
DB migration gerekmez. GitHub CI/CD kullanıcı isteğiyle bu teslimde çalıştırılmadı.

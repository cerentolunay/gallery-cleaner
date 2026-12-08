# UX-07 · Erişilebilirlik ve kullanılabilirlik doğrulaması

7 Aralık 2026 · [UX-07 #44](https://github.com/cerentolunay/gallery-cleaner/issues/44) · [Düzeltilmiş prototip](prototype/index.html) · [Statik alternatif](high-fidelity/index.html#swp)

Tasarım sahibi Özgür (@ozgurdagli). Tech Lead reviewer bekliyor. Taban `93af340` ve yerel UX-06 prototipidir. Ölçüm Windows üzerinde Edge headless ile yapıldı. Veriler sentetikti. Katılımcılı oturum sayısı **0**. Önceki sohbet sorusu etikete ilişkin bir tasarım geri bildirimidir. Moderatörlü oturum olarak sayılmadı.

## Ölçümlerin kapsamı

| Senaryo | Yöntem / kanıt | Sonuç | Aksiyon |
|---|---|---|---|
| Normal metin kontrastı | Gezinilen ana durumlarda hesaplanan tarayıcı renk değerleriyle WCAG sRGB formülü. Ölçülen en düşük değer açık temada 8,02:1, koyu temada 9,10:1. | **PASS** | İki temada aday ve koruma anlamı metinle kalır. |
| Dokunma hedefi | Her koşulda 57 etkin kontrol örneğinin DOM kutusu ölçüldü. Toplam 456 ölçümde 48 CSS px hedefi, ±0,5 px toleransla kontrol edildi. | **PASS** | Gerçek Android dp ve iOS pt ölçümü cihaz kabulünde. |
| Küçük ekran, büyük yazı ve TR/EN | 320 ve 768 CSS px, %100 ve %200 kök yazı boyutu, TR/EN, açık/koyu ve iki hareket tercihi. Sekiz tarayıcı koşulu. | **PASS** | Filtre, swipe, aday listesi ve onayda yatay taşma görülmedi. |
| Güvenli alan | CSS safe-area değişkenlerine üst 27, sol 18, sağ 19 ve alt 35 CSS px verildi. Kenar boşlukları ve taşma aynı testte kontrol edildi. | **PASS** | Gerçek cihaz kesiti / sistem çubuğu ayrı kontrol edilecek. |
| Sıralı odak ve odağa dönüş | Filtrede albüm → tarih sırası. Odaklanmış seçim değiştirildi, onay ve iptal ekranlarından dönüldü, adaylar tek tek çıkarıldı. | **PASS** | Filtre alanı odağı korur. Onaydan dönünce tetikleyen düğme, son aday çıkınca boş liste başlığı odak alır. |
| Erişilebilir etiket ve durum | Fotoğraf alternatif metni ve her aday için ayırt edilebilir çıkarma etiketi kontrol edildi. Karar ve Undo aynı kalıcı `role=status` bölgesine yazıldı. | **PASS** | Bu kontrol DOM semantiğidir. TalkBack ve VoiceOver sesli duyurusu ayrıca dinlenecek. |
| Reduced motion | Normal medya tercihi ve Edge’in reduced-motion emülasyonu ayrı çalıştırıldı. Eşik altı harekette reduce koşulunda iptal metni anında geldi. | **PASS** | Metin geri bildirimi hareket olmasa da görünür kalır. |
| Aday işaretleme, Undo, review ve iptal | Katılımcısız, senaryo bazlı tarayıcı incelemesi. Adayın galeride kaldığı metinden doğrulandı. Undo ve aday çıkarma denendi. Onaydan ve iptal panelinden güvenli dönüş kontrol edildi. | **PASS** | 2–3 katılımcıyla ayrı oturum ve gözlem kaydı açık. |
| Gerçek kullanıcı oturumu | Katılımcı ile oturum gerçekleşmedi. | **NOT RUN** | İlk denemede aday kararının ne anlama geldiğini ve Undo/iptal yolunun bulunup bulunmadığını ölç. |
| Fiziksel Android tarayıcısı | Galaxy Tab S9 FE+ (SM-X610), Android 16, Chrome ve USB. 753 × 1063 CSS px görünümde sentetik fotoğraf, filtre odağı, dokunma kaydırması, Enter ile aday işaretleme, Undo, aday çıkarma ve onay iptalinden sonra odak doğrulandı. Chrome erişilebilirlik ağacı kalıcı status rolünü gösterdi. | **PASS** | Fiziksel tarayıcı koşusu otomasyonla tamamlandı. |
| Android TalkBack ve sesli duyuru | Kullanıcının tercihiyle TalkBack kapalı kaldı. | **NOT RUN** | Sesli duyuru sonucu açık. Chrome ağacı kontrolü ayrı bir kanıttır. |
| Native güvenli alan ve sistem yazı ölçeği | Tarayıcı koşusu mevcut tablet görünümünde yapıldı. | **NOT RUN** | Native uygulama ve sistem yazı ölçeği ayrı cihaz kabulünde. |
| iOS VoiceOver ve onay penceresi | iPhone çalışması #8 ve #21 kapsamındadır. Mac/Xcode ve signing ön kontrolü bekliyor. | **NOT RUN** | Native uygulama geldiğinde iOS cihazında doğrula. |
| Flutter üretim arayüzü ve testleri | Bu değişiklik tasarım prototipi ve belgeleri kapsıyor. | **NOT RUN** | Uygulama karşılaştırması UX-09 sonrasındaki UI görevinde. |

## Bulgular ve düzeltmeler

| Öncelik | Bulgu ve kanıt | Değişiklik | Son durum |
|---|---|---|---|
| Yüksek | UX-06’da filtre değiştirilince odak `body` öğesine düştü. Uygulama onayından dönünce tetikleyen düğme yerine ekran başlığı odaklandı. Önce/sonra tarayıcı kontrolüyle görüldü. | Kararlı focus key ile filtre alanı ve onay/iptal tetikleyicisi geri yüklenir. Son aday çıkarıldığında başlığa geçilir. | Prototipte düzeltildi, yeniden kontrol **PASS**. |
| Yüksek | UX-06 sürümünde ekran yenilenirken durum bölgesi yeniden oluşturuluyordu. Sabit duyuru bölgesi bulunmadığı tarayıcıda görüldü. | Karar, iptal ve Undo için ekran dışında sabit polite status bölgesi. | DOM testi **PASS**, gerçek sesli duyuru açık. |
| Orta | Tasarım sahibi önceki görüşmede aday düğmesinin anlamını sordu. Bu, kullanım testi tamamlandığı anlamına gelmez. | **Silme adayı yap** adı ve fotoğrafın galeride kaldığını söyleyen yardımcı metin. İngilizce metin, görsel taslak ve metin envanteri güncellendi. | Taslak düzeltildi. Katılımcıda yeniden değerlendirme açık. |

[W3C · Odak sırası](https://www.w3.org/WAI/WCAG22/Understanding/focus-order.html) · [W3C · Durum mesajları](https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html) · [W3C · Reflow](https://www.w3.org/WAI/WCAG22/Understanding/reflow.html)

## Ardışık üç aday · Fiziksel Android tekrar testi

- **Önceki davranış:** Galaxy Tab S9 FE+ üzerinde USB ve Chrome ile ilk iki sola kaydırma iki aday kaydetti. Üçüncü örnek favoriydi. Sola kaydırınca aday sayısı iki kaldı ve sistem isteği oluşmadı.
- **Düzeltme:** Üç uygun sentetik kayıt başa alındı. Kısıtlı erişim örneğinde de üçü seçili. Kayıt numarası fotoğraf başlığında ve aday listesinde görünüyor. Korunan fotoğrafta Tut veya sağa kaydır ile devam etme metni eklendi.
- **PASS:** Aynı tablette tam ve kısıtlı erişimde üç ardışık dokunma kaydırması üç benzersiz aday kaydetti. Dördüncü favori ve sonraki favori durumu bilinmeyen öğe aday yapılmadı. Aday inceleme ekranında 1, 2 ve 3 göründü. Yeni sistem isteği sayısı 0.

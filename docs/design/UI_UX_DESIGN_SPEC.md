# Gallery Cleaner · UI/UX tasarım spesifikasyonu

| Alan | Değer |
|---|---|
| Durum | Approved · tasarım sahibi/teknik reviewer onayı; cihaz kabulü ayrı |
| Sürüm ve tarih | 0.8 · 9 Aralık 2026 · çöp kutusu sözleşmesi netleştirmesi |
| Kaynak sürüm | `0b8f6de` · ENG-08 ve UX paketinin main entegrasyonu; ENG-09 PR #53 ayrı incelemede |
| PM | @cerentolunay |
| Tasarım sahibi | Özgür (@ozgurdagli) · kullanıcının beyanı |
| Tech Lead reviewer | Özgür (@ozgurdagli) · kullanıcının açık ataması |
| Tasarım referansı | [UX-06 tıklanabilir prototip](prototype/index.html), [UX-05 ekran önizlemesi](high-fidelity/index.html#swp), [Wireframe export](wireframes/index.html) ve [akış envanteri](flows.md) |
| İlgili işler | [UX-01 #38](https://github.com/cerentolunay/gallery-cleaner/issues/38), [UX-02 #39](https://github.com/cerentolunay/gallery-cleaner/issues/39), [UX-03 #40](https://github.com/cerentolunay/gallery-cleaner/issues/40), [UX-04 #41](https://github.com/cerentolunay/gallery-cleaner/issues/41), [UX-05 #42](https://github.com/cerentolunay/gallery-cleaner/issues/42), [UX-06 #43](https://github.com/cerentolunay/gallery-cleaner/issues/43), [UX-07 #44](https://github.com/cerentolunay/gallery-cleaner/issues/44) |

## 1. Ürün yönü

**Hedef kullanıcı hipotezi.** Biriken ekran görüntüleri ve benzer kareleri kısa oturumlarda gözden geçirmek isteyen, fotoğraflarını cihazda tutmayı tercih eden kullanıcılar. İkincil hipotez, sınırlı galeri erişimiyle veya kaydırma yerine düğme ve ekran okuyucu kullanarak çalışmak isteyenler. Bu segmentler ve ihtiyaçlar kullanıcı görüşmesiyle doğrulanmadı.

**Temel ihtiyaç ve değer.** Hangi fotoğrafı tutacağına hızlı karar vermek, yarıda kalırsa devam etmek ve sistem işlemi öncesinde aday listesini güvenle düzenlemek. Aday işareti geri alınabilir. Kalıcı silme yedeği ve otomatik yeniden deneme kapsam dışı.

| Yön | Güçlü taraf | Ödünleşim | Durum |
|---|---|---|---|
| A · Sakin ve fotoğraf odaklı | Büyük tek fotoğraf, görünür Tut/Aday düğmeleri, ayrı inceleme ve onay | Tek tek karar verildiğinde yoğun galeri daha yavaş taranabilir | **Onaylanan yön.** Öncelik karar güveni ve okunabilirlik |
| B · Yoğun liste ve özet | Daha çok öğe aynı anda görülebilir | Küçük önizlemeler ayrıntıyı azaltır. Seçim ile işlem arasındaki sınır daha az görünür | Ana karar ekranı için önerilmedi. Liste düzeni review içinde değerlendirildi |

Öncelikli senaryolar, albüm/tarih ile kısa oturum, yanlış aday kararını geri alma, aday listesini iptal etme ve kesilen oturuma erişim kontrolüyle dönme. AI, video, hesap, backend, bulut, reklam, abonelik ve oyunlaştırma MVP 1 kapsamı dışında. [Ürün gereksinimleri](../PRODUCT_REQUIREMENTS.md)

| Ölçülebilir tasarım hedefi | Ölçüm planı | Durum |
|---|---|---|
| Adayı gerçek işlem sanan katılımcı 0; haber verilmeden native işlem yolu 0 | 2–3 kişiyle sentetik senaryo ve akış incelemesi | Kullanıcı testi NOT RUN |
| Katılımcıların tümü yardım almadan Undo, aday çıkarma ve iptali bulur | Aynı prototip oturumu, başarı ve hata notu | NOT RUN |
| 320 CSS px eşdeğeri dar ekranda uzun TR/EN metinleriyle yatay taşma 0 | Tarayıcı wireframe kontrolü; cihaz kabulü ayrı | [Doğrulama](#11-prototip-ve-doğrulama) |

### Kullanıcının netleştirdiği ürün kararı · 8 Aralık 2026

Kullanıcı sade ve kolay kullanılabilir arayüz istedi; fotoğrafların galeri erişim izni alındıktan sonra kullanıcının cihazından okunacağını netleştirdi. UX-09 → UI-01 → UI-02 → UI-03, ardından özellik bazlı ENG ve son UI-04 sırasını kabul etti. Bu beyan ürün hedefini ve çalışma sırasını doğrular; tüm 0.7 token/metin/eşiklerin incelendiği veya adı belirtilmiş Tech Lead onayı verildiği anlamına gelmez.

- Ana sayfada temizlemeye giriş tek belirgin ana eylemdir; ikincil ayarlar ve geçmiş akışı gölgelememelidir.
- Karar ekranının odağı fotoğraftır; Tut, Silme adayı yap ve Geri al yolları anlaşılır metinlerle görünürdür. Yardım metni aday kararının fotoğrafı henüz silmediğini açıklar.
- İzin ekranı önce amacı kısa açıklar. Açılışta yalnız mevcut izin kontrol edilir; sistem izni kullanıcı galeri erişimi eylemine dokununca istenir. Ret durumunda sürekli yeniden popup açılmaz.
- Tam izin erişilebilir galeri fotoğraflarını, limited izin yalnız kullanıcının seçtiği fotoğrafları getirir. İzin verilmediyse kişisel medya sorgulanmaz; tekrar deneme/ayarlar yolu mevcut izin durumuna göre gösterilir.
- İzin kaldırıldığında veya seçim değiştiğinde eski fotoğraflar/thumbnail'lar gizlenir ve erişim yeniden doğrulanır. Ürün ekranlarında örnek fotoğraf, teknik probe bilgisi veya sahte sayaç gerçek veri olarak gösterilmez.
- Sadelik; geri alma, aday inceleme, açık uygulama onayı ve platform yetkilendirmesi adımlarını kaldırmaz. Renklerin yanında görünür metin ve erişilebilir eylem etiketleri kullanılır.

Bunlar UI-01/UI-02/UI-03 incelemesinde kullanılacak kabul sınırlarıdır. Üretim Flutter UI kodu UX-09 gerçek inceleme/onay kapısından sonra başlar. Gerçek cihaz doğrulaması ayrıca kaydedilir.

## 2. Referans analizi

Google Photos, Files by Google, Apple Photos ve Android erişilebilirlik belgeleri incelendi. Gözlem, tasarım çıkarımı ve araştırma sınırları [referans tablosunda](references.md).

## 3. Bilgi mimarisi

[Akış envanteri](flows.md#ekran-ve-yol-envanteri) dokuz ana ekranı, modal ayrımını, giriş/çıkışı ve geri davranışını tanımlar. Yol adları geçici tasarım referansıdır.

## 4. Kullanıcı akışları

[Navigasyon, karar ve güvenli işlem akışları](flows.md) ilk açılış, filtre, kaydırma, Undo, review, iptal, recovery ve oturuma dönüşü kapsar. [FR/NFR izlenebilirliği](flows.md#gereksinim-izlenebilirliği) doğrulama planını gösterir.

## 5. Ekran spesifikasyonları

| Screen ID | Ekran | Düşük doğruluklu frame |
|---|---|---|
| ONB | Onboarding | [ONB](wireframes/index.html#onb) |
| PER | İzin | [PER](wireframes/index.html#per) |
| HOM | Ana sayfa | [HOM](wireframes/index.html#hom) |
| FIL | Albüm ve tarih | [FIL](wireframes/index.html#fil) |
| SWP | Fotoğraf kararı | [SWP](wireframes/index.html#swp) |
| REV | Aday inceleme | [REV](wireframes/index.html#rev) |
| RES | Sonuç | [RES](wireframes/index.html#res) |
| HIS | Geçmiş | [HIS](wireframes/index.html#his) |
| SET | Ayarlar | [SET](wireframes/index.html#set) |

Yüksek doğruluklu ekranlar ve focus sıraları [ekran spesifikasyonunda](screens.md). [TR/EN anahtarları](copy.md) ARB aktarım taslağıdır. [Yerleşim alternatifleri](wireframes/index.html#alternatives) wireframe kararlarını gösterir.

## 6. Görsel kimlik ve token’lar

**Taslak karar sahibi** Özgür (@ozgurdagli). **Durum** 0.7 sürümü kullanıcı tarafından onaylandı; cihaz kabulü ayrı. Çalışma adı **Gallery Cleaner**. A yönünü temel alan açık/koyu öneride fotoğraf odak noktasıdır. Sıcak nötr yüzeyler ve tek ana eylem rengi, fotoğraflar ile işlem durumunu ayırmayı kolaylaştırır. Tema varsayılanı Sistem, Açık ve Koyu tercihi kullanılabilir.

| Semantik roller | Açık | Koyu | Kullanım |
|---|---|---|---|
| primary / onPrimary | #24553C / #FFFFFF | #AFE5C6 / #152B1E | Ana eylem |
| primaryPressed | #173F2C | #93CEAC | Basılı ana eylem, onPrimary ile |
| surface / onSurface | #FFFFFF / #19211B | #1D231E / #F0F3EB | Kart ve içerik |
| background / surfaceAlt | #F7F6F2 / #EFEEE8 | #141815 / #262E28 | Sayfa ve ikincil yüzey |
| muted / outline / focus | #49534A / #646B64 / #24553C | #BCC6BB / #99A79B / #AFE5C6 | İkincil metin, sınır ve odak |
| keep / onKeep | #DDEDE3 / #16442D | #19362A / #B5E7C5 | Tut |
| candidate / onCandidate | #F7E7C3 / #573600 | #443314 / #FFE0A0 | Aday olarak işaretle |
| error / onError | #FBE1DC / #701C16 | #4A2422 / #FFD9D2 | Hata |
| warning / onWarning | #FFF1CA / #4E3604 | #413315 / #FFE7AA | Kısıtlı erişim ve doğrulanamayan sonuç |
| disabled / onDisabled | #E8E9E4 / #505950 | #303833 / #BBC5BB | Pasif kontrol |

| Tipografi rolü | Boyut / satır yüksekliği | Ağırlık |
|---|---|---:|
| Başlık | 28 / 34 | 700 |
| Bölüm başlığı | 22 / 28 | 600 |
| Gövde | 16 / 24 | 400 |
| Eylem | 16 / 22 | 600 |
| Yardımcı | 14 / 20 | 400 |
| İkincil ayrıntı | 12 / 16 | 400 |

Android ve iOS sistem yazı tipleri kullanılır. Platform varsayılanının lisansı kapsamında sistemden çağrılır, yazı tipi dosyası dağıtımı yoktur. Önerilen ikon seti **Material Symbols Outlined**, Apache 2.0. Üretim dışa aktarımı gerekiyorsa 24 birimlik SVG ve lisans bildirimi UX-08’de kaydedilir. Taslak export ikon/font varlığı içermez; fotoğraf alanı özgün CSS temsili. [İkon lisansı](https://developers.google.com/fonts/docs/material_symbols#licensing)

| Ölçü grubu | Değer | Kullanım |
|---|---|---|
| Spacing | 4, 8, 12, 16, 20, 24, 32, 40 | Ekran iç kenarı 16, içerik aralığı 16, eylemler arası 8 |
| Radius | Kontrol 12, kart 16, dialog/sheet 24 | Fotoğraf oranı korunur |
| Elevation | Düz 0, kart 1, overlay 8 | İpucu olarak çerçeve de kullanılır |
| İkon boyutu | Satır 20, eylem 24, boş durum 32 | Etiketli eylem alanından bağımsız |
| Odak | 2 genişlik, 2 dış boşluk | Renk ve görünür çerçeve |
| Dokunma hedefi | Android 48 dp, iOS 44 pt. Ortak min. 48 mantıksal birim | Genişlik ve yükseklik. Metin uzadığında alan büyür |
| Hareket | Snap-back 160 ms, karar 180 ms, overlay 200 ms, ease-out. Reduced motion 0 ms | Geçiş metni hareket tercihiyle kaybolmaz |

[JSON export](tokens/theme.json) · [Kontrast ölçümü](tokens/contrast.md) · [Android dokunma hedefi](https://developer.android.com/guide/topics/ui/accessibility/views/apps-views) · [Apple dokunma hedefi](https://developer.apple.com/design/tips/)

## 7. Bileşen kütüphanesi

| ID / varyant | Normal / basılı | Pasif / yükleniyor | Odak / hata |
|---|---|---|---|
| BTN · Birincil, ikincil, Tut, Aday | Metin her zaman görünür. Basılı birincil `primaryPressed`, diğerleri yüzey/çizgi vurgusu | Engelli nedeni yakındaki açıklamada. Yüklenirken etiket korunur veya işlem durumu yazılır, tekrar basılamaz | Dış odak halkası. İşlem hatası yakın mesajda |
| CRD · Oturum, aday satırı | Eylem etiketli, basılı yüzey belirgin | Erişilemeyen öğe etkileşimsiz. Yüklenirken yerleşim korunur | Etkileşimli eylem odak alır. Kaynak yoksa açıklama ve güvenli çıkış |
| PHO · Fotoğraf, placeholder | Öğe fotoğrafı veya açıklamalı yer tutucu. Yakınlaştırma ayrı kontrol | Beklerken aynı alan ve yüklenme metni. Erişilemeyen öğe aday yapılamaz | Yalnız fotoğraf kontrolü odak alır. Hata metni ve Önizlemeyi yeniden yükle/Atla |
| MSG · Bilgi, koruma, hata, UNKNOWN | Etikette durum ve gerekirse tek sonraki eylem | Pasif durum yalnız eylem için. Yüklenme PRG ile | Odak mesaj eylemine gider. Hata metinle tanımlanır ve durum duyurulur |
| PRG · Belirli, belirsiz | Belirlide ilerleme sayısı, belirsizde durum metni. Göstergeye basma yok | İşlem sürerken tekrar eylemi engellenir | Salt gösterge odak sırasına girmez. Hata durumunda MSG gösterilir |
| OVL · Uygulama dialogu, filtre sheet | Başlık, kapsam, birincil eylem ve Vazgeç | Uygun aday yoksa onay pasif. Sistem isteği sırasında ikinci gönderim yok | Odak modal içinde kalır ve kapanınca tetikleyiciye döner. Hata görünür metinle açıklanır |
| FLT · Albüm, tarih | Kalıcı alan etiketi ve seçili değer. Basılı/etkin seçeneğin görünümü ayrı | Yüklenirken alan kilitli. Uygulanamaz filtrede neden görünür | Etiket ve hata ilişkilendirilir. Odak alan çerçevesiyle görünür |

[Bileşen frame’leri ve TR/EN örnekleri](components/index.html). Native onay penceresi OS tarafından sunulur.

## 8. Kaydırma ve etkileşim

| Konu | Taslak davranış |
|---|---|
| Fotoğraf fit ve zoom | Varsayılan contain. Fotoğrafı kesmeden kart alanına sığdır. Yakınlaştırma ayrı görünümde. Yakınlaştırma açıkken karar hareketi devre dışı. |
| Karar | Sağa Tut, sola Aday. Tut ve Aday olarak işaretle düğmeleri aynı karar yolunu kullanır. Durum metinle duyurulur. |
| Mesafe ve hız | Kartın %25 yatay mesafesi veya aynı yönde en az %10 mesafe + 800 mantıksal px/s hız. Yatay hareket baskın olmalı. Karar bırakışta uygulanır. Eşikler sentetik cihaz oturumunda ayarlanacak. |
| Snap-back | Eşik altında 160 ms ease-out, karar kaydı yok. Kabul edilen kart geçişi 180 ms. |
| Undo | İnceleme öncesinde son geçerli karar için görünür. Önceki öğeyi ve ilerlemeyi geri getirir. Onay sonrası işletim sistemi sonucunu geri almaz. |
| Haptics / reduced motion | Cihaz ve kullanıcı tercihi izin verirse başarılı karar kaydında bir hafif geri bildirim. Reduced motion ile konum geçişi/snap-back 0 ms, metin ve durum duyurusu kalır. |
| Hızlı tekrar | Karar kaydı veya geçiş sürerken yeni swipe ve buton eylemi bekler. Yerel kayıt hatasında aynı kart görünür ve karar verilmiş sayılmaz. |
| Review / güvenli çıkış | Adayı çıkar, tümünü iptal et veya uygun adayları ayrı uygulama onayına götür. Açık onay sonrası sistem yetkilendirmesi gerekir. UNKNOWN için otomatik retry ve kalıcı silme alternatifi yok. |
| Duraklatma / devam | Kayıtlı kararlar ve sıradaki fotoğraf saklanır. Devam öncesi erişim yeniden doğrulanır. |

Bu eşikler [ADR-005](../adr/005.md) ve [teknik tasarımdaki](../TECHNICAL_DESIGN.md) %25 başlangıç önerisiyle uyumlu taslak değerlerdir. [Akış](flows.md#karar-ve-sistem-işlemi)

[Etkileşim prototipi](prototype/index.html) kaydırma, iptal, Undo ve oturum durumlarını sentetik verilerde canlandırır. [Deneme yolları](prototype/README.md)

## 9. Kritik durumlar

Tüm yüksek doğruluklu durum ve güvenli çıkış referansları [kritik durumlar tablosunda](screens.md#kritik-durumlar-ve-çıkışlar).

| Durum | Frame ve çıkış |
|---|---|
| Reddedilmiş, kısıtlı veya iptal edilmiş izin | [PER-DENIED](wireframes/index.html#per-denied), [PER-LIMITED](wireframes/index.html#per-limited), [PER-RESTRICTED](wireframes/index.html#per-restricted), [PER-REVOKED](wireframes/index.html#per-revoked) |
| Yükleniyor, boş galeri veya boş filtre | [HOM-LOADING](wireframes/index.html#hom-loading), [HOM-EMPTY](wireframes/index.html#hom-empty), [FIL-EMPTY](wireframes/index.html#fil-empty) |
| Thumbnail hatası, kaldırılmış fotoğraf veya çevrim dışı iCloud | [SWP-IMAGE](wireframes/index.html#swp-image), [SWP-MISSING](wireframes/index.html#swp-missing), [SWP-CLOUD](wireframes/index.html#swp-cloud) |
| Yarım oturum ve kayıt hatası | [HOM-RESUME](wireframes/index.html#hom-resume), [SWP-DB](wireframes/index.html#swp-db) |
| Aday yok, favori veya favori durumu bilinmiyor | [REV-EMPTY](wireframes/index.html#rev-empty), [SWP-FAVORITE](wireframes/index.html#swp-favorite), [SWP-NO-FAVORITE](wireframes/index.html#swp-no-favorite) |
| Açık onay, sistem isteği ve işlem sürüyor | [REV-CONFIRM](wireframes/index.html#rev-confirm), [OS-AUTH](wireframes/index.html#os-auth), [RES-BUSY](wireframes/index.html#res-busy) |
| Sistem iptali, hata, kısmi sonuç, UNKNOWN ve recovery | [RES-CANCELLED](wireframes/index.html#res-cancelled), [RES-FAILED](wireframes/index.html#res-failed), [RES-PARTIAL](wireframes/index.html#res-partial), [RES-UNKNOWN](wireframes/index.html#res-unknown), [RES-RECOVERY](wireframes/index.html#res-recovery) |

## 10. Erişilebilirlik ve yerelleştirme

Aday kararı **Silme adayı yap** metniyle ve fotoğrafın galeride kaldığını açıklayan yardımcı metinle sunulur. Filtre seçimi odağı korur. Onay veya iptal panelinden dönünce tetikleyici yeniden odaklanır. Karar, iptal ve Undo kalıcı durum bölgesiyle duyurulur. [Metin envanteri](copy.md)

320/768 CSS px, %100/%200 yazı ve iki tema/dil koşulunda taşma, dokunma alanı ve metin kontrastı tarayıcıda kontrol edildi. Simüle safe area ve reduced motion sonuçları [UX-07 doğrulama kaydında](validation.md). TalkBack, VoiceOver ve katılımcılı test bekliyor.

## 11. Prototip ve doğrulama

[Tıklanabilir prototip](prototype/index.html) · [Statik alternatif](high-fidelity/index.html#swp) · [Akış haritası](prototype/README.md) · [UX-07 doğrulama kaydı](validation.md). Önce/sonra regresyon kontrolü ve açık cihaz adımları kayda işlendi.

## 12. Geliştirici teslimi

[Geliştirici teslimi](handoff.md) tema, route, metin ve widget eşlemesini içerir. [Asset kaydı](assets.md) görselleri ve istemleri listeler. [İnceleme kaydı](review.md) onay kapısını tanımlar.

## 13. Kararlar ve açık sorular

| Karar | Sorumlu | Gerekçe | Durum |
|---|---|---|---|
| Tasarım sahibi ve teknik reviewer | PM / Özgür (@ozgurdagli) | Kullanıcı iki rolü üstlendi; bağımsız ikinci insan incelemesi yapılmış sayılmaz | Kullanıcının açık atamasıyla @ozgurdagli |
| Sade ve kolay kullanım; izinle cihaz galerisinden fotoğraf okuma | Özgür (@ozgurdagli) · kullanıcı beyanı | Kullanıcının 8 Aralık 2026 mesajı; sıralama ve ürün hedefi açıkça netleştirildi | Ürün hedefi ve 0.7 tasarım kullanıcıca onaylandı |
| A ana ürün yönü ve wireframe alternatifleri | Özgür (@ozgurdagli) | Fotoğraf görünürlüğü, geri dönüş ve güvenli onay adımlarını öne çıkarır | 0.7 onaylandı; uygulama/cihaz kabulü ayrı |
| Favori durumu bilinmeyen öğede aday eylemini engelleme | Özgür (@ozgurdagli) ve Tech Lead @ozgurdagli | Belirsiz koruma durumunda öğe sistem isteğine girmez | 0.7 onaylandı; uygulama/cihaz kabulü ayrı |
| Açık/koyu token değerleri, bileşenler ve kaydırma eşikleri | Özgür (@ozgurdagli) | Fotoğraf odağı, okunabilirlik ve kazara karar riskini azaltmak | 0.7 onaylandı; uygulama/cihaz kabulü ayrı |
| Yüksek doğruluklu ekranlar ve TR/EN metinler | Özgür (@ozgurdagli) | UX-04 token değerleri ve güvenli karar akışı | 0.7 onaylandı; uygulama/cihaz kabulü ayrı |
| UI onayı ve cihaz testlerinin kapsamı | Özgür (@ozgurdagli) · teknik reviewer | Wireframe kontrolü cihaz doğrulaması olarak kullanılamaz | Açık cihaz kontrolleri UI-04 ve ilgili ENG işlerine teslim edildi |

## 14. İnceleme ve onay

Approved 0.7. Tasarım sahibi ve teknik reviewer Özgür (@ozgurdagli), 8 Aralık 2026 tarihinde sohbet üzerinden kendisini reviewer olarak atayıp onay verdi. Tasarım onayı bu kayıt ana dala birleştiğinde UI-01 kapısını açar; yapılmamış cihaz/erişilebilirlik testlerini PASS saymaz. [İnceleme paketi](review.md).


## 0.8 netleştirmesi · 9 Aralık 2026

Kullanıcı, fotoğrafların kalıcı silinmesini değil kendi galerisinin sistem çöp kutusuna taşınmasını istediğini açıkça belirtti. [Çöp kutusu sözleşmesi](trash-policy.md) bu davranışı bağlayıcı olarak tanımlar. 0.7 görsel token/yerleşim kararları korunur; 0.8 uygulama işlem sınırı ve TR/EN terimlerini netleştirir. Tasarım onayı native platform/cihaz kabulü yerine geçmez.

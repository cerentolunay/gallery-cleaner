# Gallery Cleaner · UI/UX tasarım spesifikasyonu

| Alan | Değer |
|---|---|
| Sürüm / tarih | 1.0 · 15 Aralık 2026 |
| Güncel yön | **Swiss Modern × Everyday Blue** |
| Ürün sahibi / PM | @cerentolunay |
| Kapsam onayı | Kullanıcının paylaştığı tam uygulama redesign brief'i ve referans görsel |
| Uygulama başlangıcı | `e516017` · mevcut mimari ve veri korunur |
| Kabul sınırı | Tasarım talebi uygulama kapsamını onaylar; marka uygunluğu, mağaza yayını ve yapılmamış cihaz testleri için onay değildir |

Bu sürüm güncel Flutter arayüzünün görsel yönüdür. 0.7 tasarım onayı (8 Aralık 2026, tasarım sahibi/teknik reviewer @ozgurdagli) ve 0.8 çöp kutusu netleştirmesi (9 Aralık 2026) tarihsel kayıtlardır. Eski yeşil paletli [wireframe](wireframes/index.html), [HTML ekranlar](high-fidelity/index.html) ve [prototip](prototype/index.html) güncel uygulamanın ekran görüntüsü değildir. [Çöp kutusu sözleşmesinin](trash-policy.md) güvenlik sınırları korunur.

## Ürün amacı ve teknik sınırlar

Kullanıcı erişebildiği fotoğrafları kısa oturumlarda inceler; sağa kaydırarak saklar, sola kaydırarak yalnız aday kaydeder. Geri al, aday listesi, ayrı uygulama onayı ve işletim sistemi yetkilendirmesi güvenli akışın parçasıdır. Fotoğraflar cihazda kalır. Hesap, backend, AI, reklam, abonelik ve oyunlaştırma redesign kapsamı değildir.

Flutter/Dart, Riverpod, GoRouter, Drift/SQLite, feature-first pragmatic Clean Architecture/MVVM ve custom swipe engine korunur. UI doğrudan DB veya native API çağırmaz. Şema, oturumlar, recovery journal ve native taşıma protokolü görsel değişiklik gerekçesiyle yeniden yazılmaz. Ürün adı ve package identifier değişmez.

## Görsel yön

Referansın fotoğraf odaklı yapısı; sakin mavi eylemler, açık nötr arka planlar, koyu okunaklı tipografi, az gölge ve ölçülü radius ile uygulanır. Gerçek Flutter bileşenleri kullanılır; referans kolajı veya telefon çerçevesi arka plan yapılmaz.

- Splash'ta merkezi marka ve altta doğa fotoğrafı; onboarding'de çerçeveli fotoğraf kartları.
- Home'da tek başlangıç eylemi, gerçek galeri özeti, hızlı albüm/tarih ve varsa devam/son işlem.
- Seçimde segmentler ve albüm satırları; swipe'ta kırpılmayan fotoğraf ve etiketli üç karar eylemi.
- Review'da uyarlanabilir üç sütun; sonuçta gerçek durum ve düz metrik grupları.
- Geçmişte kronolojik satırlar; ayarlarda yerleşik uygulama hissi veren gruplu listeler.

Her bilginin gerçek veri karşılığı olmalıdır. Tanımlanmamış arşiv/başarı yüzdesi, sahte sayaç, uydurma alan kazanımı veya çalışmayan kontrol eklenmez. Favoriler hızlı seçimi mevcut filtre portunda desteklenmediğinden gösterilmez; favori koruması sürer.

## Bilgi mimarisi ve ekran kabulü

12 ürün görünümü vardır: Splash, üç sayfalı onboarding, izin, ana sayfa, seçim, swipe, aday inceleme, sonuç, geçmiş, ayarlar, erişilemeyen oturum ve bulunamayan sayfa. Boş/hata/yükleniyor görünümleri bunların durumlarıdır.

Ana Sayfa/Geçmiş/Ayarlar, `StatefulShellRoute.indexedStack` içindeki üç sekmedir. Giriş, seçim, swipe, review, sonuç ve hata yolları kabuğun dışındadır. Sekme değişimi kendi başına session veya sistem işlemi başlatmaz. [Navigasyon sözleşmesi](NAVIGATION.md) · [Akışlar](flows.md)

| Görünüm | Davranış ve görsel kabul |
|---|---|
| Splash | Marka, slogan, yerel doğa fotoğrafı ve gerçek başlangıç durumu. Yapay bekleme yok. |
| Onboarding | Düzenleme, sağ/sol kararlar, cihazda kalma ve çift onay için üç sayfa. Atla ve son sayfa aynı kalıcı tamamlama yolunu kullanır; izin istemez. |
| İzin | Fotoğraf/kilit, amaç ve gizlilik. Tam, limited, denied, restricted, desteklenmeyen ve kaldırılan erişim ayrılır. İstek yalnız kullanıcı eylemiyle; Şimdi değil Ayarlar'a güvenli çıkış. |
| Ana sayfa | Toplam yalnız gerçek aggregate albümün metadata sayısından; örtüşen albümler toplanmaz. Sayı yoksa uydurulmaz. Yeni, varsa devam ve gerçek son sonuç yolları ayrıdır. |
| Seçim | Tümü/Albüm/Tarih; gerçek adet ve sınırlı cover. Albüm+tarih birleşebilir; Tümü ikisini sıfırlar. Albüm seçmeden bütün galeri sessizce uygulanmaz. Önizleme/sayfalama korunur. |
| Swipe | `contain` fotoğraf, gerçek ilerleme ve varsa tarih/boyut. Adaya ekle/Geri al/Sakla aynı güvenli karar yollarını kullanır. Üst kapat güvenli duraklatır; üst inceleme review'a götürür. |
| Review | Uyarlanabilir lazy üç sütun; sayım, seçim işareti, tek aday çıkarma, salt okunur ayrıntı, tümünü iptal ve ayrı onay. Sıfır/uygun olmayan adayla işlem yok. |
| Sonuç | Doğrulanmış başarı, iptal, hata, kısmi ve UNKNOWN ayrıdır. Karar ve native sonuç sayıları ayrı. Bilinen boyut potansiyeldir; anlık boş alan garantisi değildir. |
| Geçmiş | Kalıcı metadata üzerinden kronolojik/sayfalı liste ve salt okunur sonuç. Fotoğraf taşımayan port için thumbnail uydurulmaz. Aktif oturuma devam Home'da kalır. |
| Ayarlar | Açık/Koyu/Sistem ve TR/EN/Sistem bottom sheet. Kaydetme/hata/retry korunur. Erişim, uygulama verileri, gizlilik, hakkında ve lisanslar gerçek davranışlara bağlıdır. |
| Oturum erişilemiyor | Hassas ID/native hata yazmadan açıklama ve güvenli ana sayfa. |
| Sayfa bulunamadı | Ortak ikonlu durum ve güvenli ana sayfa. |

Dosya/durum/görsel haritası: [screens.md](screens.md).

## Design system ve varlıklar

Tek kaynak [tokens/theme.json](tokens/theme.json); Dart çıktısı `lib/app/design_tokens.g.dart`, uygulama teması `lib/app/theme.dart`. Paralel token dosyası yoktur. Açık/koyu roller, Inter, spacing/radius/odak/hareket [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md), kontrast [tokens/contrast.md](tokens/contrast.md) içinde tutulur.

`GalleryAction`, `GalleryNotice`, `GalleryLoadingIndicator`, `GalleryStateView`, `GalleryPhotoPreview`, `GalleryProgress`, `GalleryConfirmation`, marka kompozisyonu ve feature thumbnail/swipe/review/history widget'ları yeniden kullanılır. Kullanılmayan abstraction eklenmez.

Dekoratif fotoğraflar mevcut yerel sentetik varlıklardır; kişisel galeri veya runtime ağ indirmesi yoktur. Dört yapraklı kodla çizilmiş sembol geçicidir; ticari marka uygunluğu ayrıca incelenir. Inter 4.1 yerel OFL 1.1 dosyalarıyla dağıtılır. [Asset kaydı](assets.md)

## Etkileşim ve güvenlik

- Sağa/Sakla bir yerel karar; sola/Adaya ekle bir yerel aday kaydıdır. Hiçbiri native taşıma değildir.
- Decode, erişim revizyonu, favori/uygunluk, kayıt ve geçiş kilitleri korunur. Hızlı tekrar çift karar oluşturamaz.
- Undo son uygun kararı geri getirir; işletim sistemi sonucunu geri alma gibi sunulmaz.
- Fotoğraf varsayılan `contain`; ayrıntı/zoom karar eyleminden ayrıdır.
- Ayrı uygulama onayı ve platform yetkilendirmesi olmadan taşıma yoktur. UI mevcut ürün/platform kabul kapısını açmaz.
- Kalıcı silme, çöp kutusu boşaltma veya fallback yoktur. UNKNOWN yeniden gönderilmez; yalnız mevcut işlem salt okunur doğrulanabilir.
- İzin kaybı eski thumbnail ve kararları geçersiz kılar. Açılış/ayarlardan dönüş otomatik izin popup'ı açmaz.
- İçerik, fotoğraf kimliği ve yolu loglanmaz; testlerde sentetik fixture kullanılır.

Custom swipe eşikleri korunur; yeni motor/threshold ayarı yoktur. [ADR-005](../adr/005.md) · [Teknik tasarım](../TECHNICAL_DESIGN.md)

## Responsive, erişilebilirlik ve kabul

SafeArea, kaydırılabilir içerik ve max-width; dar ekran/büyük yazı için kullanılır. Ortak dokunma hedefi en az 48 mantıksal birimdir. Görünür etiket, semantik başlık/durum ve odak vardır; karar yalnız renk değildir. TR/EN ARB kullanılır; Inter'in `ÇĞİÖŞÜçğıöşü` cmap kapsamı doğrulanmıştır. Sistem yazı ölçeği kapatılmaz. Reduced motion, durum bilgisini koruyarak animasyonu sıfırlar.

Başlangıç 854 Flutter testi geçti. Nihai komut ve sonuçlar [test-evidence.md](../test-evidence.md), teslim ve sınırlar [redesign raporunda](UI_REDESIGN_REPORT.md). Golden/widget kontrolü TalkBack, VoiceOver, iOS geri hareketi veya düşük RAM cihaz kabulü yerine geçmez. Çalıştırılmayan NOT RUN, erişilemeyen platform BLOCKED'dır.

Ayrı feature dalında çalışılır; kullanıcı verisi veya bekleyen native kayıtlar temizlenmez. Brief kapsamında yerel commit hazırlanır. Remote push/main merge, signing ve mağaza yükleme ayrıca açık yetki gerektirir.

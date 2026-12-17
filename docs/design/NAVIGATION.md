# Gallery Cleaner · Navigasyon sözleşmesi

17 Aralık 2026 · [Router](../../lib/app/router.dart) · [Route sabitleri](../../lib/app/navigation/app_routes.dart) · [Akışlar](flows.md)

## Route envanteri

| Yol | Görünüm | Sekme | Erişim / durum |
|---|---|---|---|
| `/launch` | Splash / başlangıç hatası | Yok | Kayıtlar ve mevcut izin okunur |
| `/welcome` | Üç sayfalı onboarding | Yok | İlk kullanım; çözülmemiş işlem önceliği korunur |
| `/permission` | İzin | Yok | Gerçek erişim durumu |
| `/permission?manage=1` | İzin yönetimi | Yok | Tam izin varken de Ayarlar üzerinden açıkça yönetilebilir |
| `/home` | Ana Sayfa | Var | Geçerli okuma erişimi |
| `/history` | Geçmiş | Var | Salt okunur metadata; fotoğraf izni gerekmez |
| `/settings` | Ayarlar | Var | Fotoğraf izni gerekmez |
| `/filter` | Tümü ile seçim | Yok | Okuma erişimi ve unresolved işlem kilidi |
| `/filter?tab=album` | Albüm segmenti | Yok | Home Albümler kısayolu |
| `/filter?tab=date` | Tarih segmenti | Yok | Home Tarih kısayolu |
| `/session/:id` | Swipe | Yok | Repository admission, erişim ve mevcut durum |
| `/session/:id/review` | Review | Yok | Aynı admission; uygun review durumu |
| `/session/:id/result` | Salt okunur sonuç/recovery | Yok | Geçerli sonuç; fotoğraf erişimi olmadan metadata |
| `/session-unavailable` | Erişilemeyen oturum | Yok | Eksik/geçersiz ID veya yükleme hatası |
| Eşleşmeyen yol | Bulunamadı | Yok | Hassas ayrıntı olmadan ana sayfa |

Query varyantları yeni sayfa değildir; toplam 12 ürün görünümü vardır. Dialog/bottom sheet, fotoğraf ayrıntısı ve işletim sistemi katmanları ayrıca sayfa sayılmaz.

## Sekmeler

`StatefulShellRoute.indexedStack`, Ana Sayfa/Geçmiş/Ayarlar için ayrı branch navigator tutar. `GalleryTabShell`, `goBranch(index)` ile geçer; seçili sekmeye yeniden basmak branch'i sıfırlamaz. Sekme değişimi mevcut ekran state'ini gereksiz yok etmez.

Gezinme ekranın üstündedir: ana ekran için ev simgesi, Geçmiş ve Ayarlar. Dar ekran veya büyük yazıda üç hedef de erişilebilir açıklaması olan simgelere dönüşür. Ana ekranda ayrıca “Ana Sayfa” başlığı tekrarlanmaz. Alt sekme çubuğu yoktur.

Filter/swipe/review/sonuç kök navigator üzerindedir; üst gezinme bu akışlarda görünmez. Filter Home'dan `push` ile açılır. Home/Geçmiş/Ayarlar çıkışları `go` ile ilgili branch'i seçer.

## Başlangıç ve izin

1. Kayıt yüklenene kadar Launch; hata varsa retry.
2. Çözülmemiş native işlem varsa yeni işlemden önce salt okunur sonuç/recovery.
3. İlk kullanım tamamlanmadıysa Welcome; Atla ve Başlayalım aynı kalıcı tamamlama.
4. Erişim kontrolü sonrası tam/limited Home'a, erişim yoksa Permission'a.
5. Home/Filter/Swipe/Review korunur. Şimdi değil Ayarlar'a çıkar; korunan yolun izin kapısını kaldırmaz.

Launch ve izin değişimleri aynı GoRouter instance'ını günceller. Redirect içinde session başlatma/devam ettirme veya native işlem yoktur. Startup deep link niyeti uygun erişim/durumda korunur; eski asenkron admission yeni route'u geri ezemez.

## Admission ve geri

Admission yalnız session metadata yükler. Geçersiz ID güvenli unavailable görünümüne gider. Review durumundaki session swipe'a zorlanmaz. Executing/completed/partial/recovery-required sonuç yoluna yönlenir. Result'a aktif session ile girilirse mevcut güvenli destination kullanılır.

| Çıkış | Davranış |
|---|---|
| Filter geri | Home; yeni session/native işlem yok |
| Swipe kapat / fotoğrafı aşağı kaydır / Android geri | Aktif/duraklatılmış session güvenle pause; kayıt başarısızsa sessiz çıkış yok. Aşağı kaydırma yeni karar yazmaz; yatay kaydırma kararları korunur |
| Swipe → “Bitir ve gözden geçir” | Mevcut application geçişi; native taşıma yok. Aday incelemesine kalan fotoğraflar bitmeden girilebilir |
| Review geri | Controller sonucu ve cursor'a göre güvenli swipe/Home; işlem/recovery durumunda Result. Route değişimi adayları silmez |
| Review “Kaydet ve çık” | Home; REVIEW durumu, cursor ve adaylar korunur. Bu eylem toplu iptal değildir |
| Review toplu iptal | Ayrı onay sonrası yerel aday güncellemesi; native işlem yok |
| Uygulama dialogu geri/vazgeç | Review; sıfır native istek |
| Result geri / Ana Sayfa | Home; sonuç salt okunur |
| Geçmiş/Ayarlar Android geri | Mevcut PopScope Home callback'i; sekmeler push stack gibi çoğalmaz |
| Native pencere geri | Sisteme aittir; iptal/UNKNOWN başarıya çevrilmez |

İzin revizyonu değişmişse veya unresolved işlem editing'i kilitliyorsa çıkış eski erişimle yeni işlem başlatmaz. Session-to-session geçişte önceki admission pause tamamlanana kadar korunur.

Widget back kontrolü iOS edge-back cihaz kabulü değildir. Xcode/cihaz yokken iOS gesture PASS sayılmaz. [Test kaydı](../test-evidence.md)

## İnceleme ve onay

Ürünün taşıma kapısı kapalıyken aday ekranı kısa bir kullanılabilirlik açıklaması ve “Kaydet ve çık” gösterir. Çalışmayan taşıma düğmesi veya aynı başlıkla tekrar açılan çıkmaz bir onay penceresi gösterilmez. Kapı açılmaz; adayları düzenleme ve sonradan devam etme korunur.

Taşıma açık olan doğrulama ortamında akış: aday ızgarası → “Çöp kutusuna taşınsın mı?” uygulama onayı → sistem onayı. Grup iptali ve eşzamanlanan cihaz etkisi onayda görünür; kalıcı silmeme, boyut ve saklama ayrıntıları “Bilmen gerekenler” altında açılır. İzin, favori koruması, erişilemeyen görsel ve UNKNOWN kilitleri sürer. [Bu düzenlemenin kapsamı](UX_FLOW_SIMPLIFICATION.md)

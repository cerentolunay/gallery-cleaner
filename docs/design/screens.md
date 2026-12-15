# Gallery Cleaner · Uygulanan ekranlar

15 Aralık 2026 · Swiss Modern × Everyday Blue · [Spesifikasyon](UI_UX_DESIGN_SPEC.md) · [Navigasyon](NAVIGATION.md)

Bu envanter Flutter ürününü anlatır. Eski [HTML ekranlar](high-fidelity/index.html) ve [prototip](prototype/index.html) 0.x arşividir; güncel kanıt değildir. Sistem izin/onay pencerelerini işletim sistemi çizer.

## Ekran envanteri

| ID | Yol / görünüm | İçerik ve eylem | Uygulama |
|---|---|---|---|
| SPL | `/launch` | Marka/slogan/kıyı fotoğrafı, gerçek başlangıç veya retry; yapay bekleme yok | [GallerySplashView](../../lib/shared/widgets/gallery_brand.dart), [AppRouteScreen](../../lib/app/presentation/app_route_screen.dart) |
| ONB | `/welcome` | Üç sayfa, fotoğraf kompozisyonu, sayfa göstergesi, Atla/Devam/Başlayalım; izin istemez | [Onboarding](../../lib/app/presentation/onboarding_screen.dart) |
| PER | `/permission` | Fotoğraf/kilit, amaç/gizlilik, gerçek duruma göre istek/yönet/ayarlar/yenile/Şimdi değil | [Permission](../../lib/app/presentation/permission_screen.dart) |
| HOM | `/home` · sekme | Gerçek arşiv adedi, başlangıç, Albümler/Tarih, varsa devam/son sonuç | [Home](../../lib/features/home/presentation/home_screen.dart) |
| FIL | `/filter` | Tümü/Albüm/Tarih, gerçek albüm adet/cover, tarih ve sayfalı önizleme | [Filter](../../lib/features/gallery/presentation/filter_screen.dart) |
| SWP | `/session/:id` | Kırpılmayan koyu sahne, ilerleme/tarih/boyut, altta Aday/Geri al/Sakla, üstte kapat/incele | [Swipe](../../lib/features/cleaning/presentation/swipe_screen.dart) |
| REV | `/session/:id/review` | Uyarlanabilir lazy üç sütun, sayım/işaret/çıkarma/zoom/toplu iptal/ayrı onay | [Review](../../lib/features/cleaning/presentation/review_screen.dart) |
| RES | `/session/:id/result` | Gerçek durum/karar/native count, potansiyel boyut, salt okunur bilgi, Home/Geçmiş | [Result](../../lib/features/cleaning/presentation/result_screen.dart) |
| HIS | `/history` · sekme | Kronolojik metadata, tarih/işlenen adet/durum, paging, sonuç ve kilitli geçmiş temizliği | [History](../../lib/features/cleaning/presentation/history_screen.dart) |
| SET | `/settings` · sekme | Gruplu tercih/erişim/bilgi, tema/dil sheet, veri/gizlilik/hakkında dialogu, lisans | [Settings](../../lib/features/settings/presentation/settings_screen.dart) |
| UNA | `/session-unavailable` | Hassas ID/native hata olmadan erişilemiyor ve güvenli Home | [AppRouteScreen](../../lib/app/presentation/app_route_screen.dart) |
| 404 | Eşleşmeyen yol | Ortak ikonlu bulunamadı ve Home | [AppRouteScreen](../../lib/app/presentation/app_route_screen.dart) |

## Referansa uyarlama

Home yüzde halkası ve favoriler hızlı seçimi gösterilmez: tanımlı arşiv yüzdesi/favori portu yoktur. Gerçek aggregate count kullanılır; örtüşen albüm sayıları toplanmaz. Bilinmeyen adet uydurulmaz.

Geçmiş metadata portu kullanıcı fotoğrafı sunmadığından satır başında durum ikonu vardır. Aktif oturum Home'dan sürer; terminal geçmişe sahte devam eklenmez. Sonuçtaki boyut potansiyeldir; referanstaki kesin kazanım metni kopyalanmaz.

Swipe fotoğraf odağını `contain` ile korur. Üç karar altta, inceleme üsttedir. Teknik probe'lar ürün navigasyonuna eklenmez.

Telefondaki İngilizce review incelemesinde uzun eylem etiketlerinin dar sütunlarda gereksiz satır kırdığı görüldü. Yalnız `ReviewPhotoTile` eylem padding'i yatay 4 / dikey 8 dp yapıldı; en az 48×48 dp dokunma hedefi korundu. TR ve EN review golden'ları bu düzeni ayrı gösterir. Teknik girişlerin altısı `GalleryDiagnosticApp` üzerinden aynı açık/koyu tema, yerelleştirme ve font lisansını kullanır; ürün route'larına bağlanmaz.

## Kritik durumlar ve çıkışlar

| Durum | Sunum | Güvenli çıkış / recovery |
|---|---|---|
| İstenmemiş / denied | PER, neden ve uygun eylem | Kullanıcı isteği/ayarlar; Şimdi değil → Ayarlar |
| Limited | PER ve kapsam metni | Desteklenen seçili erişim yönetimi; yalnız erişilebilir medya |
| Restricted / desteklenmeyen | Ayrı metin, uygun kontroller | Kullanılamayan istek açıkmış gibi sunulmaz |
| Sonradan izin kaybı | Korunan route → PER, eski görseller gizli | Erişim tekrar doğrulanmadan thumbnail/karar yok |
| Boş galeri / filtre | Yetki geçerliyken boş sonuç | Filtre değiştir/yenile; denied ile karıştırılmaz |
| Galeri okuma hatası | İkon/metin/retry | Yalnız okuma; session/native işlem başlamaz |
| Fotoğraf kayıp / thumbnail hatası | Fotoğraf alanında neden ve uygun retry/atla | Decode/scope doğrulanmadan aday yok |
| Favori / favori bilgisi belirsiz | Koruma metni, aday kapalı | Korunan öğe native isteğe girmez |
| Kayıt / animasyon | İlerleme ve karar/Undo kilitleri | İkinci kayıt yok; hata başarı göstermez |
| Aday yok | REV boş, onay kapalı | Swipe veya güvenli Home |
| Uygulama onayı | Ayrı kapsam dialogu | Geri/vazgeç sıfır native istek |
| Sistem onayı | OS katmanı | İptal ayrı sonuç; uygulama onayı OS onayı değildir |
| Busy / recovery | TrashRecoveryPanel ve düzenleme kilitleri | Mevcut durum salt okunur sorgulanır |
| UNKNOWN / partial / iptal / hata | RES/HIS ayrı ikon/metin/count | UNKNOWN yeniden gönderilmez; kalıcı silme yok |
| Geçmiş boş / hata | GalleryStateView | Uygun tekrar okuma; clear kilitleri korunur |
| Tercih hatası | Ayarlarda hata/retry, kayıt süresince kilit | Hatalı kayıt başarı sayılmaz |
| Genel hata / bulunamadı / oturum yok | GalleryStateView | Hassas ayrıntı olmadan güvenli Home |

`GalleryStateView`, `GalleryNotice`, `GalleryLoadingIndicator` ortak durum dilidir. Fotoğrafa özgü decode/scope/recovery mevcut feature bileşenlerinde kalır.

## Görsel kanıt haritası

Bunlar sentetik fixture'lı Flutter golden dosyalarıdır; telefon/iOS ekran görüntüsü değildir. Komut, karşılaştırma ve görsel inceleme [test-evidence.md](../test-evidence.md) içinde kaydedilir.

| Görünüm | Golden | Test |
|---|---|---|
| Splash | [Açık](../../test/app/goldens/entry/splash_light.png), [Koyu](../../test/app/goldens/entry/splash_dark.png) | [swiss_entry_golden_test](../../test/app/swiss_entry_golden_test.dart) |
| Onboarding | [1 açık](../../test/app/goldens/entry/onboarding_1_light.png), [1 koyu](../../test/app/goldens/entry/onboarding_1_dark.png), [2 açık](../../test/app/goldens/entry/onboarding_2_light.png), [3 açık](../../test/app/goldens/entry/onboarding_3_light.png) | [swiss_entry_golden_test](../../test/app/swiss_entry_golden_test.dart) |
| İzin | [Denied açık](../../test/app/goldens/entry/permission_denied_light.png), [Denied koyu](../../test/app/goldens/entry/permission_denied_dark.png), [Limited açık](../../test/app/goldens/entry/permission_limited_light.png) | [swiss_entry_golden_test](../../test/app/swiss_entry_golden_test.dart) |
| Home | [Açık](../../test/features/home/goldens/home-light.png), [Koyu](../../test/features/home/goldens/home-dark.png) | [home_redesign_golden_test](../../test/features/home/home_redesign_golden_test.dart) |
| Albüm | [Açık](../../test/features/gallery/goldens/filter-album-light.png), [Koyu](../../test/features/gallery/goldens/filter-album-dark.png) | [filter_redesign_golden_test](../../test/features/gallery/filter_redesign_golden_test.dart) |
| Swipe | [Koyu sahne](../../test/features/cleaning/goldens/swiss_swipe_dark.png) | [swiss_cleaning_golden_test](../../test/features/cleaning/swiss_cleaning_golden_test.dart) |
| Review | [TR açık](../../test/features/cleaning/goldens/swiss_review_light.png), [EN açık](../../test/features/cleaning/goldens/swiss_review_light_en.png) | [swiss_cleaning_golden_test](../../test/features/cleaning/swiss_cleaning_golden_test.dart) |
| Sonuç | [Açık](../../test/features/cleaning/goldens/result_light.png), [Koyu](../../test/features/cleaning/goldens/result_dark.png) | [session_results_screen_test](../../test/features/cleaning/session_results_screen_test.dart) |
| Geçmiş | [Açık dolu](../../test/features/cleaning/goldens/history_light.png) | [session_results_screen_test](../../test/features/cleaning/session_results_screen_test.dart) |
| Ayarlar | [Açık](../../test/features/settings/goldens/settings_light.png), [Koyu](../../test/features/settings/goldens/settings_dark.png) | [settings_screen_test](../../test/features/settings/settings_screen_test.dart) |
| Ortak boş | [Açık](../../test/app/goldens/entry/empty_light.png), [Koyu](../../test/app/goldens/entry/empty_dark.png) | [swiss_entry_golden_test](../../test/app/swiss_entry_golden_test.dart) |
| Ortak hata | [Açık](../../test/app/goldens/entry/error_light.png), [Koyu](../../test/app/goldens/entry/error_dark.png) | [swiss_entry_golden_test](../../test/app/swiss_entry_golden_test.dart) |

Giriş ve ortak durum goldens: [entry dizini](../../test/app/goldens/entry), [swiss_entry_golden_test.dart](../../test/app/swiss_entry_golden_test.dart). Splash/onboarding/permission/boş/hata varyantları burada ayrı tutulur. Actual APK/emulator/telefon kanıtı [rapor](UI_REDESIGN_REPORT.md) ve test kaydındadır. PNG varlığı tek başına PASS değildir.

Harita toplam 25 golden PNG içerir. Ayrı telefon önizlemesi `.uipreview` test kimliğiyle kuruldu ve önizleme APK'sının Download kopyası doğrulandı. Bu test varyantı tracked ürün kimliğini değiştirmez; mevcut ürün uygulamasının altı özel dosyası önce/sonra koruma kontrolünde eşleşti.

## Platform sınırı

iOS/Xcode, VoiceOver, farklı iPhone güvenli alanları ve native onay macOS/cihaz olmadan PASS sayılmaz. TalkBack, düşük RAM ve gerçek büyük galeri ölçümü ayrıca izlenir. [Güvenlik sözleşmesi](trash-policy.md)

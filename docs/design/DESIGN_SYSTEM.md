# Gallery Cleaner · Design system

15 Aralık 2026 · v1.0 · Swiss Modern × Everyday Blue

## Kaynak ve üretim

Tek kaynak [tokens/theme.json](tokens/theme.json). `tools/generate_design_tokens.dart`, [design_tokens.g.dart](../../lib/app/design_tokens.g.dart) üretir; [GalleryTheme](../../lib/app/theme.dart) bunu `ThemeData`, `ColorScheme` ve semantik `GalleryPalette` ThemeExtension'a aktarır. Ekranlarda ikinci bir palet veya paralel JSON yoktur.

Token değişince mevcut generator ve kontrol komutları çalıştırılır; üretilmiş Dart ayrı kaynak gibi elle düzenlenmez. Ölçümler [contrast.md](tokens/contrast.md) içindedir.

Marka geometrisinin tek kaynağı `GalleryBrandGlyph` içindeki dört fotoğraf yaprağıdır.
Flutter `GalleryBrandMark` aynı vektörü çizer; `tools/generate_brand_assets.dart`
Android/iOS simgelerini, native açılış işaretlerini ve renk kaynaklarını bu geometri
ve tokenlardan üretir. Telefon simgesinde sabit Everyday Blue zemin üzerinde beyaz
ve açık mavi kullanılır; platformun yuvarlatma maskesi çizime gömülmez.
[Varlıklar ve yeniden üretim](assets.md#logo-ve-native-simge-üretimi).

## Renk rolleri

| Rol | Açık | Koyu | Amaç |
|---|---|---|---|
| background | `#F7F8FA` | `#171B20` | Sayfa zemini |
| surface | `#FFFFFF` | `#222830` | Ana yüzey |
| surfaceAlt | `#E8EDF3` | `#2C343E` | İkincil yüzey |
| primary / onPrimary | `#42658C` / `#FFFFFF` | `#91B3D8` / `#171B20` | Ana eylem |
| primaryPressed | `#304D6D` | `#B9CBDF` | Basılı ana eylem |
| primaryContainer | `#E1EAF4` | `#30465C` | İkon/vurgu zemini |
| onSurface / muted | `#242B35` / `#5E6B7D` | `#F1F4F8` / `#ADB8C5` | Ana/ikincil metin |
| border / outline | `#DCE3EB` / `#7E8DA0` | `#39434F` / `#738498` | Ayırıcı / kontrol sınırı |
| focus | `#304D6D` | `#B9CBDF` | Görünür odak |
| keep / onKeep | `#DCEDE3` / `#285D3B` | `#1F3C2D` / `#82C6A1` | Sakla ve doğrulanmış olumlu durum |
| candidate / onCandidate | `#F5E1DF` / `#913E37` | `#472A28` / `#E28C86` | Aday eylemi; native onay değildir |
| warning / onWarning | `#FFF1D6` / `#76521D` | `#3D311D` / `#EAC789` | Limited / UNKNOWN |
| error / onError | `#F5E1DF` / `#913E37` | `#472A28` / `#E28C86` | Hata |
| disabled / onDisabled | `#E8EDF3` / `#5E6B7D` | `#2C343E` / `#ADB8C5` | Pasif kontrol |
| photoBackdrop / photoForeground | `#10151D` / `#FFFFFF` | Aynı | Fotoğraf sahnesi |

Tüm roller/alpha değerleri JSON'dadır. `border` dekoratif ayırıcıdır; etkileşimli kontrol ayrıca `outline`, metin, seçili gösterge ve odak kullanır. Referans başlangıcındaki `#647184`, surfaceAlt üzerinde metin kontrastı için `#5E6B7D` yapıldı. 32 metin/kontrol çiftinin ölçümü kanıt dosyasındadır. Durumlar yalnız renk değildir.

## Tipografi ve dil

Inter 4.1 Regular 400, SemiBold 600, Bold 700 yerel TTF olarak paketlenir. Runtime font indirmesi veya yeni font paketi yoktur. OFL 1.1 kaydı [assets.md](assets.md#inter-41); Hakkında → Lisanslar'da görünür.

| Rol | Boyut / satır yüksekliği | Ağırlık |
|---|---|---:|
| Başlık | 28 / 34 | 700 |
| Bölüm | 22 / 28 | 600 |
| Gövde | 16 / 24 | 400 |
| Eylem | 16 / 22 | 600 |
| Yardımcı | 14 / 20 | 400 |
| Ayrıntı | 12 / 16 | 400 |

TR/EN kanonik metinler `lib/l10n/app_tr.arb` ve `app_en.arb`; localization Dart dosyaları üretilir. `copy.md` eski prototip envanteridir. Tarih/sayı/boyut mevcut locale'a göre sunulur. Sistem yazı ölçeği kapatılmaz; uzun metinler kırılır/kaydırılır.

## Ölçü ve hareket

| Grup | Değer / uygulama |
|---|---|
| Spacing | 4, 8, 12, 16, 20, 24, 32, 40, 48 dp |
| Yerleşim | Ana inset/gap 20 dp, kontrol aralığı 8 dp; geniş ekranda max-width |
| Radius | Kontrol 12, kart 16, dialog/sheet 24 dp; karar/durum için uygun yerde daire |
| Elevation | Düz/kart 0, overlay 8; her içerik ayrı kart değildir |
| İkon | Satır 20, eylem 24, ortak boş durum 32 dp; illüstrasyonlar ayrı dekoratif ölçü |
| Dokunma | Ortak en az 48 mantıksal birim; yazı büyüyünce alan da büyür |
| Odak | 2 dp çerçeve, 2 dp dış boşluk |
| Hareket | Snap-back 160, karar 180, overlay 200 ms; ease-out |
| Reduced motion | Süre 0 ms; metin/ikon/durum duyurusu korunur |

Custom engine'in %25 mesafe veya aynı yönde en az %10 + 800 mantıksal px/s hızlı hareket eşikleri değişmez. Haptics mevcut başarılı karar sözleşmesini kullanır.

## Ortak bileşenler

| Bileşen | Sorumluluk |
|---|---|
| `GalleryAction` | Ana/ikincil/keep/candidate etiket, busy/pasif neden; kendi başına feature işlemi başlatmaz |
| `GalleryNotice` | Bilgi/koruma/uyarı/hata/UNKNOWN ikon+metin; gerektiğinde live region |
| `GalleryLoadingIndicator` | Etiketli yükleme; reduced motion'da sabit gösterge |
| `GalleryStateView` | İkon, başlık, açıklama, varsa recovery; IO caller'a aittir |
| `GalleryPhotoPreview` | Yerel byte, loading/erişilemiyor; contain |
| `GalleryProgress` | Gerçek index/total ve semantik ilerleme |
| `GalleryConfirmation` | Ayrı uygulama onayı; native yetkilendirme değildir |
| `GalleryBrandMark`, `GalleryPhotoComposition` | Ortak vektör marka ve yerel sentetik onboarding fotoğrafları |
| `GalleryTabShell` | Üç branch ve korunmuş ekran durumu |
| `GalleryDiagnosticApp` | Altı isteğe bağlı teknik girişte aynı tema/l10n/font lisansı; platform işi başlatmaz, ürün navigasyonuna eklenmez |
| Feature widget'ları | Cache'li thumbnail, albüm satırı, `SwipeActionButton`, `ReviewPhotoTile`, `SessionHistoryTile` |

Seçim/review lazy öğeler kullanır; thumbnail cache ve scope korunur. Görünür albüm cover'ı sınırlı tek öğelik sorgudan gelir. Dekoratif decode boyutu sınırlıdır; UI için kişisel orijinal fotoğrafın gereksiz tam decode'u eklenmez.

Review sütunlarındaki uzun EN etiketleri için yerel eylem padding'i yatay 4 / dikey 8 dp'dir; `minimumSize` ortak 48×48 dp hedefini korur. Bu değişiklik merkezi bütün düğmelerin padding'ini daraltmaz. TR/EN review golden karşılaştırmaları ve odaklı 24 test bu sunum düzeltmesini kapsar.

## Tema ve kabul sınırı

Açık/Koyu/Sistem tercihi mevcut controller ile kalıcıdır; sistem değişikliği yalnız Sistem seçiliyken görünümü etkiler. Kaydetme hatası başarı sayılmaz. Fotoğraf sahnesi iki temada da kontrollü koyu alandır.

Golden'lar gerçek Inter ve Material icon fontuyla sentetik fixture gösterir. Golden PASS; ekran okuyucu, native izin veya iOS kabulü değildir. Gerçek sonuç [test-evidence.md](../test-evidence.md), ekranlar [screens.md](screens.md).

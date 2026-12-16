# Tasarım asset kaydı

## Güncel Flutter paketi · 15 Aralık 2026

Swiss Modern × Everyday Blue redesign, aşağıdaki mevcut yerel varlıkları yeniden kullanır. Kullanıcının referans kolajı veya telefon çerçeveleri uygulamaya gömülmez. Kişisel fotoğraf asset olarak kaydedilmez; uygulama açılırken dekoratif fotoğraf/font indirilmez.

| Varlık | Dosya / kaynak | Boyut | Runtime kullanım |
|---|---|---|---|
| Sentetik kıyı | [coast.png](high-fidelity/coast.png) | 1448×1086 · 3.718.648 byte | Splash ve onboarding; `GalleryBrandAssets.coast` |
| Sentetik patika | [cove-g.png](prototype/photos/cove-g.png) | 1448×1086 · 2.985.174 byte | Onboarding kart kompozisyonu; `GalleryBrandAssets.trail` |
| Dört fotoğraf yaprağı | [gallery_brand_glyph.dart](../../lib/shared/branding/gallery_brand_glyph.dart) içindeki `GalleryBrandGlyph` | 56×56 ortak vektör geometrisi | `GalleryBrandMark`, native açılış ve uygulama simgelerinin kaynağı |
| Şeffaf marka işareti | [gallery-cleaner-mark.svg](../../assets/brand/gallery-cleaner-mark.svg), [gallery-cleaner-mark.png](../../assets/brand/gallery-cleaner-mark.png) | SVG; 512×512 şeffaf PNG | Tasarım ve dışa aktarma; Flutter aynı geometriden doğrudan çizer |
| Mavi zeminli uygulama simgesi | [app-icon.svg](../../assets/brand/app-icon.svg), [app-icon.png](../../assets/brand/app-icon.png) | SVG; 1024×1024 opak RGB PNG | Native simge boyutlarının ortak dışa aktarma tasarımı |
| Material ikonları | Mevcut Flutter SDK Material Icons | SDK ile paketlenen icon font | Arayüz ikonları; yeni ikon paketi yok |

Kıyı önceki UX-05 çalışması için 7 Aralık 2026'da, patika 8 Aralık 2026 tasarım paketi içinde yerleşik ImageGen ile üretildi. Bunlar geçici sentetik ürün görselleridir; üçüncü taraf stok fotoğraf lisansı veya kullanıcı medyası değillerdir. Nihai ticari asset/marka uygunluğu ayrıca incelenir. Marka sembolünün referansa benzemesi marka hakkı veya tescil uygunluğu kanıtı değildir.

Mevcut sentetik kıyı ve patika PNG'leri değiştirilmeden kullanılır. Decode hedefi `ResizeImage`/`cacheWidth` ile sınırlanır (kompozisyonda 640, splash'ta 960 piksel); bu kaynakların yeniden sıkıştırıldığı iddia edilmez. Golden testlerindeki kıyı, gerçek galeri içeriyormuş gibi sunulmaz. Marka ve native simge PNG'leri aşağıdaki ortak vektör kaynağından yeniden üretilir.

### Logo ve native simge üretimi

Logo ve uygulama ambleminin kaynağı bu depoda yazılan `GalleryBrandGlyph` vektör kodudur; ImageGen ile üretilmiş raster bir logo kullanılmaz. [generate_brand_assets.dart](../../tools/generate_brand_assets.dart), Flutter Canvas ile bu geometriden SVG, PNG ve Android vector drawable dosyalarını üretir. Renkler mevcut tasarım tokenlarından alınır; ek paket bağımlılığı yoktur.

Repo kökünde, projenin sabitlenmiş Flutter SDK'sıyla tüm marka dışa aktarmalarını yenile:

```powershell
flutter test --no-pub tools/generate_brand_assets.dart --dart-define=WRITE_BRAND_ASSETS=true
```

Dosyaları değiştirmeden kaynakla uyumunu denetle:

```powershell
flutter test --no-pub tools/generate_brand_assets.dart
```

Denetim modu metin ve deterministik PNG çıktısını karşılaştırır; PNG boyutlarını ve opak simgelerde RGB biçimini doğrular. Android'de legacy launcher PNG'leri, API 26+ adaptive foreground/background, API 33+ monochrome ve açık/koyu native açılış işareti aynı kaynaktan gelir. Adaptive şekil merkezdeki 66dp güvenli daire içinde kalır. Platform yuvarlatma maskesi görsele gömülmez.

iOS AppIcon kataloğundaki 19 kayıt için 15 benzersiz kare, alpha kanalı içermeyen RGB PNG üretilir. Native açılış işareti 1×/2×/3× açık ve koyu varyantlarıyla, tema uyumlu `LaunchBackground` üzerinde kullanılır. Windows ortamında dosya/metaveri doğrulaması yapılabilir; **iOS derleme ve runtime doğrulaması BLOCKED**: macOS/Xcode erişimi gerekir.

### Inter 4.1

Üç değiştirilmemiş static TTF, [Inter 4.1 resmi release arşivindeki](https://github.com/rsms/inter/releases/tag/v4.1) `extras/ttf/` dizininden alınmıştır. Ağ indirmesi geliştirme sırasında yapılır; çalışma anında font servisine ihtiyaç yoktur.

| Dosya | Ağırlık | Byte |
|---|---:|---:|
| [Inter-Regular.ttf](../../assets/fonts/Inter-Regular.ttf) | 400 | 411.640 |
| [Inter-SemiBold.ttf](../../assets/fonts/Inter-SemiBold.ttf) | 600 | 419.744 |
| [Inter-Bold.ttf](../../assets/fonts/Inter-Bold.ttf) | 700 | 420.428 |

Lisans: **SIL Open Font License 1.1**, Copyright © 2016 The Inter Project Authors. Arşivdeki lisans [OFL-Inter.txt](../../assets/fonts/OFL-Inter.txt) olarak aynen dağıtılır ve uygulamanın lisans kayıtlarına eklenir. Fontun kendi başına satılması yasaktır; uygulamayla dağıtım lisans koşulları ve bildirim korunarak yapılır. Bu kayıt bir marka uygunluğu görüşü değildir.

FontTools cmap kontrolünde her üç dosya için `ÇĞİÖŞÜçğıöşü` karakterlerinin tamamı bulundu. Bu kontrol Türkçe glyph kapsamıdır; gerçek cihazdaki tüm metin/ekran okuyucu senaryolarının tamamlandığı anlamına gelmez. Font boyutu/style kaynakları [design system](DESIGN_SYSTEM.md#tipografi-ve-dil) içinde; dosyalar `pubspec.yaml` ile offline paketlenir. Golden test harness'i Inter ve MaterialIcons fontlarını açıkça yükler.

## Tarihsel prototip varlıkları

8 Aralık 2026. Yedi farklı sentetik görsel. Yerleşik ImageGen kullanıldı. Yerel PNG export, kişisel galeri kullanılmadı. Prototip dosyaları bu tasarım paketiyle birlikte taşınır.

| Kayıt | Dosya | Açıklama |
|---|---|---|
| cove-a | [coast.png](high-fidelity/coast.png) | Koy, önceki UX-05 üretimi |
| cove-b | [cove-b.png](prototype/photos/cove-b.png) | Kırmızı kupa |
| cove-g | [cove-g.png](prototype/photos/cove-g.png) | Patika |
| cove-c | [cove-c.png](prototype/photos/cove-c.png) | Uyuyan kedi, favori örneği |
| cove-d | [cove-d.png](prototype/photos/cove-d.png) | Bisiklet, favori durumu bilinmeyen örnek |
| cove-e | [cove-e.png](prototype/photos/cove-e.png) | Limonlar |
| cove-f | [cove-f.png](prototype/photos/cove-f.png) | Sonbahar bankı |

## Üretim istemleri

### cove-a

7 Aralık 2026 · önceki UX-05 kıyı üretimi.

Use case: photorealistic-natural. Asset type: synthetic sample photo for a Turkish mobile photo gallery design, not user media. Generate one full-bleed landscape photograph, 4:3 or similar, of a quiet rocky Aegean inlet and deep teal water, a wind-shaped pine branch high on the right and pale stone on the left, photographed on an ordinary phone during soft autumn morning light. Natural tonal range, subtle realistic textures, no symmetry or heavy processing. Composition visibly reads across thumbnail and large preview. No people, animals, buildings, logos, text, borders, watermarks, interface or collage.

### cove-b

Use case: photorealistic-natural. Create one standalone realistic 4:3 landscape phone snapshot for a synthetic test gallery, depicting a red ceramic mug on a wooden breakfast table beside a rainy kitchen window, with soft overcast daylight and a dark blue cloth. Natural colors and recognizable original details, everyday photography, simple composition legible as a thumbnail. Single image, no interface, no text, no watermarks, no logos, no identifiable people.

### cove-g

Use case: photorealistic-natural. Create one standalone realistic 4:3 landscape phone snapshot for a synthetic test gallery, depicting a sunlit footpath winding through tall grass towards blue-green hills, muted summer colors and a few scattered trees. Natural colors and recognizable original details, everyday photography, simple composition legible as a thumbnail. Single image, no interface, no text, no watermarks, no logos, no identifiable people.

### cove-c

Use case: photorealistic-natural. Create one standalone realistic 4:3 landscape phone snapshot for a synthetic test gallery, depicting a small orange tabby cat curled up asleep on an olive cushion next to a window, cozy soft morning light. Natural colors and recognizable original details, everyday photography, simple composition legible as a thumbnail. Single image, no interface, no text, no watermarks, no logos, no identifiable people.

### cove-d

Use case: photorealistic-natural. Create one standalone realistic 4:3 landscape phone snapshot for a synthetic test gallery, depicting a weathered white bicycle leaning against a warm terracotta plaster wall with quiet afternoon shadows. Natural colors and recognizable original details, everyday photography, simple composition legible as a thumbnail. Single image, no interface, no text, no watermarks, no logos, no identifiable people.

### cove-e

Use case: photorealistic-natural. Create one standalone realistic 4:3 landscape phone snapshot for a synthetic test gallery, depicting a cluster of lemons and fresh green leaves in a glazed blue bowl on cream linen, viewed from above in daylight. Natural colors and recognizable original details, everyday photography, simple composition legible as a thumbnail. Single image, no interface, no text, no watermarks, no logos, no identifiable people.

### cove-f

Use case: photorealistic-natural. Create one standalone realistic 4:3 landscape phone snapshot for a synthetic test gallery, depicting an empty city park bench beneath golden autumn leaves on an overcast day, quiet and natural. Natural colors and recognizable original details, everyday photography, simple composition legible as a thumbnail. Single image, no interface, no text, no watermarks, no logos, no identifiable people.

Kıyı istemi yukarıdaki cove-a kaydında korunur. Görseller tasarım fixture’ı olarak tutulur. Harici görsel lisansı eklenmedi.

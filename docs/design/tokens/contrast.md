# UX-04 · Kontrast ölçümü

7 Aralık 2026 · [Token verisi](theme.json) · [Spesifikasyon](../UI_UX_DESIGN_SPEC.md)

WCAG 2.2 sRGB göreli parlaklık formülüyle opak HEX çiftleri hesaplandı. Normal metin için hedef 4.5:1, odak ve kontrol sınırları için taslak hedef 3:1. Scrim metin zemini olarak kullanılmaz.

| Metin / zemin | Açık | Koyu |
|---|---:|---:|
| `onSurface / background` | 15.23:1 | 15.99:1 |
| `onSurface / surface` | 16.47:1 | 14.28:1 |
| `onSurface / surfaceAlt` | 14.17:1 | 12.45:1 |
| `muted / surface` | 8.02:1 | 9.10:1 |
| `muted / surfaceAlt` | 6.90:1 | 7.94:1 |
| `onPrimary / primary` | 8.61:1 | 10.63:1 |
| `onPrimary / primaryPressed` | 11.77:1 | 8.35:1 |
| `onKeep / keep` | 9.11:1 | 9.49:1 |
| `onCandidate / candidate` | 8.88:1 | 9.50:1 |
| `onError / error` | 9.06:1 | 10.28:1 |
| `onWarning / warning` | 10.08:1 | 10.10:1 |
| `onDisabled / disabled` | 5.96:1 | 6.79:1 |

| Kontrol / zemin | Açık | Koyu |
|---|---:|---:|
| `focus / surface` | 8.61:1 | 11.32:1 |
| `focus / background` | 7.96:1 | 12.68:1 |
| `outline / surface` | 5.48:1 | 6.37:1 |
| `outline / background` | 5.07:1 | 7.13:1 |

Sonuç **PASS**. 24 metin ve 8 kontrol karşılaştırması hedefi karşıladı. Bunlar token düzeyinde ölçümlerdir. Fotoğraf üstüne yazı konmaz. Native ekran görüntüsü, gerçek cihaz, ekran okuyucu ve sistem büyütme kabulü UX-07’de ölçülecek.

[W3C normal metin kontrastı](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) · [W3C metin dışı kontrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)

## 0.3 · Beyaz ve turuncu taslak · 14 Aralık 2026

Yukarıdaki ölçümler 0.2 paletine aittir. Kullanıcı tasarım geri bildiriminden
sonra Android önizlemesi için hazırlanan 0.3 paletinde aynı çiftler yeniden
ölçüldü. 24 metin ve 8 kontrol ölçümü belirtilen eşikleri geçti.

| Rol / zemin | Açık | Koyu |
|---|---:|---:|
| `onSurface / background` | 15,48:1 | 16,13:1 |
| `onSurface / surface` | 15,94:1 | 14,79:1 |
| `onSurface / surfaceAlt` | 14,28:1 | 12,62:1 |
| `muted / surface` | 7,21:1 | 9,92:1 |
| `muted / surfaceAlt` | 6,46:1 | 8,46:1 |
| `onPrimary / primary` | 6,32:1 | 8,98:1 |
| `onPrimary / primaryPressed` | 8,65:1 | 6,90:1 |
| `onKeep / keep` | 9,11:1 | 9,49:1 |
| `onCandidate / candidate` | 8,88:1 | 9,50:1 |
| `onError / error` | 9,06:1 | 10,28:1 |
| `onWarning / warning` | 10,08:1 | 10,10:1 |
| `onDisabled / disabled` | 6,10:1 | 7,57:1 |
| `focus / surface` | 6,32:1 | 9,51:1 |
| `focus / background` | 6,14:1 | 10,38:1 |
| `outline / surface` | 4,28:1 | 6,17:1 |
| `outline / background` | 4,15:1 | 6,73:1 |

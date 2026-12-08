# UX-09 · Tasarım inceleme ve onay kaydı

8 Aralık 2026 · **Review pending** · Spec 0.6 Draft.
[UX-09 #46](https://github.com/cerentolunay/gallery-cleaner/issues/46) · [Spec](UI_UX_DESIGN_SPEC.md) · [Handoff](handoff.md) · [Doğrulama](validation.md)

Tasarım sahibi Özgür (@ozgurdagli). Tech Lead reviewer ataması ve inceleme kaydı bekleniyor. Design owner yön ve içerik kararını onaylar. Tech Lead mimari uyumu ve uygulanabilirliği inceler. PM ürün kapsamı değişikliğini değerlendirir.

| İnceleme konusu | Kanıt | Durum |
|---|---|---|
| 14 bölüm, ekran/akış/token/metin bağları | Spec, screens.md, flows.md, handoff.md | Paket hazır, yerel belge kontrolü |
| Ürün yönü A ve light/dark palet | Spec §1, §6 | Tasarım sahibi onayı bekliyor |
| Favori durumu bilinmeyen öğenin aday olamaması | Spec §13, prototip koruması | Tasarım ve teknik review bekliyor |
| Fotoğraf, Undo, review ve iki onay sınırı | Prototip ve UX-07 senaryo kayıtları | Önceki kontroller kayıtlı |
| Yeni farklı fotoğraflar ve açıklayıcı favori metni | Asset kaydı ve güncel prototip | Masaüstü kontrolü, yeni tablet testi NOT RUN |
| TalkBack, VoiceOver, sistem ölçeği, native safe area | validation.md | NOT RUN; önceki tablet Chrome kanıtı ayrı kayıtlı |
| 2–3 katılımcıyla kullanılabilirlik | validation.md | NOT RUN; katılımcı sayısı 0 |
| Ekip erişimi ve tasarım PR review | Yerel export var | PR ve paylaşım henüz yok |
| Main üzerinde onaylı sürüm | Ana dal 93af340 | Tasarım paketi yerelde, onaylı sürüm yok |

## Onay kapısı

1. Tasarım sahibi A yönünü, paleti, metinleri ve koruma davranışını sürüm 0.6 üzerinde inceler.
2. Atanan Tech Lead, ürün/ADR uyumunu ve açık tasarım kararlarını değerlendirir. Eksik cihaz testlerinin uygulama öncesi hangi işte kapanacağını kaydeder.
3. Açık kararlar kapatılır veya gerekçeli takip görevine bağlanır. İmzalı reviewer kimliği, tarih, PR ve sabit tasarım commit’i bu kayda eklenir.
4. Gerçek review ve PR merge sonrası spec Approved olur. UI bağımlı işler o sürümü referans alır. Sonraki değişiklikler ayrı PR ve sürümle izlenir.

**Mevcut karar** Onay bekliyor. UX-09 tamamlanmadı. Onay tarihi, reviewer ve PR alanları henüz oluşmadığı için beklemede. Bu kayıt, kullanıcı onayı veya teknik review yerine geçmez.

## Hazır PR açıklaması

Gallery Cleaner için ürün yönü, dokuz ana ekran ve kritik durumlar, TR/EN metinler, tema token’ları ve sentetik fotoğraflı etkileşim prototipi eklenir. Geliştirici teslimi Flutter ve GoRouter eşlemesini, ortak widget adaylarını ve açık onay sınırlarını gösterir.

Doğrulama kayıtları masaüstü tarayıcı incelemesini ve daha önce Galaxy tablette yapılan kontrolleri içerir. Yeni farklı fotoğraf değişikliği için tablet testi bekler. TalkBack/VoiceOver ve katılımcılı test yapılmadı. Tasarım sahibi ve Tech Lead kararı alınıncaya kadar Draft durumundadır.

## Entegrasyon incelemesi · 8 Aralık 2026

Kullanıcı güncel GitHub koduyla uyum kontrolü ve merge istedi. Son açıklamasında Android tablette test edilecek notuyla şimdilik kaydetmeyi onayladı. Bu yetki paketin birleştirilmesini kapsıyor. Tech Lead kimliği ve ayrı tasarım onayı verilmediği için Approved statüsü bekliyor.

ENG-08 permission controller, gateway ve gate sözleşmeleri incelendi. UX izin akışı full/limited/denied ayrımı, kullanıcı aksiyonuyla native istek, arka plan ve izin revizyonunda erişimi kapatma davranışlarıyla uyumlu. Mevcut kod görsel tasarım uygulamasını kapsamıyor. Sonraki UI işleri permission grant ve revision değişiminde eski medya okumalarını atmalı.

Doğrulama raporu ve [tekrar çalıştırılabilir prototip kontrolü](checks.html) bu pakete eklendi. Yeni fotoğraflı prototip Android tablette test edilecek. Issue kapatma için kalan review maddeleri açık tutulur.

# UX-09 · Tasarım inceleme ve onay kaydı

8 Aralık 2026 · **Approved** · Spec 0.7 · kullanıcı onayı; cihaz kabulü ayrı.
[UX-09 #46](https://github.com/cerentolunay/gallery-cleaner/issues/46) · [Spec](UI_UX_DESIGN_SPEC.md) · [Handoff](handoff.md) · [Doğrulama](validation.md)

Tasarım sahibi Özgür (@ozgurdagli). Teknik reviewer Özgür (@ozgurdagli), kullanıcının açık ataması ve onayıyla kayıtlıdır. Design owner yön ve içerik kararını onaylar. Tech Lead mimari uyumu ve uygulanabilirliği inceler. PM ürün kapsamı değişikliğini değerlendirir.

| İnceleme konusu | Kanıt | Durum |
|---|---|---|
| 14 bölüm, ekran/akış/token/metin bağları | Spec, screens.md, flows.md, handoff.md | Paket hazır, yerel belge kontrolü |
| Sade, fotoğraf odaklı ürün hedefi ve light/dark palet | Spec §1, §6 | Sade/kullanımı kolay hedef kullanıcıca doğrulandı; palet/bütün spec incelemesi bekliyor |
| Favori durumu bilinmeyen öğenin aday olamaması | Spec §13, prototip koruması | Tasarım ve teknik review bekliyor |
| Fotoğraf, Undo, review ve iki onay sınırı | Prototip ve UX-07 senaryo kayıtları | Önceki kontroller kayıtlı |
| Yeni farklı fotoğraflar ve açıklayıcı favori metni | Asset kaydı ve güncel prototip | Masaüstü kontrolü, yeni tablet testi NOT RUN |
| TalkBack, VoiceOver, sistem ölçeği, native safe area | validation.md | NOT RUN; önceki tablet Chrome kanıtı ayrı kayıtlı |
| 2–3 katılımcıyla kullanılabilirlik | validation.md | NOT RUN; katılımcı sayısı 0 |
| Ekip erişimi ve tasarım PR review | PR #52 ile main üzerinde export mevcut | Paket paylaşıldı; gerçek Tech Lead review bekliyor |
| Main üzerinde onaylı sürüm | Paket PR #52 ile main 0b8f6de içinde | Main paketi Draft; onaylı sürüm yok |

## Onay kapısı

1. Tasarım sahibi A yönünü, paleti, metinleri ve koruma davranışını sürüm 0.7 üzerinde inceler.
2. Atanan Tech Lead, ürün/ADR uyumunu ve açık tasarım kararlarını değerlendirir. Eksik cihaz testlerinin uygulama öncesi hangi işte kapanacağını kaydeder.
3. Açık kararlar kapatılır veya gerekçeli takip görevine bağlanır. İmzalı reviewer kimliği, tarih, PR ve sabit tasarım commit’i bu kayda eklenir.
4. Gerçek review ve PR merge sonrası spec Approved olur. UI bağımlı işler o sürümü referans alır. Sonraki değişiklikler ayrı PR ve sürümle izlenir.

Mevcut karar: Kullanıcı 8 Aralık 2026 tarihinde kendisini teknik reviewer olarak atayıp tasarımı onayladı. 0.7 tasarım bu onayla kabul edildi; #46 ancak bu değişikliğin ana dala merge kanıtı oluşunca tamamlanır. Önceki bekleyen kayıtlar kronolojik hazırlık notlarıdır.

## Hazır PR açıklaması

Gallery Cleaner için ürün yönü, dokuz ana ekran ve kritik durumlar, TR/EN metinler, tema token’ları ve sentetik fotoğraflı etkileşim prototipi eklenir. Geliştirici teslimi Flutter ve GoRouter eşlemesini, ortak widget adaylarını ve açık onay sınırlarını gösterir.

Doğrulama kayıtları masaüstü tarayıcı incelemesini ve daha önce Galaxy tablette yapılan kontrolleri içerir. Yeni farklı fotoğraf değişikliği için tablet testi bekler. TalkBack/VoiceOver ve katılımcılı test yapılmadı. Tasarım sahibi ve Tech Lead kararı alınıncaya kadar Draft durumundadır.

## Entegrasyon incelemesi · 8 Aralık 2026

Kullanıcı güncel GitHub koduyla uyum kontrolü ve merge istedi. Son açıklamasında Android tablette test edilecek notuyla şimdilik kaydetmeyi onayladı. Bu yetki paketin birleştirilmesini kapsıyor. Tech Lead kimliği ve ayrı tasarım onayı verilmediği için Approved statüsü bekliyor.

ENG-08 permission controller, gateway ve gate sözleşmeleri incelendi. UX izin akışı full/limited/denied ayrımı, kullanıcı aksiyonuyla native istek, arka plan ve izin revizyonunda erişimi kapatma davranışlarıyla uyumlu. Mevcut kod görsel tasarım uygulamasını kapsamıyor. Sonraki UI işleri permission grant ve revision değişiminde eski medya okumalarını atmalı.

Doğrulama raporu ve [tekrar çalıştırılabilir prototip kontrolü](checks.html) bu pakete eklendi. Yeni fotoğraflı prototip Android tablette test edilecek. Issue kapatma için kalan review maddeleri açık tutulur.

## Kullanıcı netleştirmesi ve teknik hazırlık · 8 Aralık 2026

Kullanıcı UX-09 → UI-01 → UI-02 → UI-03 → ilgili ENG → UI-04 sırasını kabul etti; sade ve kolay kullanılabilir arayüz ile izin sonrası cihaz galerisinden fotoğraf okuma gereksinimini yineledi. Spec 0.7 Draft bu netleştirmeyi kaydeder. Bu beyanı tüm görsel kararların veya henüz atanmamış Tech Lead'in onayı gibi kaydetmedik.

Codex'in belge/kod uyum kontrolü:

| İncelenen sınır | Mevcut kanıt | Sonuç ve kalan iş |
|---|---|---|
| İzin sonrası cihazdan görüntü | Main ENG-08 gateway/controller/gate; ENG-09 PR #53 | Portlar uyumlu; ürün UI bağlantısı henüz yapılmadı |
| Limited ve ret | canRead + revision; PR #53'ün 124 testlik kaydı | İzin değişiminde eski veriyi bırakma sözleşmesi mevcut; cihaz kabulü açık |
| Üretim verisi ve örnekler | Ayrı main_gallery_repository_probe ve mevcut tasarım prototipi | Sentetik örnekler üretim galeri verisi gibi sunulmayacak |
| Sade eylemler | Spec §1 netleştirmesi, handoff ortak bileşen planı | UI-01 ortak durumları, UI-02 geçişleri, UI-03 ana eylemi uygulayacak |
| Güvenli karar ve silme ayrımı | Ürün FR-03/05/06/08; spec ve flows | Sadelik gerekçesiyle onay/undo/koruma kaldırılmayacak |
| Paket ve platform sınırı | Mevcut Flutter/Riverpod/photo_manager lockfile | Bu doküman değişikliği yeni paket veya platform desteği eklemiyor |

Bu kontrol, adı ve gerçek kararı kayıtlı Tech Lead review yerine geçmez. Reviewer adı kullanıcıdan istendi; atama/inceleme kaydı gelince gerçek karar 0.7 sürümüne bağlanacak. Tasarım durumu Draft ve #46 açık kalır. UI-01 için üretim koduna bu kayıtta başlanmadı.

ENG-09 `6177258` commit'i [PR #53](https://github.com/cerentolunay/gallery-cleaner/pull/53) ile GitHub'a pushlandı. Fiziksel Android tablet testi bekliyor. PR #53, UX-09'un veya tasarımın onaylandığını göstermez.

## Gerçek kullanıcı onayı · 8 Aralık 2026

Tasarım sahibi / teknik reviewer: Özgür (@ozgurdagli). Kullanıcı reviewer sorusuna “benim kanka onayla ve devam et” yanıtı verdi. Böylece kendisini reviewer olarak atadı, hazırlanmış tasarım paketinin onaylanmasını ve UI sırasının devamını açıkça istedi. Tasarım onayı sohbet kaynağıyla kaydedilir; GitHub üzerinde verilmemiş bir review oluşturulmaz veya verilmiş gibi gösterilmez.

Aynı kişinin tasarım sahibi ve teknik reviewer olması kullanıcının açık kararıdır; bağımsız ikinci insan incelemesi yapılmış sayılmaz. Codex tarafından yukarıda yapılan mimari/ürün uyum kontrolü bu kararı destekleyen hazırlıktır. Onaylı tasarım sürümü 0.7; token dosyası 0.2. Ürün hedefi sade/fotoğraf odaklı arayüz ve izin sonrası gerçek galeri erişimidir. UI-01 → UI-02 → UI-03, özelliklerle ENG ve son UI-04 sırası kabul edilmiştir.

Açık kontrollerin teslimi: Yeni görseller/favori metni tablet kontrolü ve native izin/galeri kabulü ilgili ENG-08/09 ile; Flutter küçük ekran/büyük yazı, semantik, reduced-motion bileşen testleri UI-01 ile; native geri geçişleri UI-02 ile; tüm gerçek ekran/cihaz/TalkBack/VoiceOver ve katılımcılı kabul UI-04 ile izlenir. Bunlar bu tasarım onayında PASS değildir. iOS native kabulü #8/#21 altında ayrıca kalır. İncelemede ürün/ADR değişikliği yapılmadı.

Bu onay kaydı ana dala merge edildiğinde UI-01 üretim implementasyon kapısı açılır. Bundan sonraki tasarım değişiklikleri ayrı sürüm ve PR ile kaydedilir.

## Kullanıcının çöp kutusu netleştirmesi · 9 Aralık 2026

Kullanıcı uygulamanın fotoğrafları kalıcı silmemesini, seçilenleri kendi galerisinin çöp kutusuna taşımasını açıkça istedi. Spec 0.8 ve trash-policy.md bu kararı bağlayıcı işlem/terim sözleşmesi olarak kaydeder; 0.7 görsel token ve yerleşimler korunur. Bu kayıt yeni bir GitHub review veya native cihaz kabulü iddiası değildir.

Aday kararı hâlâ taşıma başlatmaz. Kullanıcı incelemesi, açık uygulama onayı ve platform yetkilendirmesi gerekir. Çöp kutusu desteği doğrulanamazsa taşıma kapalı kalır; kalıcı silme veya çöp kutusunu boşaltma seçeneği sunulmaz. Saklama/geri yükleme platforma bağlıdır; koşulsuz geri yükleme garantisi verilmez.

# ENG-21 — Review onayı ve işlem durumu eşlemesi

14 Aralık 2026. Onaylı UI/UX spec **0.8**, token **0.2**;
[REV-CONFIRM, OS-AUTH ve RES durumları](screens.md),
[çöp kutusu sözleşmesi](trash-policy.md), [uygulama kanıtı](../eng-21-android-acceptance.md).

| Frame / durum | Ürün bileşeni ve TR/EN anahtarı | Doğrulama |
|---|---|---|
| REV / REV-EMPTY / REV-CONFIRM | ReviewScreen, GalleryConfirmation; reviewPrepare, reviewSelection, reviewSystemAction, commonCancel | Uygulama iptali DB/native işlem oluşturmaz. Taze izin epoch'u ve tam aday kümesi gerekir. |
| OS-AUTH | Android sistemi; trashConfirmBody, trashPolicy | Her parti ayrı gerçek sistem onayı alır; Flutter sistem penceresini taklit etmez. 13 Aralık gerçek native 100/100/1 deneyleri ayrı kanıttır. |
| RES-BUSY | GalleryLoadingIndicator; trashExecuting | Ortak write lock; undo/edit/back ve ikinci confirm engellenir. İki hızlı gerçek widget tap'i yalnız bir child native isteği ve bir aggregate oluşturur. |
| RES-PARTIAL / RES-FAILED | GalleryNotice ve item sayaçları; trashPartial, trashCounts, trashStartFailed | İptal/failed/istenmemiş sayıları ayrı; tüm öğeler başarılı sayılmaz. |
| RES-UNKNOWN | GalleryNotice / TrashRecoveryPanel; trashUncertain | Yeni taşıma kapalı; izin tekrar verilmesi otomatik retry değildir. Çıkış mümkün; salt okunur recovery #23 kapsamındadır. |
| Unsupported / erişim yok | reviewNativeUnavailable, mevcut izin ekranı | Normal ürün kapısı false; iOS unsupported. Sıfır native mutation. |

GalleryConfirmation mevcut tema tokenlarını kullanır; yeni görsel tasarım veya
l10n anahtarı eklenmedi. TR/EN ve 320 px / %200 textScale altında SUCCESS/UNKNOWN
çıktısı, semantik düğme etiketi, Tab focus'un dialog içinde kalması, Escape ile
güvenli iptal ve disableAnimations altında sıfır route transition doğrulandı.
Aktif sistem bekleyişindeki navigasyon kilidi korundu; kapsamlı akış/insan
TalkBack karşılaştırması #50 altında açık kalır.

13 senaryo hem host'ta hem SM-X610 üzerinde gerçek Flutter/SQLite çalışmasıyla
PASS. Galeri/izin/trash portları sentetiktir; bu suite gerçek Android izin
penceresi/favori değişimi veya MediaStore taşıması olarak sunulmaz. Native medya
sınırları beş kanalda fail-closed fence ile korunur; ihlal yakalanıp uygulama
istisnayı yutsa dahi teardown/driver sonucu FAIL olur. Report 13 sonuç, sıfır
widget failure ve sıfır native boundary çağrısı olmadan kabul edilmez.

Gerçek Android seçici/favori regresyonu önceki ENG-16–18 kanıtında, gerçek native
çoklu parti orkestrasyonu 13 Aralık ENG-21 kanıtındadır. Bu katmanlı kanıt ürünün
normal taşıma kapısını açmaz; #23 recovery ve #50 son UI/insan kabulü sürer.
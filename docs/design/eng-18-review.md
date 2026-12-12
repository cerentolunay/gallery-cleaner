# ENG-18 · REV implementasyon eşlemesi

**Son Android kabul güncellemesi · 12 Aralık 2026:** Ürün/test kaynağı23ec0d4,544 host test ve normal/%200 yazı-yatay konfigürasyonlarında üçer cihaz senaryosu PASS. Gerçek Samsung favorisi, Android izin iptali ve yalnız5 fixture ile sınırlı regrant doğrulandı. [Güncel rapor](../android-eng16-18-acceptance.md). Aşağıdaki ertelendi/NOT RUN ifadeleri önceki teslimin tarihsel durumudur; güncel Android sonucu PASS. iOS, sesli erişilebilirlik ve UI-04 tamamlandı sayılmaz.


Onaylı spec **0.8**, token **0.2**, ekran/frame **REV**, durumlar REV-EMPTY / REV-ONE / REV-CANCEL; SWP→REV ve geri geçişleri. Kaynaklar: [ekran sözleşmesi](screens.md), [yüksek çözünürlüklü REV](high-fidelity/index.html#rev), [copy](copy.md), [key map](l10n-key-map.json).

Sayfalı thumbnail liste, açık aday çıkarma, tümünü iptal penceresi, DB'den tek kaynak adet/boyut özeti ve boş liste kilidi uygulandı. 608 px içerik sınırı, GalleryLayout aralıkları, tema/focus/48 px ortak GalleryAction, GalleryNotice ve GalleryConfirmation kullanıldı. Thumbnail içeriği ayrı anlamsız görsel; ordinal fotoğraf etiketi ve çıkarma eylemi semantikte birlikte okunur. Liste sanallaştırılır; tüm orijinaller yüklenmez.

TR/EN reviewSummary, reviewSizeHelp, reviewRemove, reviewClear, reviewClearTitle/Body, reviewEmpty, reviewNext/Previous, reviewPhoto, reviewPrepare, reviewSelection, reviewError/Blocked/Missing/Protected/PreviewError/Finish anahtarları key-map'e işlendi. Eski rev confirmation copy'si sistem akışını anlatır; ENG-18 uyarlaması açıkça yalnız önizleme sunar ve taşımanın henüz kullanılamadığını belirtir. ENG-21 uygulama ve native onayı bağlayacaktır.

Loading, empty, error/retry, limited, busy/disabled, favorite true/unknown, missing ve operation-blocked durumları ele alındı. Küçük ekran 320 px/%200 metin, TR/EN, açık/koyu tema, semantik/focus ve animasyonsuz akış widget testlerinde doğrulandı. Bu kontroller tablet, TalkBack/VoiceOver, performans profili veya iOS native kabulü yerine geçmez. Fiziksel kabul [ENG-16/17/18 planında](../eng16-18-device-acceptance.md) NOT RUN'dır.

Adaydan çıkarma Tut olarak kalıcı kaydedilir; Undo yalnız kalan uygun swipe'lara uygulanır. Kısmi incelemeden geri aynı kararsız fotoğrafa döner; tüm fotoğraflar bitmişse Home'a döner ve kayıt REVIEW kalır. [Teknik sözleşme](../review-candidates.md).

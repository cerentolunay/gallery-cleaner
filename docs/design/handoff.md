# UX-08 · Geliştirici teslimi

8 Aralık 2026 · Approved 0.7 · Tasarım sahibi Özgür (@ozgurdagli).
[Spec](UI_UX_DESIGN_SPEC.md) · [Token verisi](tokens/theme.json) · [Ekranlar](screens.md) · [Metinler](copy.md) · [Prototip](prototype/index.html) · [Doğrulama](validation.md)

## Flutter eşlemesi

| Kaynak | Flutter karşılığı | Kural |
|---|---|---|
| color.light / color.dark | ThemeData ve ColorScheme | primary/onPrimary, surface/onSurface ve outline ilgili rollere atanır. background ana Scaffold yüzeyidir. |
| keep/onKeep, candidate/onCandidate, warning/onWarning, disabled/onDisabled | ThemeExtension | İki renk birlikte kullanılır. Durum metinle de açıklanır. |
| typography | TextTheme | title→headlineMedium, heading→titleLarge, body→bodyLarge, action→labelLarge, supporting→bodyMedium, finePrint→bodySmall. height=lineHeight/size. |
| spacing, radius, icon | Tema sabitleri | JSON değerleri mantıksal piksel. Widget içinde kopyalanmış sihirli sayı yerine ortak sabit kullan. |
| motion, swipe | Karar controller ve AnimationController | Mesafe ve hız eşiği kart genişliğine göre. MediaQuery.disableAnimations ile hareket azaltılır. Karar kaydı ve animasyon sırasında tekrar girişi kilitli. |
| touchTarget | Semantics ve Material kontroller | En az 48 × 48 mantıksal birim. Yazı ölçeğiyle yükseklik büyür, metin kesilmez. |

Tema tercihi Sistem/Açık/Koyu. Varsayılan Sistem. Metin için platform varsayılanı kullanılır. Fotoğraf contain ile oranını korur. Yatay taşma yerine dikey akış ve çok satırlı eylem kullanılır. Sistem güvenli alanı SafeArea ile alınır. Tablet içerik genişliği taslakta 608 mantıksal piksel ile sınırlıdır.

## Ekran, route, bileşen ve metin

| ID | GoRouter taslak yolu / modal | Ortak bileşenler | Metin anahtarları |
|---|---|---|---|
| ONB | /welcome | PHO, BTN | onb.* |
| PER | /permission | MSG, BTN | per.*, per.denied.*, per.limited.*, per.revoked.*, per.restricted.* |
| HOM | /home | CRD, BTN, PRG | hom.*, hom.resume.*, hom.empty.*, hom.loading.* |
| FIL | /filter | FLT, BTN, MSG | fil.*, fil.empty.*, filter.* |
| SWP | /session/:id | PHO, BTN, MSG, PRG | swp.*, swipe.progress, photo.* |
| REV | /session/:id/review | CRD, BTN, OVL | rev.*, review.count |
| REV-CONFIRM | review üzerinde dialog | OVL, BTN | rev.confirm.* |
| OS-AUTH | işletim sistemi katmanı | Native gateway | Uygulama içinde sistem diyaloğu çizilmez |
| RES | /session/:id/result | MSG, PRG, BTN | res.*, result.* |
| HIS | /history | CRD, BTN | his.*, history.* |
| SET | /settings | FLT, BTN | set.*, settings.*, theme.* |

Route çözümlemesi yalnız ID ile yapılır. Doğrudan result/review açılışında oturum yüklenir ve geçerli durum doğrulanır. İzin iptali PER yoluna taşır. Bekleyen native işlem varken yeni işlem başlatılmaz. [Giriş, çıkış ve geri davranışları](flows.md#ekran-ve-yol-envanteri)

Prototipteki izin seçimi ve sistem sonuç düğmeleri test denetimleridir. Üretim ekranda gerçek permission ve gateway sonucu kullanılır. Prototipin sekme belleği üretim oturum kalıcılığı sözleşmesi olarak kullanılmaz. Persist/undo/concurrency için onaylı domain ve Drift tasarımı izlenir.

## Ortak widget adayları

- DecisionButton, SessionCard ve CandidateRow; BTN/CRD varyantları, etiket ve Semantics eylemi.
- PhotoPreview; thumbnail, yüklenme, erişilememe ve yeniden önizleme durumları.
- StatusNotice; bilgi/koruma/hata/UNKNOWN ve uygun liveRegion.
- SessionProgress; belirli ilerleme ve belirsiz işlem metni.
- AppConfirmation; tetikleyiciye odak dönüşü ve açık Vazgeç eylemi.
- AlbumDateFilter; etiketli alan, doğrulama ve geçersiz tarih açıklaması.

Domain Flutter import etmez. UI medya veya DB API çağrısı yapmaz. Composition root Riverpod bağımlılıklarını bağlar. Fotoğraf orijinallerini topluca belleğe alma.

## ARB teslimi

[copy.md](copy.md) TR/EN anahtar envanteridir. Dot anahtarlar ARB aktarımında camelCase adlara birebir manifest ile dönüştürülür. count int, index int, total int, formattedSize String ve date DateTime metadata ile tanımlanır. İngilizcede one/other çoğulu, Türkçede aynı isim biçimi kullanılır.

Güncel aday eylemi **Silme adayı yap / Mark for removal review**. Yardım metni fotoğrafın galeride kaldığını söyler. Prototipe eklenen favori açıklaması, galeride kalp/yıldızla favori işaretini tanımlar ve Tut/sağa kaydır yolunu gösterir. Bu açıklama copy.md içinde favorite.explanation anahtarıyla kayıtlıdır.

## Asset ve lisans

[Asset kaydı](assets.md) dosya, kaynak ve üretim istemlerini içerir. Fotoğraflar yalnız tasarım fixture’ıdır. Prototip `photos/*.png` ve `high-fidelity/coast.png` dosyalarını yerelden okur. Font dosyası dağıtılmaz. İkon önerisi Material Symbols Outlined, Apache 2.0. Gerçek export yapılırken lisans bildirimi tutulur. Unslop referansı Damir Sokolovsky’ye atıfla references.md içinde kayıtlıdır.

## Uygulama sırası ve kabul

UX-09 gerçek onayı sonrası UI-01 #47 tema/l10n → UI-02 #48 router → UI-03 #49 home. İzin #9, filtre #11, galeri sayfalama #12, oturum #15, swipe #16–17, Undo #18, review #19, sistem işlem orkestrasyonu #22, recovery #23, resume #24, sonuç #25, ayarlar #26 ilgili tasarım sürümünü referans alır. UI-04 #50 son karşılaştırmayı yapar.

Android ve iOS native onayı kendi platformlarında test edilir. Favori ve bilinmeyen favori güvenli ele alınır. SUCCESS/CANCELLED/FAILED/UNKNOWN item sonuçları ayrıdır. Alan tahmini doğrulanmış boş alan sayılmaz. Ekran okuyucu, native safe area ve sistem metin ölçeği mevcut tasarım incelemesinde açık kontrollerdir.

## ENG-08 ile entegrasyon

GalleryPermissionGate ve galleryPermissionProvider mevcut erişim kapısıdır. canRead true ve güncel revision olmadan galeri önizlemesi gösterilmez. UI ayrı izin controller kopyası oluşturmaz. check salt okunur, request/settings/manageSelectedPhotos açık eylemdir. Yeniden açılışta access yeniden sorgulanır. ENG-09 medya cache ve Future cevaplarını bu revision ile ilişkilendirir.

## Sade ürün arayüzü ve gerçek galeri bağlantısı · 8 Aralık 2026

Kullanıcının güncel hedefi sade ve kolay kullanım; fotoğraf kaynağı izin sonrası cihaz galerisidir. Spec 0.7 bu kararı taşır; tasarım sahibi/reviewer kullanıcı tarafından onaylandı. Teknik probe, demo izin seçimleri ve sentetik fotoğraflar ürün akışına taşınmaz.

| Görev | Uygulamada beklenen teslim | Kontrol |
|---|---|---|
| UI-01 #47 | Tek kaynaktan açık/koyu tema, okunabilir metin, anlaşılır etiketli ortak buton/mesaj/yüklenme durumları, TR/EN altyapısı | Küçük ekran/büyük yazı, semantik etiketler, disabled/loading/focus; ARB anahtar eşlemesi |
| UI-02 #48 | İlk açılış, izin ve normal açılış geçişleri; mevcut permission controller/gate adaptasyonu | Sadece kontrol kendiliğinden; request açık eylem; denied/limited/revoked ve geri yolları; stale navigasyon yok |
| UI-03 #49 | Tek belirgin temizlemeye giriş ve sade ikincil bağlantılar | Loading/empty/error/limited ayrı; sahte sayaç yok; henüz hazır olmayan oturum bağlantısı açık test stub'ı |
| ENG-10/11 ve ekran özellikleri | Gerçek repository filtre/sayfalama verisini onaylı bileşenlerle bağlama | İzin ve filtre revizyonunda eski sayfa/thumbnail'ın karışmaması |
| UI-04 #50 | Gerçek Flutter ekranlarını sabit tasarım sürümüyle karşılaştırma | Cihaz ve erişilebilirlik sonuçları gerçek yöntem/commit ile kaydedilir |

ENG-09 repository kodu [PR #53](https://github.com/cerentolunay/gallery-cleaner/pull/53) içindedir; main'e geçtiği varsayılmaz. Gerçek veri için `galleryRepositoryProvider`/`galleryControllerProvider`, izin için `galleryPermissionProvider`/`GalleryPermissionGate` yeniden kullanılır. UI ikinci native izin veya galeri erişim katmanı oluşturmaz. Girişte otomatik popup veya her durumda tam erişim talebi yoktur; limited erişim geçerli bir kullanım biçimidir.

Üretim UI uygulaması için #46 gerçek kullanıcı onayı review.md son bölümünde kayıtlıdır; bu kayıt ana dala merge edildiğinde kapı açılır. Bu dosya UI-01 implementasyonu ya da cihaz testi tamamlanma kanıtı değildir.

# Açık kabul ve yayın kapıları

13 Aralık 2026. Yerel kod geliştirmesi, cihaz kabulü ve mağaza yayını ayrı
durumlardır. Son birleşik doğrulama [teslim kaydındadır](eng-30-delivery.md).

| Öncelik | Açık iş | Etki / tamamlanma kanıtı |
|---|---|---|
| P0 | Android ürün native orkestrasyon kabulü NOT RUN | ENG-19 köprüsünde 100 fixture iptal/onay/busy/Activity recreation [PASS](eng-19-android-acceptance.md). Ürün use case/DB akışı, prompt sırasında process death, çoklu parti ve izin/favori değişimi gerçek fixture akışında ayrıca doğrulanmalı. `trashExecutionEnabledProvider` false kalır. Host fake/JVM testi kapıyı açmaz. |
| P0 | iOS BLOCKED | Mac/Xcode, gerçek iPhone, PhotoKit izin/limited/iCloud/trash davranışı yok. Mevcut unsupported kapısı korunur; iOS yayınlanabilir sayılmaz. |
| P0 | İmzalı beta/yayın kimliği BLOCKED | Geçici test kimlikleri kullanılıyor. PM kalıcı kimlik/yayıncı/sürüm kararı vermeli; anahtar sahibi signing sağlamalı. Debug APK mağaza paketi değildir. |
| P0 | Geniş fotoğraf izni mağaza incelemesi | READ_MEDIA_IMAGES temel işlev gerekçesi ve Play declaration onaylanmalı. İzinleri gizleme veya all-files fallback yok. |
| P1 | Tam fiziksel Android gerçek medya akışı NOT RUN | ENG-27'de normal/offline 5/5 + 5/5 sentetik tam-app, gerçek izin reddi/iptali ve izin-only force-stop [PASS](eng27-safety-acceptance.md). Gerçek seçici/medya, ürün native işlem kurtarma ve insan TalkBack matrisi bu kanıt değildir; #50 açık. |
| P1 | Gerçek galeri / düşük RAM profile kabulü açık | Android gerçek cihazda sentetik PNG + üretim UI/SQLite ile 2 normal, 1 hareket azaltılmış profile koşusu [PASS](performance.md); her birinde 150 swipe/7 Undo. Native photo_manager/Glide, gerçek 50k cihaz galerisi, Result/dolu History, cold-start, düşük RAM ve throttling NOT RUN; iOS BLOCKED. |
| P1 | Yayın CI/artefact kabulü açık | ENG-27 kaynak head 82205f7 için [verify/android-debug CI PASS](https://github.com/cerentolunay/gallery-cleaner/actions/runs/49100656338). Yeni merge head sonucu ayrıca kontrol edilir; signing/beta/artefact kabulü bununla tamamlanmaz. |
| P1 | Gizlilik/store listing taslak | Yayıncı, destek iletişimi, HTTPS politika URL'si, Data Safety/App Privacy ve release SDK audit'i tamamlanmalı. İkon/mağaza görselleri onaylanmalı. |
| P1 | OS backup/restore ve ağ trafiği kabulü NOT RUN | ENG-27 release XML backup politikası ve yalnız test UID/zaman penceresinde bilinen log marker'ları PASS. Gerçek restore, tüm OS logları veya ağ paket yakalama kanıtı değildir. |
| P2 | Büyük tek oturum özet belleği | Kaynak sayfaları sınırlandırılmıştır; sonuç adaptörü tek oturum receipt'lerini materialize eder. Gerçek cihaz ölçümü ve gerekirse SQL aggregation ayrıca değerlendirilir. |

Native sonucu belirsiz olan kayıtlar kullanıcı verisi silinerek veya UNKNOWN
durumu başarıya çevrilerek aşılmaz. Otomatik native retry ve kalıcı silme yoktur.
Bu açıklar için issue kapanışı yapılmadı; ekip sahibi kanıt gelince kapatmalıdır.

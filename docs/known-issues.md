# Açık kabul ve yayın kapıları

13 Aralık 2026. Yerel kod geliştirmesi, cihaz kabulü ve mağaza yayını ayrı
durumlardır. Son birleşik doğrulama [teslim kaydındadır](eng-30-delivery.md).

| Öncelik | Açık iş | Etki / tamamlanma kanıtı |
|---|---|---|
| P0 | Android ürün kapısı / gerçek recovery kabulü açık | ENG-19 bridge ve ENG-21 gerçek 100/100/1 orkestrasyonu PASS; kontrollü Review cihaz regresyonu 13/13 PASS ([kanıt](eng-21-android-acceptance.md)). Prompt sırasında process death ve ürün recovery gerçek medya kabulü #23, insan/tüm UI kabulü #50 altında açık. `trashExecutionEnabledProvider=false`; fake UI/native bridge kanıtı tek başına ürün/yayın kapısını açmaz. |
| P0 | iOS BLOCKED | Mac/Xcode, gerçek iPhone, PhotoKit izin/limited/iCloud/trash davranışı yok. Mevcut unsupported kapısı korunur; iOS yayınlanabilir sayılmaz. |
| P0 | İmzalı beta/yayın kimliği BLOCKED | Geçici test kimlikleri kullanılıyor. PM kalıcı kimlik/yayıncı/sürüm kararı vermeli; anahtar sahibi signing sağlamalı. Debug APK mağaza paketi değildir. |
| P0 | Geniş fotoğraf izni mağaza incelemesi | READ_MEDIA_IMAGES temel işlev gerekçesi ve Play declaration onaylanmalı. İzinleri gizleme veya all-files fallback yok. |
| P1 | Tam fiziksel Android gerçek medya akışı NOT RUN | ENG-27'de normal/offline 5/5 + 5/5 sentetik tam-app, gerçek izin reddi/iptali ve izin-only force-stop [PASS](eng27-safety-acceptance.md). Gerçek seçici/medya, ürün native işlem kurtarma ve insan TalkBack matrisi bu kanıt değildir; #50 açık. |
| P1 | Gerçek profile ölçümü NOT RUN | Sentetik host 50k testi cihaz frame/peak-memory ölçümü değildir; DevTools ve uzun oturum doğrulanmalı. |
| P1 | Yayın CI/artefact kabulü açık | ENG-27 kaynak head 82205f7 için [verify/android-debug CI PASS](https://github.com/cerentolunay/gallery-cleaner/actions/runs/49100656338). Yeni merge head sonucu ayrıca kontrol edilir; signing/beta/artefact kabulü bununla tamamlanmaz. |
| P1 | Gizlilik/store listing taslak | Yayıncı, destek iletişimi, HTTPS politika URL'si, Data Safety/App Privacy ve release SDK audit'i tamamlanmalı. İkon/mağaza görselleri onaylanmalı. |
| P1 | OS backup/restore ve ağ trafiği kabulü NOT RUN | ENG-27 release XML backup politikası ve yalnız test UID/zaman penceresinde bilinen log marker'ları PASS. Gerçek restore, tüm OS logları veya ağ paket yakalama kanıtı değildir. |
| P2 | Büyük tek oturum özet belleği | Kaynak sayfaları sınırlandırılmıştır; sonuç adaptörü tek oturum receipt'lerini materialize eder. Gerçek cihaz ölçümü ve gerekirse SQL aggregation ayrıca değerlendirilir. |

Native sonucu belirsiz olan kayıtlar kullanıcı verisi silinerek veya UNKNOWN
durumu başarıya çevrilerek aşılmaz. Otomatik native retry ve kalıcı silme yoktur.
Bu açıklar için issue kapanışı yapılmadı; ekip sahibi kanıt gelince kapatmalıdır.

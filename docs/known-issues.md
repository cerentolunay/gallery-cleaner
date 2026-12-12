# Açık kabul ve yayın kapıları

12 Aralık 2026. Yerel kod geliştirmesi, cihaz kabulü ve mağaza yayını ayrı
durumlardır. Son birleşik doğrulama [teslim kaydındadır](eng-30-delivery.md).

| Öncelik | Açık iş | Etki / tamamlanma kanıtı |
|---|---|---|
| P0 | Android ürün native orkestrasyon kabulü NOT RUN | ENG-19 köprüsünde 100 fixture iptal/onay/busy/Activity recreation [PASS](eng-19-android-acceptance.md). Ürün use case/DB akışı, prompt sırasında process death, çoklu parti ve izin/favori değişimi gerçek fixture akışında ayrıca doğrulanmalı. `trashExecutionEnabledProvider` false kalır. Host fake/JVM testi kapıyı açmaz. |
| P0 | iOS BLOCKED | Mac/Xcode, gerçek iPhone, PhotoKit izin/limited/iCloud/trash davranışı yok. Mevcut unsupported kapısı korunur; iOS yayınlanabilir sayılmaz. |
| P0 | İmzalı beta/yayın kimliği BLOCKED | Geçici test kimlikleri kullanılıyor. PM kalıcı kimlik/yayıncı/sürüm kararı vermeli; anahtar sahibi signing sağlamalı. Debug APK mağaza paketi değildir. |
| P0 | Geniş fotoğraf izni mağaza incelemesi | READ_MEDIA_IMAGES temel işlev gerekçesi ve Play declaration onaylanmalı. İzinleri gizleme veya all-files fallback yok. |
| P1 | Tam fiziksel Android akışı NOT RUN | İlk açılış, limited/denied, dışarıdan kayıp fixture, force-stop/resume, sonuç/geçmiş, tema/dil yeniden açılışı ve TalkBack matrisi gerekli. |
| P1 | Gerçek profile ölçümü NOT RUN | Sentetik host 50k testi cihaz frame/peak-memory ölçümü değildir; DevTools ve uzun oturum doğrulanmalı. |
| P1 | GitHub CI runtime NOT RUN | Workflow yerel kaynakta hazır. Yayımlanan gerçek commit ile Linux job'ları ve artefact digest'i kaydedilmeli. |
| P1 | Gizlilik/store listing taslak | Yayıncı, destek iletişimi, HTTPS politika URL'si, Data Safety/App Privacy ve release SDK audit'i tamamlanmalı. İkon/mağaza görselleri onaylanmalı. |
| P1 | OS backup/logcat/ağ kabulü NOT RUN | Kaynak/manifest ve backup XML kontrolleri gerçek restore/logcat/network denetimi yerine geçmez. |
| P2 | Büyük tek oturum özet belleği | Kaynak sayfaları sınırlandırılmıştır; sonuç adaptörü tek oturum receipt'lerini materialize eder. Gerçek cihaz ölçümü ve gerekirse SQL aggregation ayrıca değerlendirilir. |

Native sonucu belirsiz olan kayıtlar kullanıcı verisi silinerek veya UNKNOWN
durumu başarıya çevrilerek aşılmaz. Otomatik native retry ve kalıcı silme yoktur.
Bu açıklar için issue kapanışı yapılmadı; ekip sahibi kanıt gelince kapatmalıdır.

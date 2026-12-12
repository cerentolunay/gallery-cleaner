ENG-16/17/18'in ertelenmiş Android kabulü tamamlandı. Önizleme hazır olduğunda arka plandaki yükleme animasyonunun sürmesi düzeltildi: hazırlık ve açık dialog ayrı tutulur; spinner biterken düzenleme/geri kilidi korunur, dialog kapanınca etkileşim açılır.

Closes #17
Closes #18
Closes #19

Samsung SM-X610 / Android16 API36: normal görünümde3 ve gerçek %200 yazı/yatayda3 senaryo PASS. TR/EN gerçek native fixture galerisi + ayrı dosya SQLite; art arda3 aday, çift dokunuşta tek event, çoklu Undo, çıkarılan adayın snapshot dışında kalması, clear/iptal/boş liste ve geri akışları doğrulandı. Normal APK'da gerçek Samsung favorisi, gerçek Android izin iptali ve yalnız5 fixture ile sınırlı regrant PASS. Native taşıma yapılmadı; journal değişmedi. Ayarlar ve normal APK geri yüklendi; uninstall/veri temizleme yok.

Ürün/test commit23ec0d4 temiz checkout: kilitli pub get/codegen/l10n/token PASS, format182/0, analyze temiz, **544/544 host test PASS**. APK sonucu ve ilk FAIL/düzeltme kayıtları docs/test-evidence.md; kapsam docs/android-eng16-18-acceptance.md içinde. Yeni normal animasyonlu regresyon eklendi.

Android izin iptali süreci yeniden başlattı; cold-start keşif ENG-23 ve kalıcı onboarding ENG-25 kapsamındadır. iOS #8/#21, UI-04 #50, CI/beta ve yayın tamamlanmış sayılmaz. TalkBack kullanıcı tercihiyle kapalı kaldı. Diff incelemesi yapıldı; bağımsız insan reviewer veya çalıştırılmamış CI PASS iddia edilmez. Paket/native kaynak/schema değiştirilmedi. Revert ürün düzeltmesini geri alır; kullanıcı DB/galerisi temizlenmez.

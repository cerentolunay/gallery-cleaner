# ENG-16 / ENG-17 / ENG-18 Android kabulü

12 Aralık 2026. Taban: main ecfd243 (PR #67/#68/#69 dahil). Cihaz: Samsung SM-X610, Android16/API36. Android kabul koşulları bu kayıtla izlenir; iOS, yayın ve UI-04 kapsamı ayrıca açıktır.

## Koşum ve veri sınırı

`integration_test/android_review_acceptance_test.dart`, `test_driver/eng16_18_acceptance_driver.dart` ile çalıştırılır. Bir senaryo programatik PNG ve cache altında dosya SQLite kullanır; diğer iki senaryo TR/EN gerçek uygulama/route/controller, native photo_manager ve kullanıcının sınırlı beş ENG-05 görseliyle yürür. Test DB'si ve staging DB ayrı enjekte edilir; özel ürün DB'si açılmaz. `FixtureGalleryFence` tekil test albümünü ve `eng05_fixture_1.png`–`eng05_fixture_5.png` adlarını thumbnail okumadan doğrular; başka galeriye fallback yapmaz. Kimlik, yol ve görsel loglanmaz.

Test APK'sı yalnız `adb install -r` ile kurulur; hata halinde uninstall/clear fallback yoktur. Native journal pending/unknown kontrolü ve önce/sonra hash eşitliği korunur. Driver `--use-existing-app` ile açılmış uygulamaya bağlanır; yalnız kendi açtığı localhost forwarding'i kaldırır. Her koşu sonunda normal APK ve başlangıç ayarları geri yüklenir. Kaynaklarda native çöp kutusu yetkisi bulunmaz.

## Sonuçlar

| Kontrol | Gerçek sonuç |
|---|---|
| Android dosya SQLite rollback, aynı command ile açık retry, çoklu Undo ve close/reopen | PASS |
| Sınırlı native galeri, beş farklı sentetik thumbnail, art arda üç sol kaydırma | PASS — TR/EN |
| Hızlı çift dokunuşun tek event üretmesi; commit/cursor/Review sonu | PASS — TR/EN |
| Üç Undo, doğru kart ve sayaç, Review→fotoğraf dönüşü | PASS — TR/EN |
| Aday çıkarma, snapshot dışında kalma; Undo'nun açıkça çıkarılan adayı yeniden eklememesi | PASS — TR/EN |
| Tümünü iptal: önce vazgeç, sonra onay; boş listede ilerleme kapalı | PASS — TR/EN |
| Kısmi Review geri dönüşü ve bitmiş Review'dan Home'a çıkış | PASS — TR/EN |
| Gerçek %200 sistem yazı boyutu ve yatay görünüm | PASS — TR/EN, uygulamadaki gerçek scaler/yön assertion'larıyla |
| Samsung Galeri'de kullanıcı tarafından favori yapılan sentetik görsel | PASS — normal APK'da düğme enabled=false/clickable=false; gerçek Android sola kaydırmada ilerleme aynı |
| Gerçek Android ayarlarından izin iptali | PASS — native iki fotoğraf izni false, eski önizleme/fotoğraflar yok; Welcome→denied ekranı |
| Yalnız beş fixture ile sınırlı izni geri verme ve favori temizliği | PASS — native limited=true/full=false; yine5 fixture, favori temizliği ve aday düğmesi doğrulandı |
| Native taşıma / kalıcı silme | Çağrılmadı; journal değişmedi |

Normal görünümde üç senaryo, büyük yazı/yatay görünümde aynı üç senaryo tamamlandı (altı başarılı senaryo koşumu). Framework'ün ek teardown satırları ayrı ürün testi diye sayılmadı. Host paketinde 544/544 PASS; yeni normal animasyonlu önizleme regresyonu dahil.

İlk cihaz koşusunda atomik senaryo geçti; TR/EN önizlemede `pumpAndSettle` timeout verdi. Önizleme hazırken `_preparing` açık kaldığı için arka planda spinner sürüyordu. Ürün düzeltmesi hazırlama ve açık dialog kilidini ayırır: spinner biter; edit/geri/tekrar giriş kilitli kalır; dialog kapanınca normal etkileşim geri gelir. Host regresyonu bu durumu animasyonlar açıkken sınar. İki büyük yazı ara koşusunda lazy satırın henüz oluşmaması ve aynı etiketten birden fazla eşleşme nedeniyle test yardımcısı hata verdi; bounded kaydırma ve sonra tek satır seçimiyle düzeltildi. Kabul assertion'ları kaldırılmadı; son koşu tamamen PASS.

Android'den izin kaldırılması işletim sistemi tarafından süreci sonlandırdı. Normal uygulama yeniden Welcome'a döndü ve Devam sonrasında denied durumu doğrulandı. Oturumu cold-start'ta keşfetme ENG-23, kalıcı onboarding ENG-25 kapsamındadır; bu koşu bu özellikleri tamamlamış sayılmaz. TalkBack kullanıcı tercihiyle kapalı kaldı; sesli kabul NOT RUN. iOS build/device, bu Windows ortamında BLOCKED; performans profili/50k galeri ve uzun oturum bu kabulün parçası değildir.

Tekrar koşum: normal APK'yı koru; journal güvenliğini doğrula; test hedefini debug derle; yalnız replace-install yap; açılmış testin VM service'ine driver ile bağlan. Büyük yazı/yatay için `--dart-define=EXPECT_LARGE_TEXT=true --dart-define=EXPECT_LANDSCAPE=true` ile yeniden derleyip gerçek cihaz font_scale=2.0/user_rotation=1 kullan. Sonunda font1.0, accelerometer_rotation0, user_rotation0, stay_on_while_plugged_in0 ve normal APK geri dönmelidir. Sistem izin pencereleri kullanıcı tarafından, yalnız sentetik görsellerle tamamlanır.

Ham yerel log ve güvenli boolean yanıtları: `build/eng16-18-device/`. İlk başarısız koşular korunur. Test edilen kaynak commit'i, temiz checkout sonuçları ve son sınırlı erişim kanıtı [test kanıtına](test-evidence.md) eklenir.

Nihai ürün/test kaynağı: **23ec0d4**. Sınırlı regrant yine5 görselle doğrulandı. Önceki favori kartında candidate yeniden enabled=true. Gerçek Android BACK, Home’da duraklatılmış oturumu gösterdi. Journal ve font/yön/USB/night ayarları başlangıçla eşit; normal APK tablette bırakıldı. Otomatik suite özel ürün DB’sini açmadı; normal APK kontrollerinde yalnız yeni fixture oturumları oluşturuldu ve veri sıfırlanmadı. Temiz checkout:182/0 format, temiz analiz,544/544 test ve codegen/l10n/token PASS.

Temiz commit23ec0d4 normal APK: **PASS/Gradle58,2 saniye**. Kilitli paket, schema, Android/iOS native kaynak ve generated içerik farkı yok; temiz status doğrulandı.

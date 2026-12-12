ENG-18, aday inceleme rotasını gerçek DB listesine bağlar. Kullanıcı bir adayı çıkarınca veya tümünü iptal edince fotoğraflar Tut olarak atomik kaydedilir; adet ve bilinen/bilinmeyen boyut özeti aynı kaynaktan güncellenir. Çıkarılan öğeler hazırlanmış seçime girmez; fresh favori/unknown ve erişilemeyen fotoğraflar dışlanır. Boş veya bloke seçim ilerleyemez.

Refs #19. ENG-16/#17 ve ENG-17/#18 bu tabanda main'dedir. Kullanıcı kararıyla üç görevin Android cihaz kabulü birlikte yapılacak; #17/#18/#19 açık kalacak.

Uygulama kilidi karar, Undo, Review edit ve mod geçişlerini paylaşır. Event/revision/permission/library/native operation fence, rollback ve aynı request ile açık retry korunur. Review'dan açıkça çıkarılan aday Undo ile yeniden eklenmez. Son native onay/taşıma ENG-21 kapsamındadır; bu PR native çağrı, schema veya paket değişikliği içermez. Üretimde yalnız seçim önizlemesi vardır; fake continuation testlerde kullanılır.

Doğrulama: 9229c0b bağımsız temiz checkout; kilitli pub get, Drift/l10n/token PASS; format179/0, analyze temiz, **543/543 host test PASS**, normal debug APK PASS. Kanıt docs/test-evidence.md içinde kaydedildi. 320px/%200, TR/EN, light/dark, semantics/focus ve reduced motion widget kapsamındadır; native cihaz kabulü değildir.

Risk/sınır: Android fiziksel test NOT RUN (ertelendi), iOS build/device Windows'ta BLOCKED. Bağımsız insan reviewer veya çalıştırılmamış CI PASS iddia edilmez. Geri alma ürün kodunu revert etmektir; kullanıcı DB'si veya galerisi temizlenmez. Sistem çöp kutusu başlatılmaz ve kalıcı silme fallback'i yoktur.

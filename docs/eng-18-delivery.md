> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

ENG-18, aday inceleme rotasını gerçek DB listesine bağlar. Kullanıcı bir adayı çıkarınca veya tümünü iptal edince fotoğraflar Tut olarak atomik kaydedilir; adet ve bilinen/bilinmeyen boyut özeti aynı kaynaktan güncellenir. Çıkarılan öğeler hazırlanmış seçime girmez; fresh favori/unknown ve erişilemeyen fotoğraflar dışlanır. Boş veya bloke seçim ilerleyemez.

Refs #19. ENG-16/#17 ve ENG-17/#18 bu tabanda main'dedir. Kullanıcı kararıyla üç görevin Android cihaz kabulü birlikte yapılacak; #17/#18/#19 açık kalacak.

Uygulama kilidi karar, Undo, Review edit ve mod geçişlerini paylaşır. Event/revision/permission/library/native operation fence, rollback ve aynı request ile açık retry korunur. Review'dan açıkça çıkarılan aday Undo ile yeniden eklenmez. Son native onay/taşıma ENG-21 kapsamındadır; bu PR native çağrı, schema veya paket değişikliği içermez. Üretimde yalnız seçim önizlemesi vardır; fake continuation testlerde kullanılır.

Doğrulama: 9229c0b bağımsız temiz checkout; kilitli pub get, Drift/l10n/token PASS; format179/0, analyze temiz, **543/543 host test PASS**, normal debug APK PASS. Kanıt docs/test-evidence.md içinde kaydedildi. 320px/%200, TR/EN, light/dark, semantics/focus ve reduced motion widget kapsamındadır; native cihaz kabulü değildir.

Risk/sınır: Android fiziksel test NOT RUN (ertelendi), iOS build/device Windows'ta BLOCKED. Bağımsız insan reviewer veya çalıştırılmamış CI PASS iddia edilmez. Geri alma ürün kodunu revert etmektir; kullanıcı DB'si veya galerisi temizlenmez. Sistem çöp kutusu başlatılmaz ve kalıcı silme fallback'i yoktur.


## Sonraki yerel geliştirme kaydı

# ENG-18 yerel teslim / PR taslağı

Dal `feature/eng-18`; taban `ae4dbe2` / `feature/eng-17`. ENG-17 ve ENG-16 main'e henüz birleştirilmedi; bağımlılıklar tamamlandı varsayılmaz. Kullanıcı 12 Aralık 2026'da ENG-18 geliştirmesini ve Android testinin ertelenmesini açıkça istedi. ENG-18 commit/push/PR veya issue kapatma bu teslimin parçası olarak yapılmadı.

Kaynak manifesti `build/eng18/source-manifest.json`, 22 Dart/ARB dosyası, normalize SHA-256 **7a18df3cab3b877ecbef3c59fa82de31b74f2d32a1d4c3ccfbef6ccb429e37ec**. Ayrı verification checkout taban commit + commit öncesi manifest snapshot'ını doğrular; yeni commit'in temiz checkout'ı olarak sunulmaz. Belgeler bu manifest dışında kalır.

## PR başlığı / açıklaması

`feat: add candidate review and safe confirmation preview (ENG-18)`

Refs #19. Android cihaz kabulü ertelenmiştir; otomatik kapanış yoktur.

Tüm swipe kararları tamamlandıktan sonra Review gerçek CANDIDATE kayıtlarını sayfalı listeler. Tek öğe çıkarma ve onaylı toplu iptal event geçmişini koruyarak kararları KEEP yapar; sayaç, bilinen boyut tahmini ve bilinmeyen boyut sayısı DB'den türetilir. Hatalı/belirsiz yazımda liste ilerlemiş sayılmaz; özgün command ile açık retry vardır. Karar/undo/review aynı kilidi paylaşır.

Onay önizlemesi bütün adayların erişim ve favori durumunu tazeler; çıkarılmış öğeler immutable kapsama girmez. Boş liste ve pending/unconfirmed/native işlemde onay kapalıdır. Önizleme gerçek sistem taşıması değildir; sistem onayı butonu kapalıdır. Native yürütme ve operasyon journal'ı ENG-19/20 kapsamındadır.

## Değişen dosyalar

- `domain/review_repository.dart`: pure Dart sayfa, özet, command/receipt ve preview portları.
- `data/drift_review_repository.dart`: 50'lik keyset sayfalar, tek read snapshot özeti, atomik tek/toplu karar değişikliği ve replay.
- `application/review_controller.dart`, `review_providers.dart`: fresh erişim/favori kontrolleri, izin/read scope iptali ve immutable önizleme.
- `application/swipe_controller.dart`, `presentation/widgets/undo_action.dart`: ortak kilit ve belirsiz review retry koruması.
- `presentation/review_screen.dart`, `presentation/swipe_screen.dart`, `app/presentation/app_route_screen.dart`: gerçek liste/boş/hata, review bağlantısı ve onay dialogları.
- `data/drift_undo_repository.dart`: review edit undo'sunda cursor/status korunur; swipe undo davranışı devam eder.
- TR/EN ARB/generated l10n ve tasarım copy/key-map: 21 yeni durum metni; mevcut spec/token sürümü korunur.
- Repository/controller/TR-EN gerçek ekran testleri, sentetik fixture'lar ve güncel router testleri; [test kanıtı](test-evidence.md), [davranış sözleşmesi](review-candidates.md), README/changelog/teknik/DB/roadmap güncellemeleri.

## Test / eksikler

Nihai ayrı checkout kontrolü: **551/551 host test PASS** (512 taban +39 yeni test), analiz temiz, format **180 dosya/0 değişiklik**, pub/codegen/l10n/token **PASS**. Odaklı ilk repo/router paketi 71 PASS; genişleyen review repository/controller/ekran paketi 37 PASS. Paketler örtüşür; toplam değildir. Gerçek komutlar ve süreler [test kanıtında](test-evidence.md) kayıtlıdır.

Normal Android `lib/main.dart` debug APK **PASS / exit0 / 86,5 s** (Gradle 81,4 s). İlk deneme SQLite native kütüphanesi indirilirken bağlantı koptuğu için **FAIL / exit1 / 32,5 s** verdi. Aynı lockfile'ın önceki başarılı derlemesindeki üç Android SQLite kütüphanesi, paketin resmi SHA-256 değerleriyle doğrulanıp yalnız generated cache'e kopyalandı; aynı komut tekrar çalıştı. Ürün/paket/native kaynak değişmedi. Artifact `build/artifacts/eng18-main-debug.apk`; telefona kurulmadı. Mevcut photo_manager KGP uyarısı korunur.

Android cihaz **NOT RUN**, iOS **BLOCKED** (Mac/Xcode yok). CI, bağımsız insan review, gerçek TalkBack/VoiceOver ve uzun oturum/profil testleri **NOT RUN**. Kullanıcı fotoğrafı veya gerçek native taşıma kullanılmadı. Sonraki cihaz kontrolü yalnız sentetik albümle liste/thumbnail, sayfalama, tek/toplu iptal, izin ret/geri dönüş ve büyük yazıyı kapsamalıdır.

## Risk / migration / rollback

Drift schema v1, frozen schema, lockfile/paketler ve native kod değişmez. Sayfa özeti kayıtlı metadata tahminidir; önizleme boyutları fresh resolve'dan gelir. Süreç yeniden açılışında belirsiz command keşfi ENG-23, gerçek operasyon snapshot/istemci-sistem onayı ENG-19/20 kapsamındadır. Kaynak rollback kullanıcı DB'sini/medyayı silmez. Sonraki ENG görevine geçilmedi.

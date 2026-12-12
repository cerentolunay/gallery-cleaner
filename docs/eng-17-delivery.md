# ENG-17 yerel teslim / PR taslağı

Dal: `feature/eng-17`. Geliştirme tabanı `927425f3431f4588dc45d39e6a7e4e2d2fb818af`; gerekli ENG-16 commit'i **e20b8356bc8782e4758ce553d845db5587ea5529**, ENG-17 ürün/test commit'i **cbbb2b101d2ab1fab918e047af0f2335943d5c9e**. Başlangıçta ENG-16'nın 32 dosyalık snapshot'ı kopyalanmıştı; kullanıcı 12 Aralık'ta PR isteyince bu kaynaklar ayrı commit'lere ayrıldı ve iki dal GitHub'a gönderildi. Ürün/test kaynakları test edilen manifestle aynı kaldı. ENG-17 PR tabanı `feature/eng-16` olmalıdır; yalnız 33 dosyalık ENG-17 farkı incelenir. Önce ENG-16 main'e alınmalı, ardından ENG-17 tabanı main'e çevrilip kontroller yeniden değerlendirilmelidir. Merge/kapanış yapılmadı.

Test edilen toplam 33 Dart/ARB dosyasının normalize kaynak manifesti `build/eng17/source-manifest.json`, SHA-256 **51b36f094fdafef139bd1c88adb32ca2c483028188edebca69c14f6ab4c4850d**. Manifest yalnız tabana göre eklenen/değişen kaynakları kapsar; belgeler dahil değildir. Ayrı verification checkout aynı kaynak snapshot'ını kullanır. Manifest, commit kimliği veya temiz Git teslimi değildir.

## PR başlığı ve açıklaması

`feat: implement reversible swipe decisions (ENG-17)`

Refs #18. Android cihaz kabulü ertelendiğinden henüz otomatik kapanış önerilmez.

Tut/Aday kararından sonra “Geri al”, son uygun kararı ters event ekleyerek geri yükler; item, cursor ve revision tek transaction'da değişir. Art arda geri alma sondan başa ilerler. Son fotoğrafın REVIEW durumundan ACTIVE durumuna dönülür ve geri gelen fotoğrafın thumbnail'i okunur. İnceleme rotasında da aynı eylem vardır; aday listesi ENG-18 kapsamındadır.

Karar ve undo aynı uygulama kilidini paylaşır. İzin değişiklikleri bekleyen işlemi açmaz. Belirsiz depolama yanıtında özgün command korunur, açık retry aynı event kimliğiyle receipt'i çözer; otomatik retry yoktur. Geri alma sistem taşıma geçmişinde ve bitmemiş native işlem varken kapalıdır. Native taşıma/kalıcı silme eklenmez.

## Değişen dosyalar ve gerekçe

- `domain/undo_repository.dart`, `application/undo_decision.dart`, `data/drift_undo_repository.dart`: saf Dart port/command ve atomik, idempotent telafi kaydı.
- `application/swipe_controller.dart`: kararlarla ortak kilit, izin/read scope fence, receipt doğrulama ve açık retry.
- `presentation/widgets/undo_action.dart`, `presentation/swipe_screen.dart`, `app/presentation/app_route_screen.dart`: geri alma durumları, geri gelen kart, incelemeden dönüş ve pending geri tuşu koruması.
- TR/EN ARB ve generated l10n: uygun hedef yok, busy, okuma hatası, bilinen hata ve belirsiz sonuç metinleri. Mevcut design spec/token sürümü korunur.
- `undo_test.dart`, `undo_controller_test.dart`, `undo_action_test.dart`, `undo_screen_integration_test.dart`, `test/app/undo_navigation_test.dart` ve fixture/harness düzenlemeleri: repository, uygulama, ekran ve router sınırları birlikte doğrulanır.
- README/changelog, teknik/DB/roadmap, tasarım copy/key-map ve [geri alma sözleşmesi](undo-decisions.md) güncellenmiştir. ENG-17'ye özgü tam dosya listesi `build/eng17/changed-files.json` ile parent snapshot'tan ayrıştırılabilir.

## Kontroller ve kabul sınırı

Nihai komut sonuçları [test kanıtında](test-evidence.md) kayıtlıdır. Ayrı checkout'ta **512/512 host test PASS** (ENG-16'nın 471 testine 41 yeni test), analiz temiz, format **170 dosya/0 değişiklik**, pub/codegen/l10n/token kontrolleri **PASS**. Odaklı repository/ekran 24 test, controller/widget 15 test ve ek router/gerçek ekran paketi 4 test de geçti; bu paketler örtüşür, toplam test sayısı olarak toplanmaz.

Normal `lib/main.dart` Android debug APK derlemesi **PASS / exit0 / 165,4 s**; Gradle 160,3 s. Artifact kaynak worktree `build/artifacts/eng17-main-debug.apk` içinde hazırdır. Telefona kurulmadı. Mevcut `photo_manager` KGP uyumluluk uyarısı sürer; bu görevde paket/native sürüm değişikliği yapılmadı.

Android fiziksel cihaz **NOT RUN**: kullanıcı cihaz bağlantısı olmadığını bildirdi ve testi sonraya bıraktı. Telefona kurulum, ADB komutu veya cihaz ayarı değişikliği yapılmadı. iOS **BLOCKED**: Mac/Xcode yok. CI ve bağımsız insan review **NOT RUN**. Host semantik/320px/%200 TR/EN açık-koyu testleri gerçek TalkBack/VoiceOver kabulü değildir.

Sonraki cihaz kabulünde yalnız üretilmiş fixture albümüyle: ilk kartta disabled Undo, Tut/Aday sonrası doğru kart/sayaç, birden fazla Undo, son karttan geri dönüş, thumbnail, izin kaybı/geri geliş ve uygulama geri tuşu kontrol edilir. Kişisel fotoğraf seçilmez; sistem taşıma başlatılmaz. DB rollback ve kayıp acknowledgement sentetik hata enjeksiyonuyla host testlerinde kapsanır; cihazda yapılmış gibi sunulmaz.

## Risk / migration / rollback

Paket/lockfile, Drift schema v1, frozen schema ve native kod değişmez. Cold-start discovery ve belirsiz command'ın süreç yeniden açılışında keşfi ENG-23 kapsamındadır; uygulama belleğindeki retry kalıcı kuyruk olarak sunulmaz. İnceleme aday listesi ve gerçek onay ENG-18'dir. Rollback kaynak değişikliğini geri alır; kullanıcı DB'sini veya medyayı silmez.

Commit/push kullanıcı yetkisiyle yapıldı. PR açıklaması eksik Android cihaz kabulü, iOS engeli, CI/insan review ve ENG-16 bağımlılığını açık tutar; issue otomatik kapanışı için `Closes` kullanılmaz. PR oluşturma için bu oturumdaki GitHub bağlantısı bekleniyor. Merge ve issue kapatma yapılmadı. Kullanıcı ENG-18'e devam edilmesini ayrıca yetkilendirdi; geliştirme ayrı `feature/eng-18` dalındadır, cihaz testi orada da ertelenmiştir.

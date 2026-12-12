# ENG-17 kod teslimi ve cihaz kabul takibi

**Son Android kabul güncellemesi · 12 Aralık 2026:** Ürün/test kaynağı23ec0d4,544 host test ve normal/%200 yazı-yatay konfigürasyonlarında üçer cihaz senaryosu PASS. Gerçek Samsung favorisi, Android izin iptali ve yalnız5 fixture ile sınırlı regrant doğrulandı. [Güncel rapor](android-eng16-18-acceptance.md). Aşağıdaki ertelendi/NOT RUN ifadeleri önceki teslimin tarihsel durumudur; güncel Android sonucu PASS. iOS, sesli erişilebilirlik ve UI-04 tamamlandı sayılmaz.


Özgün dal: `feature/eng-17`; ürün/test commit'i `cbbb2b101d2ab1fab918e047af0f2335943d5c9e`, yayın notu `ae4dbe213707f8680827b84ef7f55d8969ad856a`. Geliştirme tabanı `927425f`; gerekli ENG-16 commit'i `e20b835` [PR #67](https://github.com/cerentolunay/gallery-cleaner/pull/67) ile main'e alınmıştır.

**12 Aralık güncellemesi:** Özgün dal uçları değiştirilmeden `integration/review-eng16-17` üzerinde güncel main ile birleştirildi. Çakışma veya ürün kodu uyarlaması gerekmedi; 512/512 host test, temiz analiz/codegen ve normal Android APK PASS. Teslim PR'ının tabanı main'dir. Android fiziksel kabulü önceki oturumda ertelenmiştir ve halen NOT RUN; #18 otomatik kapatılmaz. Bu kod teslimi tam cihaz veya UI-04 kabulü değildir.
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

Commit/push ve main entegrasyonu mevcut kullanıcı yetkisiyle yürütülür. PR, Refs #18 ile fiziksel Android kabulünü açık tutar; otomatik issue kapanışı yapılmaz. Özgün feature dalları force-push edilmez. Önceki oturumda ayrı ENG-18 geliştirmesine başlanmış olduğu belirtilmiştir; bu teslimde ENG-18 ürünü eklenmez ve yerel/uzak dallarda yeni yayımlanabilir ENG-18 kodu bulunmamıştır.
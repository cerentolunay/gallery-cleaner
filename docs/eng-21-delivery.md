> Güncel 13 Aralık Android çalışması: [gerçek çoklu parti kabulü ve açık ürün maddeleri](eng-21-android-acceptance.md). Aşağıdaki kayıt tarihsel snapshot'tır.

> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-21 teslimi — Toplu onay orkestrasyonu

12 Aralık 2026. Yerel dal `feature/eng-21`, taban ENG-17 `ae4dbe2` ve
ENG-18/19/20'nin 57 bekleyen dosyasıdır. Önceki worktree'ler ve main korunur.
Önceki görevlerin açık kabul maddeleri bu geliştirmeyle kapanmaz. Kullanıcı
GitHub kapanışlarını kendisi yapacağını belirtti; commit/push/PR/merge veya
issue kapatma yapılmadı.

## Davranış ve değişen dosyalar

Kullanıcı Review onayını verdikten sonra adayların tamamı yeniden doğrulanır.
DB, tam sıralı aday kümesini/revision'ı karşılaştırır ve sistem çağrısından önce
sabit partileri REQUESTED aggregate ile birlikte kaydeder. Her native parti
ayrı, bir kez kullanılabilen claim ve operationId alır. İptal, başarısız veya
belirsiz sonuç kalan partileri durdurur; item sonuçları ayrı sayılır. Timeout
iptal varsayılmaz. Otomatik native retry ve kalıcı silme fallback'i yoktur.

- `lib/features/cleaning/domain/trash_operation_repository.dart`: saf Dart
  plan/parti/sonuç modelleri ve kalıcı işlem portu.
- `lib/features/cleaning/application/execute_trash.dart`: açık onay, capability,
  güncel erişim/favori kontrolü, tek uçuş, sıralı partiler ve hata sınırları.
- `lib/features/cleaning/data/drift_trash_operation_repository.dart`: mevcut v1
  üzerinde atomik snapshot, tek claim, item sonuçları ve session/aggregate finalizasyonu.
- `lib/features/cleaning/trash_execution_providers.dart`: DB/galeri/native
  composition ve üretimde false destek kapısı.
- `lib/features/cleaning/application/swipe_controller.dart`: swipe/undo/Review
  ile ortak kilit, kalıcı sonuç belirsizliğinde korunan `trashInDoubt`.
- `lib/features/cleaning/presentation/review_screen.dart`: taze onay, stale
  izin epoch'unda kapalı confirm, bekleme ve item sayıları. `swipe_screen.dart`
  ve `widgets/undo_action.dart` belirsiz işlemde kararları engeller; çıkış açık kalır.
- `lib/core/result.dart`: taşımaya özgü unavailable hatası.
- `lib/l10n/app_{tr,en}.arb` ve generated üç l10n dosyası: 7 anahtar; metin
  envanteri `docs/design/copy.md` ve `l10n-key-map.json` ile eşleşir.
- `test/features/cleaning/trash_execution_test.dart`,
  `trash_execution_screen_test.dart`, `support/trash_execution_fixture.dart`:
  fake gateway + gerçek SQLite ile hata/transaction/UI kabul matrisi.
  Mevcut `review_screen_integration_test.dart` ve `swipe_screen_test.dart`
  harness'lerine isteğe bağlı test override'ları eklendi.
- README, CHANGELOG, teknik/veri tasarımı, roadmap ve test kanıtı güncellendi.

Tam journal durum sözlüğü, mimari gerekçe ve ENG-22 devir kuralları
[işlem sözleşmesindedir](trash-orchestration.md). Frozen DB şeması, paket
sürümleri, lockfile ve native/iOS kaynakları değiştirilmedi; migration yoktur.

## Sınırlar ve manuel kabul

**Ürünün taşıma kapısı false.** Android ENG-19 gerçek sistem iptali/onayı ve
Activity lifecycle kabulü tamamlanmadı; bu görevde gerçek telefon testi ve
kurulum **NOT RUN**. Sentetik host testleri cihaz kabulü sayılmaz. iOS
PhotoKit/native, Mac/Xcode ve gerçek iPhone doğrulaması **BLOCKED**.

ENG-22 başlangıç recovery/reconcile taraması ve ENG-24 sonuç/geçmiş route'u
bu görevde uygulanmadı. Aynı oturumda native işlem geçmişi oluşunca yeni
istek/düzenleme yapılmaz; iptal/partial adayların kayıtlı kararlarını korur.
Kalanların tamamını taşınmış göstermek veya UNKNOWN isteği tekrar göndermek yoktur.

Manuel: yalnız fixture albümüyle app cancel → 0 native; OS cancel → ayrı
iptal sayısı; 101+ fixture → sıralı OS onayı; ikinci partide iptal → kalanlar
NOT_REQUESTED; izin/favori değişimi; force-stop; DB hatası/timeout → yeni
istek engeli. [Ayrıntılı plan](trash-orchestration.md#manuel-kabul--not-run--blocked).
Kişisel fotoğraf kullanılmaz; gerçek fixture taşıması için ayrı kullanıcı
yetkisi gerekir. Native unresolved journal varken APK değiştirme/veri temizleme yapılmaz.

## Risk ve rollback

Yeni v1 journal sözlüğünde aggregate item içermez, yalnız çocuk partiler native
kimlik taşır. ENG-22/24 okuyucuları bu ayrımı ve NOT_REQUESTED durumunu korumalıdır.
Commit yanıtı kaybında uygulama kilidi ve DB unfinished kayıtları korunur;
kendiliğinden açılmaması güvenlik tercihidir. Kurtarma tamamlanmadan ürün kapısı açılmaz.

Rollback kapıyı false tutar ve yeni UI/use case bağını kaldırır; mevcut journal
kayıtları silinmez, UNKNOWN terminal başarıya çevrilmez. Revert taşınmış bir
fotoğrafı geri getirmez; sistem çöp kutusundan geri alma bu uygulamanın işlemi değildir.

## PR açıklaması taslağı

**Başlık:** `feat: orchestrate confirmed trash operations (ENG-21)`

Review onayından sonra tüm adayları yeniden doğrulayan, sabit partileri DB'de
önceden kaydeden ve her sistem isteğini tek seferlik claim ile yürüten akış ekler.
İptal/failed/UNKNOWN kalanları durdurur; öğe bazlı sonuçları ve belirsizlik
kilidini korur. Gerçek Android kabulü gelene kadar üretim kapısı false kalır.

Bağımlılık/taban: `feature/eng-20` ve ENG-18/19/20 yerel teslimleri; bunlar henüz
yayınlanmış commit değildir. Önce bu bağımlılıkların ayrı teslimi ve birleştirme
sırası çözülmelidir. ENG-21 issue kapanışı cihaz kabulüne kadar önerilmez.
Şema/bağımlılık/native değişmez. Test kanıtı ve kalan platform kabulü aşağıdaki
doğrulama kaydına bağlıdır. ENG-22/24 ayrı görev olarak kalır.

## Gerçek doğrulama sonuçları

Windows, Flutter **3.44.0**, Dart **3.12.0**. Ayrı
`eng-21-verification` worktree'si base `ae4dbe2` üzerine commit öncesi kaynak
dosyaları kopyalanarak hazırlandı. Bu, yeni yayımlanmış commit'in temiz Git
checkout'ı değildir; taze worktree içinde kaynak snapshot doğrulamasıdır.
51 Dart/ARB/Kotlin/XML dosyalı son manifest:
`build/eng21/source-manifest-final.json`, SHA-256
`a684675a5001a6cf1cbbc1316484178d7bcebb59db3bf6c2a9c56cfef2fddfd9`.

| Komut | Gerçek sonuç | Süre |
|---|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS / exit0 | 4,5 s |
| `dart run build_runner build` | PASS / exit0 | 56,9 s |
| `flutter gen-l10n` | PASS / exit0 | 2,1 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / 199 dosya, 0 fark / exit0 | 2,3 s |
| `flutter analyze --no-pub` | No issues found / exit0 | 9,3 s |
| `flutter test --no-pub --reporter expanded` | **637/637 PASS / exit0** | 32,9 s |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit0 | 4,3 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` | PASS / exit0 | 16,1 s (Gradle 13,3 s) |

CONTRIBUTING sırası ilk snapshot'ta tamamen geçti (636 test, APK 57,8 s).
Son UI incelemesinde belirsiz işlemde yazımları engellerken çıkışın açık kalması
düzeltildi ve bir widget testi eklendi. Ardından son snapshot için format,
analyze, **tam suite** ve APK yeniden çalıştırıldı; tablodaki bu dört satır son
koşudur. Pubspec/lockfile, generated DB/l10n ve token girdileri değişmedi.

ENG-20'nin 592 testine **45** yeni test eklendi: gerçek SQLite/application
**36**, ekran/controller **9**. 201 adayın 100/100/1 sırası, double confirm ve
farklı instance fence'i, tam aday kümesi/revision, claim/record/finish rollback,
lost commit acknowledgment, disk kapatıp açma, cancel/partial/UNKNOWN, geç
native cevap, izin/favori kaybı ve stale modal kontrol edildi. TR/EN sonuçları
320px/%200'de ve mevcut Review/undo/router/izin regresyonları PASS.

Kaynak logları `build/eng21/`, verification logları `build/eng21-clean/`.
İlk geliştirme analizleri FAIL içerir: yanlış DTO alan adı, const kullanım ve
brace/unused-import bulguları düzeltildi; loglar korunur. Test assertion'ı
kaldırılmadı veya skip eklenmedi. Son analiz/testlerde başarısızlık yoktur.

Kaynak/verification son manifest farkı **0**. Altı korunan dosyanın normalize
içeriği base ile aynı: pubspec, lockfile, üç generated DB ve frozen v1 schema.
Önceki ENG-20 kaynaklarının hash farkı **0**; main temiz. Kaynak/verification
`git diff --check` exit0 (verification generated dosyalarında yalnız mevcut
LF/CRLF çalışma kopyası uyarısı). Yeni native kod olmadığı için Kotlin test
paketi bu görevde yeniden çalıştırılmadı; Android APK native kaynaklarla derlendi.

Normal Android debug artifact `build/artifacts/eng21-main-debug.apk`, SHA-256
`65544e8fa68091a7664a6e24c4c75a2fcacdc2d6e3c13459490e00dcf2334986`.
Telefona kurulmadı. Mevcut photo_manager KGP uyarısı sürer; paket yükseltmesi
kapsam dışıdır. Gerçek Android onayı/lifecycle **NOT RUN**, iOS **BLOCKED**;
insan TalkBack/VoiceOver, 50k profil ve CI **NOT RUN**. Bu teslim issue'yu
kapatmak veya ürün taşıma kapısını açmak için cihaz kabulü yerine geçmez.

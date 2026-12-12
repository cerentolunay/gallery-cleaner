> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-20 teslimi — iOS unsupported kapsamı

12 Aralık 2026. Ayrı `feature/eng-20` dalı, ENG-17 `ae4dbe2` tabanı + ENG-18/19'un
51 yerel dosyası korunarak hazırlandı. Önceki dallar/main değiştirilmedi.
Kullanıcı GitHub kapanışlarını kendisi yapacak; bu görevde commit/push/PR/merge
veya issue durumu değişikliği yapılmaz.

**iOS native durum: BLOCKED — Mac/Xcode ve iPhone doğrulaması yok.** Roadmap'in
Mac olmadığında izin verdiği Dart destek kapısı ve test planı kapsamıdır.
ENG-19'un henüz tamamlanmamış Android cihaz kabulü de açık kalır.

## Değişen dosyalar ve gerekçe

- `lib/features/cleaning/data/unsupported_trash_gateway.dart`: native IO olmadan
  capability unsupported; yeni istek failed/unsupported, reconciliation
  unknown/unsupported. Geçmiş belirsizlik yanlış terminal sonuca çevrilmez.
- `lib/platform/trash_gateway_factory.dart`: native Android dışında kapalı seçim.
- `lib/features/cleaning/trash_gateway_provider.dart`: üretim Riverpod bağlaması
  platform seçimini kullanır; Android sürümlü TrashChannel korunur.
- `test/features/cleaning/unsupported_trash_gateway_test.dart`: immutable sonuç,
  opaque iOS referansı, tekrarlı çağrı ve belirsizlik testleri.
- `test/platform/trash_gateway_factory_test.dart`: Android kanal regresyonu,
  iOS'ta supported dönen mock kanala bile sıfır çağrı, web/desktop matrisi ve
  gerçek Riverpod composition testleri.
- [iOS test planı](ios-trash-validation.md): Mac ortamı, PhotoKit/limited izin,
  fixture sistem onayı, Recently Deleted, iCloud ve recovery kabul matrisi.
- README/changelog/teknik tasarım/roadmap/test kanıtı kapsam ve engelleri kaydeder.

## Doğrulama

Windows / Flutter 3.44.0 / Dart 3.12.0. Kaynak worktree'de pub get
offline/enforce-lockfile PASS (6,5 s), format 192 dosya PASS (2,6 s), analyze
No issues PASS (50,2 s) ve platform paketi **35 PASS** (19,2 s).
35 test = **19 yeni ENG-20 + 16 mevcut ENG-19 kanal testi**; tam suite ile
toplanmaz. Yeni testler unsupported istek/UNKNOWN reconciliation, immutable
sonuç, opaque iOS ref, bütün web hedefleri ve desktop platformları, sahte
supported kanalına rağmen iOS için sıfır native çağrı ve üretim Riverpod
bağlamasının Android/iOS ayrımını kapsar.

Ayrı `eng-20-verification` worktree'de CONTRIBUTING sırası çalıştırıldı.
Base `ae4dbe2` + 42 Dart/ARB/Kotlin/XML dosyalı commit öncesi kaynak snapshot'ı;
yeni yayımlanmış commit'in temiz checkout'ı değildir. Manifest
`build/eng20/source-manifest.json`, SHA-256
`aec75a6b945a02aa8c6e4bb49d4d5bd327c6793908c3242288d51a4070f0ef3c`.

| Komut | Sonuç | Süre |
|---|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS / exit0 | 4,0 s |
| `dart run build_runner build` | PASS / exit0 | 52,8 s |
| `flutter gen-l10n` | PASS / exit0 | 1,8 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / 192 dosya, 0 değişiklik | 1,8 s |
| `flutter analyze --no-pub` | No issues found / exit0 | 5,9 s |
| `flutter test --no-pub` | **592/592 PASS / exit0** | 38,0 s |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit0 | 3,7 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` | PASS / exit0 | 61,0 s (Gradle 58,3 s) |

Kaynak ve verification manifest farkı **0**. Pubspec, lockfile, üç generated
DB dosyası ve frozen v1 schema içerikleri base ile aynı. Source logları
`build/eng20/`, verification logları `build/eng20-clean/` altındadır.
Normal Android artifact `build/artifacts/eng20-main-debug.apk`, SHA-256
`76ab14c32195b813ed62a1ce5248205456170424f6268f8df7b17990e31a532b`.
Telefona kurulmadı. Mevcut photo_manager KGP uyarısı sürer; bu görevde paket
yükseltilmedi. Kaynak ve verification `git diff --check` exit0; main temiz,
önceki ENG-19 worktree hash farkı 0. Yeni testler dışında native kod değişmediği
için önceki Kotlin paketinin yeniden koşusu yapılmadı.

Platform override ve fake kanal testleri Windows host testleridir; iOS
cihaz/Swift kabulü değildir. iOS derleme ve cihaz testleri BLOCKED. Bu görev
telefona kurulum, galeri okuma/yazma veya sistem taşıması yapmaz.

## Risk / migration / rollback

Domain saf Dart, UI DB/native çağırmaz. Paket sürümü/lockfile, DB şeması,
Android native ve iOS Runner dosyaları değişmez. Migration yok. iOS ileride
desteklenecekse factory kapısı ancak onaylı native/cihaz kabulüyle açılır.
Reconciliation unsupported sonucunda UNKNOWN korunması, recovery akışında
otomatik tekrar yapılmaması için gereklidir.

## PR açıklaması taslağı

Başlık: `feat: gate unverified iOS trash support (ENG-20)`

ENG-20'nin Mac olmayan ortamda yapılabilen Dart kapsamını uygular. iOS native
kodu ve gerçek cihaz kabulü BLOCKED kalır. Platform factory Android köprüsünü
korur; iOS/web/desktop'ta native çağrı yapmadan unsupported verir. Önceden
gönderilmiş operasyon için reconciliation başarısızlık uydurmaz, UNKNOWN tutar.

Bağımlılık: ENG-19 yerel teslimi. Parent'lar yayımlanıp incelenmeden main'e
doğrudan büyük diff olarak sunulmamalıdır. Issue otomatik kapanışı yoktur.
Test kanıtı ve açık iOS kabul engeli açıklamada korunmalıdır.

Doğrulama: **592/592 Flutter test PASS**, analyze temiz, 192 dosya format farkı
0, codegen/l10n/token ve Android debug APK PASS. 19 yeni safety-gate/factory
testi vardır. Swift/iPhone ve gerçek PhotoKit akışı BLOCKED; Android cihaz
regresyonu, web tarayıcı ve CI NOT RUN. Bu PR iOS native özelliğini açmaz.

> Güncel SM-X610 tablet kabulü ve sağlamlaştırma: [ENG-19 Android kabul kaydı](eng-19-android-acceptance.md). Aşağıdaki kayıt önceki snapshot/telefon tarihçesidir.

> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-19 teslimi — Android native köprü

Durum: geliştirme/doğrulama sürüyor. `feature/eng-19`, ENG-17 `ae4dbe2` üzerine
kuruludur; önceki 33 dosyalık ENG-18 yerel değişikliği aynen taşınmıştır.
ENG-18 henüz commit/merge edilmediği için bu dalın bağımlılığı tamamlanmış değildir.
Bu görev için commit/push/PR/merge veya issue kapatma yapılmadı.

## Değişiklik ve gerekçe

- Dart TrashChannel ve Riverpod composition portu: sürümlü, eksiksiz, immutable
  payload/sonuç doğrulaması; timeout UNKNOWN, otomatik retry yok.
- Saf Kotlin TrashCore ve unit testleri: kalıcı pending, tek aktif operasyon,
  idempotent receipt, stale callback ve read-only reconciliation.
- Android journal/runtime/bridge: no-backup AtomicFile kayıtları, serial IO,
  MediaStore izin/favori/volume kontrolü, modern Activity Result lifecycle.
- Ayrı debug fixture port/controller/ekranı: yalnız hash doğrulanan 100 sentetik
  PNG üzerinde uygulama+sistem onayı, busy ve Activity recreation denemesi.
- Önceki ENG-06 prototipi korunur ve yeni köprüyle karşılıklı busy kontrolü yapar.

[Ayrıntılı sözleşme ve manuel adımlar](android-trash-bridge.md).

## Doğrulama

Windows / Flutter 3.44.0 / Dart 3.12.0. İlk analyze, teknik probe'daki beş braces
lint'i nedeniyle FAIL oldu; düzeltildi. Kaynakta analyze PASS, 16 kanal testi
PASS, tüm host testleri **573/573 PASS** (551 taban + 16 kanal + 6 fixture harness).
İlk Kotlin koşusu **22/22 PASS** (17 yeni + 5 mevcut); sonraki incelemede bulunan
null/stale Activity lease köşesi düzeltildi ve üç regression testi eklendi.
Son native değişiklik **25/25 Kotlin testi PASS**, exit0, 32,2 s ile doğrulandı
(20 yeni core/lease + 5 mevcut). Yalnız üç Kotlin dosyası değiştiği için aynı
Dart snapshot'ının 573 testi tekrar edilmedi. Normal ve test APK'ları bu son
native kaynaklarla yeniden derlendi.

Ayrı detached `eng-19-verification` worktree, base `ae4dbe2` + aynı commit öncesi
kaynak snapshot'ıyla CONTRIBUTING sırasını çalıştırdı. Bu, yayımlanmış yeni bir
commit'in temiz checkout'ı olarak sunulmaz.

| Komut | Sonuç | Süre |
|---|---|---|
| `flutter pub get --offline --enforce-lockfile` | PASS / exit0 | 8,8 s |
| `dart run build_runner build` | PASS / exit0 | 79,6 s |
| `flutter gen-l10n` | PASS / exit0 | 2,6 s |
| `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | PASS / 188 dosya, 0 değişiklik | 2,7 s |
| `flutter analyze --no-pub` | No issues found / exit0 | 11,2 s |
| `flutter test --no-pub` | **573/573 PASS / exit0** | 51,9 s |
| `dart run tools/generate_design_tokens.dart --check` | PASS / exit0 | 5,7 s |
| `gradlew.bat :app:testDebugUnitTest --console=plain -Ptarget=lib/main.dart` | **25/25 PASS / exit0** | 32,2 s |
| `flutter build apk --debug --no-pub --target lib/main.dart` son native kaynak | PASS / exit0 | 15,9 s |
| `flutter build apk --debug --no-pub --target lib/main_android_trash_bridge_probe.dart` son native kaynak | PASS / exit0 | 22,0 s |

38 Dart/ARB/Kotlin/XML dosyasının normalize kaynak manifesti
`build/eng19/source-manifest.json`, SHA-256
`1a94e6613e2ea2b5155ea97db0182edfcea12a46d84bedabcfd74ca8cef30257`.
Normal artifact `build/artifacts/eng19-main-debug.apk`, SHA-256
`70ec53752d4cb0da4dc52d8610c302143319009370f0c36117d6b41fbe05fdcd`;
son probe artifact `build/artifacts/eng19-probe-final-debug.apk`, SHA-256
`96f8c8723085f2c7cc046573ccd70b0cd0b46a8b82612198128c35791034395e`.
Lockfile, üç generated DB dosyası ve frozen schema değişmedi. Loglar kaynakta
`build/eng19/`, verification worktree'de `build/eng19-clean/` altındadır.

Samsung SM-A336E / Android 16 / API 36: ADB yetkilendirmesi kullanıcı tarafından
verildi. Eski ENG-06 journal unresolved=false kontrolünden sonra `adb install -r`
PASS; uygulama verisi temizlenmedi. Capability=supported ve 100 sentetik PNG'nin
katalog/byte-hash doğrulaması PASS. Uygulama içi Keep fixtures sonrasında native
journal kayıt sayısı **0**: sistem isteği yok.

Son lease düzeltmesini içeren test APK'sı da `adb install -r` ile başarıyla
güncellendi ve Activity başlatıldı; güncellemeden hemen önce native journal
**0 kayıt / 0 unresolved** idi. Ardından USB bağlantısı kesildi; `adb devices -l`
listesi boş. Güncel APK'nın tekrar ekran doğrulaması ve normal APK'ya dönüş
henüz yapılamadı. Telefonda teknik probe kalır; fixture kataloğu/veri korunmuştur.

12 Aralık yeniden bağlantı kontrolü: ADB önce unauthorized idi; kullanıcı USB
debug iznini verdi ve cihaz device durumuna geçti. Kurulu APK'nın SHA-256'sı
son probe artifact ile aynı, READ_MEDIA_IMAGES ve selected-media izin bayrakları
true. Mevcut 100 fixture yeniden içerik kontrolünden geçip yüklendi; native
journal hâlâ **0 kayıt / 0 unresolved**. Kaynak manifest farkı 0; yeniden test
veya derleme gerektiren kod değişikliği yapılmadı.

GitHub bağlantısı kullanıcının bildiriminden sonra tekrar kontrol edildi:
bu oturumun bağlantı listesi boş, GitHub aracı yok ve `gh api user` oturum
istiyor. Kimliksiz public API 404 döndü. Bu nedenle GitHub issue durumları
okunamadı/değiştirilmedi; bağlantı kurulmuş veya issue kapanmış sayılmadı.

Android sistem iptal/onay/busy, Activity recreation ve yeniden açılış kabulü
henüz **NOT RUN**; ilk sistem iptal adımı kullanıcı eylemini bekliyor. Bunlar
tamamlanmadan issue kapatılmayacak. API<30 cihaz ve diğer üretici/limited/revoked
varyantları NOT RUN; unsupported/failure sonuçları fake/Kotlin testleriyle sınırlı.
iOS **BLOCKED**: Mac/Xcode yok. TalkBack, profil/50k, mağaza/CI kabulü NOT RUN.

## Riskler / migration / rollback

DB şeması, paket sürümü ve lockfile değişmez. Ürün Review ekranında sistem
aksiyonu kapalı kalır; gerçek DB/native orkestrasyonu ENG-21/22 kapsamındadır.
Bir cihazın 100 öğe kabulü bütün Android sürüm/üreticilerine genellenemez.
Journal silerek belirsizlik çözülmez; rollback kodu geri alır, native receipt
veya sentetik medya temizlemez. APK değiştirmeden unresolved kontrolü gerekir.

## PR açıklaması taslağı

Issue / ENG ID: ENG-19. Bağımlılık: ENG-18 yerel teslimi; önceki işlerle aynı
diff'in main'e doğrudan sunulmaması için parent yayımlandıktan sonra ayrı PR.

Android'de onaylı sistem çöp kutusu API'sine sürümlü TrashGateway adaptörü ekler.
İstek sistem penceresinden önce kalıcı kaydedilir; iptal/onay yalnız aynı öğenin
IS_TRASHED gözlemiyle doğrulanır. Kayıp sonuç UNKNOWN olarak yeni işlemleri
bloklar, reconcile yeniden taşıma başlatmaz. Ürün aksiyonunu açmaz.

Test kanıtı: 573 Flutter testi, sürümlü kanal ve Kotlin durum makinesi/lease
testleri; analyze ve CONTRIBUTING snapshot kontrolü. Android cihazda fixture
hazırlığı doğrulandı; sistem iptal/onay/busy ve lifecycle adımları açık kabul
eksikleridir. Bunlar bitmeden issue tamamlandı/closed sayılmaz.

Son diff kontrolü: kaynak ve verification `git diff --check` exit0;
38 dosyalık final kaynak manifest farkı 0. ENG-18’den devralınan kodlar
aynen korunur; yalnız README/CHANGELOG/roadmap/teknik tasarım/test kanıtı
ENG-19 belgelendirmesi için genişletildi. Main dosyalarına dokunulmadı.

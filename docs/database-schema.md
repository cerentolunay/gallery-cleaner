# ENG-13 — Ürün şeması ve sürüm doğrulaması

Issue #14 · [PR #61](https://github.com/cerentolunay/gallery-cleaner/pull/61) · `feature/eng-13` · taban `f06ae85`. ADR-002/003/006 ve [DATABASE_DESIGN](DATABASE_DESIGN.md) esas alınır. Bu görev yedi ürün tablosunu ve ilk sürümün doğrulama altyapısını sağlar. CleaningRepository, oturum oluşturma, karar/undo use case'leri ve native taşıma orkestrasyonu sonraki ENG görevlerindedir.

## Dosyalar ve bağlantı sahipliği

`lib/infrastructure/database/tables/` tablo tanımları, `app_database.dart` ürün DB'si, `database_converters.dart` veri dönüşümleri, `database_migrations.dart` veri silmeyen açılış korumasıdır. `app_database.g.dart` yalnız Drift tarafından üretilir.

Ürün dosyası `gallery_cleaner_database/gallery_cleaner.sqlite`, şema sürümü **1**. Lazy `appDatabaseProvider` artık bu ürün opener'ını kullanır. Normal UI henüz provider'ı okumaz; bu değişiklik tek başına uygulamaya kalıcı oturum davranışı eklemez.

ENG-12'nin `eng12_bootstrap.sqlite` dosyası aynı özel dizinde ayrı kalır. Eski boş/fixture şeması `BootstrapDatabase` sınıfına ayrıldı; eski integration ve altyapı testleri bu sınıfı kullanır. Bootstrap dosyasına aynı user_version ile ürün tabloları eklenmez, dosya dönüştürülmez veya silinmez. Android backup kuralları iki DB'yi ve yan dosyalarını birlikte dışlamaya devam eder. iOS opener'ı Mac/native backup doğrulaması gelene kadar dosya oluşturmadan kapalıdır.

## V1 sözleşmesi

| Tablo | Anahtar ve ilişki |
|---|---|
| `media_ref` | Text `id` PK; UNIQUE(platform,native_id,volume). Captured time, dimensions, bytes ve favorite nullable; fotoğraf binary/yol/EXIF yok. |
| `cleaning_session` | Text `id` PK; status, filter_json, UTC zamanlar, nullable cursor, revision. |
| `session_item` | PK(session_id,media_id); UNIQUE(session_id,ordinal); session/media FK. |
| `decision_event` | Text event_id PK; UNIQUE(session_id,sequence); session/media ve composite session_item üyelik FK; nullable undo_target self-FK. |
| `trash_operation` | Text id PK; session FK; state, requested_at ve nullable finished_at. |
| `trash_item` | PK(operation_id,media_id); operation/media FK; status ve nullable error_code/verified_at. |
| `settings` | Text key PK ve value. Henüz ürün ayarı davranışı yok. |

Bütün FK'ler **ON DELETE RESTRICT** kullanır. Parent/undo hedefi silindiğinde audit veya recovery geçmişi sessizce cascade ile kaybolmaz; gelecekteki uygulama verisi temizliği açık child-first transaction tasarlamalıdır. Event ayrıca mevcut session_item üyeliğine bağlıdır. Undo hedefinin aynı session/medya ve uygun geçmişe ait olması, event payload conflict/idempotency, revision/current item ve aktif native işlem kontrolleri application/use case katmanında ENG-16/17/19–22'de tamamlanır; bu PR bu davranışları uygulanmış saymaz.

`ordinal`, `sequence`, `revision` negatif olamaz; cursor null veya sıfır/pozitif olabilir. Nullable metadata null olarak kalır; false ve 0 ile karıştırılmaz. Tarihlerin birbirine göre sırası için cihaz saatinin monoton olduğunu varsayan CHECK eklenmedi.

DB durum metinleri mevcut Dart enum adlarıyla uyumludur: session için active/paused/review/executing/completed/partial/recoveryRequired; karar için keep/candidate; trash item ve error code için mevcut domain değerleri. **NULL karar = henüz incelenmedi**; ilk kararın previous_decision'ı veya o duruma dönen undo'nun new_decision'ı null olabilir. Yeni bir undecided ürün enum'u eklenmedi.

`trash_operation.state` için henüz onaylı tam domain enum'u yoktur; v1 yalnız nonempty TEXT zorunlu kılar. REQUESTED/UNKNOWN protokolü ve geçiş kuralları sonraki native orkestrasyon görevinin sorumluluğudur. Şema tek başına native işlem başlatmaz veya bilinmeyen sonucu retry etmez.

Okuma indeksleri: media_ref(captured_at), cleaning_session(status), trash_operation(state), trash_operation(session_id,state). session_item(session_id,ordinal) ve decision_event(session_id,sequence) unique indekslerle karşılanır; aynı kolonlarda ek kopya indeks yoktur.

## UTC ve normalize edilmiş kimlik

Bütün tarihler INTEGER **epoch milliseconds**, typed okumalarda `DateTime(..., isUtc:true)` olur. UTC converter, Drift'in varsayılan saniye hassasiyetinden bağımsızdır. Nullable tarih SQL NULL olarak kalır.

SQL `volume` **NOT NULL DEFAULT ''**. `NormalizedVolumeConverter` native taraftan gelebilecek Dart null'u `''` yapar; explicit null companion girdisi `Value(null)` ile dönüştürülür. Omitted değer aynı SQL default'u kullanır. Generated Dart volume alanı converter nedeniyle `String?` kabul eder; depolanan/okunan değer non-null'dır. Ham SQL ile NULL yazmak reddedilir. Böylece null/boş volume aynı kimliği temsil eder; farklı platform veya volume ayrı kalır.

## Frozen snapshot ve sonraki migration

`drift_schemas/app_database/drift_schema_v1.json` ilk ürün şemasının sabit snapshot'ıdır. `test/infrastructure/database/schema/` resmi Drift komutuyla üretilmiş helper ve v1 veritabanıdır; elle düzenlenmez.

```powershell
flutter pub get --enforce-lockfile
dart run build_runner build
dart run drift_dev schema dump lib/infrastructure/database/app_database.dart drift_schemas/app_database
dart run drift_dev schema generate drift_schemas/app_database test/infrastructure/database/schema
flutter test --no-pub test/infrastructure/database --reporter expanded
```

İlk export'ta v1 dosyası yeni oluşturuldu. Yayınlanmış v1 snapshot'ı yeni şemayı kabul ettirmek için üzerine yazılmaz. Gelecekte gerçek şema değişirse schemaVersion artırılır, açık ve veri koruyan migration yazılır, yeni snapshot/helper üretilir ve önceki frozen fixture verisinin korunması test edilir. `--delete-conflicting-outputs` kullanılmaz; çakışma önce diff ve sahiplik kontrolü gerektirir.

Mevcut sürümde desteklenmeyen upgrade/downgrade `Database schema migration required` ile reddedilir; DROP/reset/dosya silme fallback'i yoktur. V1→V1 verifier testi **upgrade değildir**: fresh creation ile frozen baseline'ın aynı olduğunu ve mevcut fixture'ların korunduğunu doğrular. Eklenmiş beklenmedik kolonun SchemaMismatch vermesi de test edilir.

## Doğrulama ve sınırlar

Ürün testleri gerçek SQLite ile duplicate event/sequence, composite PK/üyelik FK, RESTRICT, transaction rollback, UTC milisaniye roundtrip, null metadata ve volume normalizasyonunu kapsar. File-backed testler desteklenmeyen sürümde veri/sürüm korunmasını ve bootstrap/ürün ayrımını kontrol eder. Geçici test temizliği yalnız bilinen DB/sidecar dosyalarını siler; recursive silme yoktur.

Android integration hedefi `integration_test/android_product_database_test.dart`; ayrı host driver `test_driver/eng13_database_driver.dart`. Yalnız her koşu için üretilmiş sentetik session/media referansları kullanır; fotoğraf izni istemez ve galeri/native trash çağırmaz. Duplicate event ile zorlanan rollback'ten sonra event/decision/cursor/revision'ın değişmediğini; başarılı transaction sonrası close/reopen ve FK/7 tablo kontrolünü yapar. Sonunda yalnız o koşunun ürettiği DB fixture satırları child-first transaction ile temizlenir ve yoklukları doğrulanır. DB dosyası/şeması, bootstrap ve diğer uygulama verileri korunur; medya dosyası silinmez.

Cihaz kurulumu ancak pending/UNKNOWN medya işlemi yokken `adb install -r` ile yapılır; hata durumunda uninstall/clear fallback yoktur. Çalışan uygulamaya `flutter drive --use-existing-app=PRIVATE_FORWARDED_VM_URL --keep-app-running` ile bağlanılır. Yalnız kendi PID'sinin logu ve testin forward'ı kullanılır; özel VM adresi veya medya kimliği paylaşılmaz. Mevcut journal ve bootstrap dosyası korunur; geçici telefon ayarı geri alınır.

Gerçek komut/sonuç ve PASS/FAIL/NOT RUN/BLOCKED ayrımı [test kanıtında](test-evidence.md) tutulur. Gerçek backup transport, process-death ve iOS native kabulü bu host şema testleriyle tamamlanmış sayılmaz.

## Resmi kaynaklar

[Drift tablo tanımları](https://drift.simonbinder.eu/dart_api/tables/), [converter](https://drift.simonbinder.eu/type_converters/), [schema export](https://drift.simonbinder.eu/migrations/exports/), [migration testleri](https://drift.simonbinder.eu/migrations/tests/). Komutlar ve API, kilitli drift/drift_dev2.36.0 kaynaklarıyla da karşılaştırıldı; yeni bağımlılık veya sürüm değişikliği gerekmedi.

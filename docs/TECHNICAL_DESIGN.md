# Teknik tasarım

## Onaylı stack
Flutter/Dart; SQLite/Drift; Riverpod (state ve DI); GoRouter; Kotlin/Swift; custom swipe; GitHub Actions; offline-first/privacy-first. Feature-first + pragmatic Clean Architecture + MVVM. photo_manager, Mocktail ve paket sürümleri M0 doğrulamasına bağlı. Material 3 ve gen_l10n önerilen UI altyapısı.

```mermaid
flowchart TD
 V[View] --> VM[Riverpod ViewModel]
 VM --> UC[Application use case]
 UC --> P[Domain repository port]
 R[Data adapter] -. implements .-> P
 R --> DB[(Drift SQLite)]
 R --> G[Gallery adapter]
 G --> A[Android MediaStore]
 G --> I[iOS PhotoKit]
```

## Klasörler ve bağımlılık
`lib/app` bootstrap/router/theme/providers; `lib/core` ortak hata ve platform sözleşmeleri; `lib/infrastructure/database` Drift tabloları, DAO ve migration; `lib/infrastructure/gallery` platform adaptörleri; `lib/features/{onboarding,permissions,home,gallery,cleaning,deletion,history,settings}` özellik modülleri; `lib/shared/widgets`, `lib/l10n`. Her feature yalnız ihtiyaç duyduğu domain/application/data/presentation katmanlarını açar. Domain saf Dart; application domain portlarına, data domain sözleşmelerine bağımlı; composition root Riverpod ile bağlar. UI repository üzerinden basit okuma yapabilir ancak silme orkestrasyonu use case içindedir. Feature'lar birbirinin private data katmanına erişmez.

## Servis sözleşmeleri
- GalleryRepository: permission, requestPermission, listAlbums, pageAssets(filter,cursor,limit), thumbnail(ref,size), resolve(ref), observeChanges. MediaRef platform+nativeId+volume; dosya yolu değil. Permission full/limited/denied/restricted/unknown.
- CleaningRepository: start, load, recordDecision(eventId,sessionId,mediaId,revision,decision), undo, pause, resume. Revision ve current item kontrolü; stale callback reddedilir.
- Capability ayrımı: `SessionRepository` snapshot/load/position/transition, `SessionController` lifecycle uygulama girişi; navigasyon yalnız `SessionLifecycle` portunu kullanır. ENG-16 `DecisionRepository` / `RecordDecision` atomik karar kaydını, ENG-17 `UndoRepository` / `UndoDecision` ters olayla geri almayı bağlar. ENG-18 `ReviewRepository` aday okuma/düzenleme ve revision bağlı seçim önizlemesini ekler ([sözleşme](review-candidates.md)). Üçü uygulama kapsamlı `SwipeController` kilidini paylaşır; UI DB/native API çağırmaz. [Oturum sözleşmesi](cleaning-sessions.md), [karar sözleşmesi](decision-engine.md), [geri alma sözleşmesi](undo-decisions.md).
- TrashGateway: capabilities, requestTrash(operationId,refs), reconcile(operationId,refs). Sonuç item bazlı SUCCESS/CANCELLED/FAILED/UNKNOWN; hata kodları permissionDenied, unsupported, missingAsset, busy, platformFailure, unknown. Native payload sürümlü, tip kontrollü; bir çağrı tek completion. Native çağrı UI thread gerektiriyorsa doğru thread'e dispatch edilir.

## Durum ve concurrency
Session ACTIVE → PAUSED → ACTIVE veya REVIEW → EXECUTING → COMPLETED/PARTIAL/RECOVERY_REQUIRED. Review'dan ACTIVE dönüşü yalnız aktif native işlem yokken. Bir anda tek silme işlemi; unresolved işlem yeni silmeyi bloke eder. REQUESTED → sistem isteği → sonuç kaydı → reconciliation. İzin iptali, process death, stale ID ve kısmi başarı test edilir. UNKNOWN otomatik tekrar edilmez. Platform görünmezliği başarı kanıtı değildir.

## Swipe
GestureDetector + Stack + Transform + AnimationController. Başlangıç önerisi yatay genişliğin %25'i; gerçek cihazda ayarlanır. Eşik altı snap-back; sağ KEEP, sol CANDIDATE. Animasyon ve DB commit sırasında yeni karar kilitlenir. Commit başarısızsa aynı kart korunur. Butonlar aynı controller yolunu kullanır. Undo sadece native silme öncesi kararları geri alır. Reduced motion ve semantik etiketler desteklenir.

## Platformlar
Android 11/API 30+ aday minimum; MediaStore.createTrashRequest, scoped storage, Android 13 READ_MEDIA_IMAGES ve Android 14+ seçili medya erişimi. Geniş erişim mağaza onayına bağlı; MANAGE_EXTERNAL_STORAGE talep etme. URI ve volume doğrula, batch limitini cihaz/SDK belgelerine göre belirle. iOS 15+ aday minimum; PhotoKit read/write ve limited erişim; PHAssetChangeRequest.deleteAssets sistem davranışı gerçek cihazda doğrulanır. iCloud-only asset çevrim dışı erişilemeyebilir. Yalnız sistem çöp kutusuna taşıma desteklenir; doğrudan/kalıcı silme ve çöp kutusunu boşaltma uygulama kapsamı dışıdır. Güvenli çöp kutusu davranışı doğrulanamazsa taşıma özelliğini ilgili platformda kapat; kalıcı silmeye geçme. iOS API adının deleteAssets olması çöp kutusu eşdeğerini tek başına kanıtlamaz; gerçek platform doğrulaması olmadan kullanıma açılmaz. Windows iOS doğrulaması yapamaz.

## Performans ve gizlilik
Başlangıç page size 50, prefetch 2–3 kart; cache byte bütçesi ölçümle belirlenir. 50k galeri hedefi, tüm orijinalleri RAM'e alma. Thumbnail boyutu ekran ihtiyacına göre. Profil modunda frame timing, bellek ve uzun oturum ölç; cihaz/OS kaydet. Loglarda fotoğraf, native ID, yol, EXIF yok. Uygulama sandbox'ı şifreleme garantisi değildir; backup, cache temizliği ve veri sıfırlama davranışı test edilir. Reset uygulama verisini siler, galeriyi silmez.

## MVP 2 sınırı
Gelecekte ayrı photo_analysis, similarity_detection, recommendations modülleri. SHA-256, pHash, embeddings, Laplacian, LiteRT/ML Kit ve logistic regression adayları; benchmark ve model lisansı ayrı ADR gerektirir. MVP 1'e AI bağımlılığı, sahte servis veya model eklenmez.

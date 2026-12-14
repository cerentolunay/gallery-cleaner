# 30 günlük engineering backlog

Her ENG kimliği yerel görev kimliğidir, GitHub issue numarası değildir. Günler hedef efordur. iOS engeli Android işlerini durdurmaz; ilgili iOS kabul kriterleri açık kalır. Her görev için ayrı PR açılır. Kurulum hazır kabul edilir.


## ENG-01 — Ortam doğrulama ve ilk çalışma

**Planlanan gün:** 1 | **Bağımlılık:** Yok | **Branch:** `feature/eng-01` | **Durum:** DONE — #2 kapalı

**Amaç:** Hazır ortamın gerçekten derleme yapabildiğini kanıtla; kurulum tekrarı yapma.

**Teknik bağlam:** SDK, emulator, debug build, PATH.

**İlgili dosyalar:** `docs/environment.md` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. `flutter --version`, `flutter doctor -v`, `flutter devices`, `git --version` çıktılarını incele.
2. Mevcut Flutter projesi varsa `flutter pub get` ve `flutter run -d DEVICE_ID` çalıştır
3. yoksa Day 02'ye kadar geçici örnek proje kullan.
4. Gerçek Android telefonda USB debugging aç, bağlantı iznini onayla, `adb devices` ile doğrula.
5. Flutter doctor'da Windows desktop için Visual Studio eksikliği mobil hedefi engellemiyorsa not et. Mac yoksa iOS durumunu BLOCKED yaz.

**Kabul kriteri:** Örnek ekran telefonda açılıyor; ortam sürümleri ve eksikler belgelenmiş.

**Hata ayıklama:** Cihaz unauthorized ise telefon ekranındaki RSA iznini kontrol et; SDK lisansı eksikse `flutter doctor --android-licenses` çalıştır.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `docs: record development environment`

## ENG-02 — Repository ve başlangıç uygulaması

**Planlanan gün:** 2 | **Bağımlılık:** ENG-01 | **Branch:** `feature/eng-02` | **Durum:** DONE — #3 kapalı

**Amaç:** Tekrarlanabilir proje ve Git geçmişi oluştur.

**Teknik bağlam:** Repository, branch, application ID, lockfile.

**İlgili dosyalar:** `README.md`, `AGENTS.md`, `pubspec.yaml`, `.gitignore`, `lib/main.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Mevcut repo varsa `git remote -v` ve `git status` ile incele, tekrar init/create yapma.
2. Boş repo ise ekipten kalıcı paket kimliği onayı al, `flutter create --org com.example --platforms=android,ios gallery_cleaner` komutundaki örnek org değerini değiştir.
3. README içine çalıştırma, kapsam, platform kısıtları ve bu belge bağlantısını ekle. AGENTS.md içine günlük görev sözleşmesini özetle.
4. Varsayılan counter ekranını sade placeholder ile değiştir ve eski counter testini yeni ekranı doğrulayacak testle değiştir.

**Kabul kriteri:** Temiz checkout sonrası pub get, analyze ve test başarılı; secret ve build çıktısı Git dışında.

**Hata ayıklama:** Paket kimliği kesinleşmediyse yayın kimliğini geçici olarak işaretle; mevcut dosyaları overwrite etme.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `chore: bootstrap mobile repository`

## ENG-03 — Katmanlar ve bağımlılık yönetimi

**Planlanan gün:** 3 | **Bağımlılık:** ENG-02 | **Branch:** `feature/eng-03` | **Durum:** DONE — #4 kapalı

**Amaç:** UI ile işletim sistemi arasındaki bağımlılıkları ayır.

**Teknik bağlam:** Domain, use case, adapter, dependency injection.

**İlgili dosyalar:** `lib/app/`, `lib/core/`, `lib/features/gallery/`, `lib/features/cleaning/`, `docs/adr/` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Klasörleri yalnız ilk gerçek dosyalarıyla oluştur
2. boş soyutlamalar üretme.
3. Riverpod paketini resmi uyumluluk kontrolünden sonra `flutter pub add flutter_riverpod` ile ekle.
4. ProviderScope ile root widget'ı sar
5. fake gallery provider üzerinden örnek durum göster.
6. Result/Failure tipleri ve Clock arayüzünü oluştur
7. domain içinde Flutter import etme.
8. ADR dosyasında alternatifleri ve seçimin nedenini yaz.

**Kabul kriteri:** Fake provider override ile widget testi geçiyor; domain platforma bağımlı değil.

**Hata ayıklama:** Provider bulunamıyorsa ProviderScope konumunu ve importları incele.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: establish feature architecture`

## ENG-04 — Domain modelleri ve portlar

**Planlanan gün:** 4 | **Bağımlılık:** ENG-03 | **Branch:** `feature/eng-04` | **Durum:** DONE — #5 kapalı

**Amaç:** Uygulamanın ortak dilini ve kurallarını kodla.

**Teknik bağlam:** Immutable model, enum, interface, null safety.

**İlgili dosyalar:** `lib/features/gallery/domain/`, `lib/features/cleaning/domain/`, `test/features/` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. MediaRef, MediaId, GalleryFilter, AssetPage ve PermissionState modellerini tanımla.
2. CleaningSession, SwipeDecision, TrashItemStatus ve TrashResult tiplerini tanımla
3. karar ile gerçek silme sonucunu ayır.
4. GalleryRepository, CleaningRepository ve TrashGateway abstract interface oluştur.
5. Fake gallery ile 10 sentetik fotoğraf üret
6. gerçek dosya erişimi olmadan sayfalama ve filtre testleri yaz.
7. Tarih aralığını başlangıç dahil bitiş hariç olarak tanımla
8. null boyutu koru.

**Kabul kriteri:** Kimlik eşitliği, null metadata, durum enumları ve fake filtre testleri geçiyor.

**Hata ayıklama:** Model alanlarını UI ihtiyacına göre değil domain anlamına göre adlandır; JSON dönüşümünü data katmanına bırak.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: define gallery and cleaning contracts`

## ENG-05 — Android galeri erişim prototipi

**Planlanan gün:** 5 | **Bağımlılık:** ENG-04 | **Branch:** `feature/eng-05` | **Durum:** DONE — #6 kapalı

**Amaç:** İzin ve gerçek fotoğraf listeleme riskini erken doğrula.

**Teknik bağlam:** MediaStore, content URI, runtime permission.

**İlgili dosyalar:** `android/app/src/main/AndroidManifest.xml`, `lib/features/gallery/data/`, `docs/spikes/android-gallery.md` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. photo_manager güncel belgelerini incele ve uyumlu sürümü ekle.
2. Android sürümüne göre izin manifestini düzenle
3. geniş dosya erişimi isteme.
4. Test cihazına 5 önemsiz fotoğraf ekle, erişim iste ve yalnız thumbnail/kimlik/adet gösteren geçici ekran yap.
5. İzin reddi, tam erişim, Android 14+ seçili erişim ve uygulama ayarından izin iptalini dene.
6. Cihaz/OS ve gözlenen davranışları kaydet.

**Kabul kriteri:** Gerçek cihazda erişilebilir fotoğraflar görüntüleniyor; reddedilen izin çökme oluşturmuyor.

**Hata ayıklama:** Boş liste ile izin reddini ayır; adb logcat kullan ama fotoğraf yolu/kimliği loglama.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `spike: validate Android gallery access`

## ENG-06 — Android güvenli çöp kutusu prototipi

**Planlanan gün:** 6 | **Bağımlılık:** ENG-05 | **Branch:** `feature/eng-06` | **Durum:** DONE — #7 kapalı

**Amaç:** Sistem onayının gerçekten çalıştığını kanıtla.

**Teknik bağlam:** PendingIntent, Activity Result, IS_TRASHED.

**İlgili dosyalar:** `android/app/src/main/kotlin/`, `lib/platform/`, `docs/spikes/android-trash.md` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Yalnız test için üretilmiş önemsiz bir fotoğraf seç
2. gerçek kişisel fotoğraf kullanma.
3. Kotlin tarafında createTrashRequest ile sistem isteği oluştur
4. URI ve yetkiyi doğrula.
5. Onay ekranını aç, önce iptal et ve fotoğrafın kaldığını kontrol et.
6. İkinci denemede açıkça onayla, sistem çöp kutusunda kontrol et
7. erişim varsa IS_TRASHED sorgula.
8. Sonuç belirsizse UNKNOWN dön
9. deleteRequest veya File.delete fallback ekleme.

**Kabul kriteri:** İptal fotoğrafı koruyor; onay sonrası durum doğrulanıyor veya UNKNOWN; prototip belgelenmiş.

**Hata ayıklama:** Activity sonucu kaybolursa yeniden silme çağrısı yapma; gözlemle ve belgele.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `spike: validate safe Android trash`

## ENG-07 — iOS fizibilitesi ve platform kapısı

**Planlanan gün:** 7 | **Bağımlılık:** ENG-06 | **Branch:** `feature/eng-07` | **Durum:** BLOCKED — #8; Mac/Xcode/iOS kabulü bekleniyor

**Amaç:** iOS davranışını Android ile karıştırmadan doğrula.

**Teknik bağlam:** PhotoKit, limited access, signing, iCloud.

**İlgili dosyalar:** `ios/Runner/Info.plist`, `ios/Runner/`, `docs/spikes/ios.md` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Mac erişimi varsa `flutter doctor -v`, Xcode ve gerçek iPhone bağlantısını kontrol et.
2. NSPhotoLibraryUsageDescription ekle
3. readWrite yetkisi, limited seçim ve thumbnail prototipini dene.
4. Yalnız test fotoğrafıyla PhotoKit performChanges/deleteAssets akışında iptal ve onayı dene.
5. Son Silinenler ve iCloud etkisini açıkla
6. geri yükleme garantisi verme.
7. Mac yoksa resmi PhotoKit belgelerine göre tasarım ve test listesi hazırla, gerçek testleri BLOCKED olarak kaydet.

**Kabul kriteri:** iOS test kanıtı veya açık blocker mevcut; Android davranışı iOS'a varsayılmıyor.

**Hata ayıklama:** Signing hatasında sertifika veya bundle ID'yi rastgele değiştirme; takım hesabı sahibine danış.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `docs: establish iOS feasibility gate`

## ENG-08 — İzin yönetimi

**Planlanan gün:** 8 | **Bağımlılık:** ENG-07 | **Branch:** `feature/eng-08` | **Durum:** Android kabulü tamam; iOS adaptör/kabulü #9 altında açık

**Amaç:** Kullanıcıya izin istemeden önce nedenini anlat.

**Teknik bağlam:** Lifecycle, permission state, limited access.

**İlgili dosyalar:** `lib/features/gallery/application/permission_controller.dart`, `lib/features/gallery/presentation/permission_screen.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. unknown/loading/authorized/limited/denied/restricted durumlarını platformdan eşle.
2. İlk açılışta açıklama ve izin butonu göster
3. reddedilince sürekli popup açma.
4. Ayarlara gitme ve desteklenen platformda seçili fotoğrafları genişletme seçenekleri ekle.
5. AppLifecycleState.resumed olayında izni yeniden sorgula
6. eski async sonuçları yok say.
7. Fake ile tüm durumları widget testinde doğrula.

**Kabul kriteri:** Kısmi erişim tam erişim gibi gösterilmiyor; ayarlardan iptal sonrası güvenli ekran.

**Hata ayıklama:** İzin popup'ı görünmüyorsa manifest/Info.plist ve OS ayarlarını kontrol et.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: implement permission lifecycle`

## ENG-09 — Galeri repository ve metadata

**Planlanan gün:** 9 | **Bağımlılık:** ENG-08 | **Branch:** `feature/eng-09` | **Durum:** DONE — #10 kapalı

**Amaç:** Gerçek fotoğraf verisini domain modeline dönüştür.

**Teknik bağlam:** Adapter, async Future, mapping.

**İlgili dosyalar:** `lib/features/gallery/data/device_gallery_repository.dart`, `lib/features/gallery/application/gallery_controller.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Paket asset nesnelerini MediaRef'e map et
2. native kimlik ve volume sözleşmesini doğrula.
3. Boyut ve favori bilgisini desteklenmiyorsa null bırak
4. her fotoğrafın orijinalini okuma.
5. Fotoğraf olmayan medya tiplerini filtrele.
6. Loading, empty, error ve data durumlarını ayrı göster.
7. Fake ve gerçek repository aynı portu uygulasın
8. UI provider üzerinden seçsin.

**Kabul kriteri:** 5 test fotoğrafı doğru gösteriliyor; boş galeri ve eksik metadata yönetiliyor.

**Hata ayıklama:** Platform asset kimliği ile dosya yolu aynı değildir; path kullanarak silme yapma.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: implement gallery repository`

## ENG-10 — Albüm ve tarih filtreleri

**Planlanan gün:** 10 | **Bağımlılık:** ENG-09 | **Branch:** `feature/eng-10` | **Durum:** DONE (kod ve Android FIL kabulü PASS; tüm ürünün UI-04 #50 kabulü ayrı)

**Amaç:** Büyük galeriyi küçük temizlik oturumlarına ayır.

**Teknik bağlam:** UTC, timezone, stable sorting.

**İlgili dosyalar:** `lib/features/gallery/domain/gallery_filter.dart`, `lib/features/gallery/presentation/filter_screen.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Albüm listesini repository'den al
2. tüm fotoğraflar seçeneğini ayrı tanımla.
3. Ay/tarih seçiciyi yerel saat diliminden UTC başlangıç ve bitişe dönüştür.
4. Sıralamayı tarih ve kimlik tie-breaker ile deterministik yap
5. null tarih için açık kural belirle.
6. Filtre değişince eski sayfa isteklerini geçersiz kıl.
7. Gece yarısı, ay sonu, boş albüm ve aynı tarihli fotoğraf testleri yaz.

**Kabul kriteri:** Seçilen tarih aralığı dışındaki fotoğraflar görünmüyor; eski filtre sonucu yeni ekrana karışmıyor.

**Hata ayıklama:** UTC ile yerel zamanı karıştırma; bitişi 23:59:59 yerine sonraki gün başlangıcı yap.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: add album and date filters`

## ENG-11 — Sayfalama ve thumbnail

**Planlanan gün:** 11 | **Bağımlılık:** ENG-10 | **Branch:** `feature/eng-11` | **Durum:** Kod kabulü tamamlandı — #12; 251/251 test, Android fixture ve sentetik profil PASS. Kalan cihaz/UI kabulü #50, büyük gerçek galeri performansı #29.

**Amaç:** Binlerce fotoğrafı belleğe yüklemeden akıcı görüntüle.

**Teknik bağlam:** Pagination, cache, cancellation.

**İlgili dosyalar:** `lib/features/gallery/application/paged_gallery_controller.dart`, `lib/features/gallery/data/thumbnail_loader.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Başlangıçta 50 metadata öğesi ve en fazla birkaç sonraki thumbnail yükle
2. ölçüme göre ayarla.
3. Cursor ve in-flight flag ile çift sayfa isteğini engelle
4. kimlik bazlı dedup yap.
5. Thumbnail boyutunu ekran ihtiyacına göre seç
6. orijinal fotoğrafı RAM'e yükleme.
7. Ekran kapanınca eski sonuçları yok say, cache'i sınırla.
8. Fake 50.000 öğe ile sayfa testi ve gerçek cihazda DevTools memory gözlemi yap.

**Kabul kriteri:** Sayfalar tekrarsız; bellek tüm galeriyle doğrusal büyümüyor; hata sonrası tekrar yükleme mümkün.

**Hata ayıklama:** Offset değişiklikleri öğe atlatabilir; oturum snapshot'ı ve yeniden doğrulama ile ele al.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `perf: implement paged gallery and thumbnails`

## ENG-12 — Drift veritabanı kurulumu

**Planlanan gün:** 12 | **Bağımlılık:** ENG-11 | **Branch:** `feature/eng-12` | **Durum:** DONE — #13; 265/265 test, bağımsız temiz checkout ve Android16/API36 gerçek cihaz DB açılışı/close-reopen PASS. [PR #60](https://github.com/cerentolunay/gallery-cleaner/pull/60) ile teslim; iOS ve gerçek backup taşıması doğrulaması ayrı kalır.

**Amaç:** Uygulama kapanınca kararların kaybolmaması için yerel kayıt altyapısı.

**Teknik bağlam:** SQLite, ORM, code generation.

**İlgili dosyalar:** `lib/infrastructure/database/app_database.dart`, `test/infrastructure/database/` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Drift resmi kurulumuna göre runtime ve dev bağımlılıklarını ekle
2. platform SQLite gereksinimini doğrula.
3. DB dosyasını uygulamanın özel dizininde aç
4. testte in-memory DB kullan.
5. `dart run build_runner build --delete-conflicting-outputs` komutunu yalnız generated dosyalar için kullan
6. önce diff kontrol et.
7. Foreign key etkinliğini ve bağlantı kapatmayı test et.
8. Fotoğraf binary, EXIF, OCR veya kişisel dosya yolu saklama.

**Kabul kriteri:** In-memory insert/read testi ve gerçek cihaz DB açılışı başarılı.

**Hata ayıklama:** Generated dosya hatasında part/import ve build_runner çıktısını incele; DB'yi silerek migration sorununu gizleme.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: initialize local database`

## ENG-13 — Şema ve migration

**Planlanan gün:** 13 | **Bağımlılık:** ENG-12 | **Branch:** `feature/eng-13` | **Durum:** DONE — #14 / [PR #61](https://github.com/cerentolunay/gallery-cleaner/pull/61); yedi tablo, v1 export/helper, bağımsız temiz checkout, 285/285 host test ve Android16/API36 ürün DB cihaz kabulü PASS. 11 Aralık: PR #64 güncel main entegrasyonu ile merge edildi; #14 kapalı.

**Amaç:** Oturum, karar ve silme geçmişini tutarlı sakla.

**Teknik bağlam:** Primary key, foreign key, index, transaction.

**İlgili dosyalar:** `lib/infrastructure/database/tables/`, `lib/infrastructure/database/app_database.dart`, `test/infrastructure/database/migration_test.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. media_ref, cleaning_session, session_item, decision_event, trash_operation, trash_item, settings tablolarını aşağıdaki şema sözleşmesine göre oluştur.
2. Unique kimlik ve ordinal kısıtlarını ekle
3. Android volume null değerini normalize et.
4. Session/status ve operation/status indekslerini oluştur
5. FK silme davranışını açıkça belirle.
6. schemaVersion=1 ile başla
7. gelecekte migration için schema export ve test altyapısı oluştur.
8. Transaction rollback ve duplicate event testlerini yaz.

**Kabul kriteri:** Aynı event iki kez yazılamıyor; rollback yarım kayıt bırakmıyor; DB açılışı güvenli.

**Hata ayıklama:** Şema değişince generated kodu yenile; mevcut kullanıcı DB'sini otomatik sıfırlama.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: define persistence schema`

## ENG-14 — Temizleme oturumu

**Planlanan gün:** 14 | **Bağımlılık:** ENG-13 | **Branch:** `feature/eng-14` | **Durum:** DONE

**Teslim:** [PR #62](https://github.com/cerentolunay/gallery-cleaner/pull/62); ENG-13 PR #61 tabanlı. 370/370 host test ve Android sentetik SQLite kabulü PASS; 11 Aralık PR #64 ile main entegrasyonu ve #15 kapanışı tamamlandı. [Sözleşme](cleaning-sessions.md).

**Amaç:** Filtrelenmiş fotoğraflar için sabit, tekrar açılabilir çalışma listesi oluştur.

**Teknik bağlam:** State machine, snapshot, transaction.

**İlgili dosyalar:** `lib/features/cleaning/application/session_controller.dart`, `lib/features/cleaning/data/drift_session_repository.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Session oluştururken filtre ve deterministik kimlik sırasını sayfalı biçimde DB'ye kaydet
2. tamamlanmadan ACTIVE yapma.
3. Oturum item ordinal ve cursor ile sıradaki fotoğrafı belirle.
4. Durum geçişlerini tek use case üzerinden doğrula
5. geçersiz geçişi reddet.
6. Galeriye sonradan eklenen fotoğrafları mevcut snapshot'a sessizce katma.
7. Fake repository ve DB ile create/pause/review geçiş testleri yaz.

**Kabul kriteri:** Aynı oturumda öğe iki kez gösterilmiyor; yarım snapshot temiz biçimde kurtarılıyor.

**Hata ayıklama:** Büyük snapshot oluşturma sürecini loading ve iptal ile yönet; tüm thumbnail'leri yükleme.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: implement cleaning sessions`

## ENG-15 — Swipe ekranı

**Planlanan gün:** 15 | **Bağımlılık:** ENG-14 | **Branch:** `feature/eng-15` | **Durum:** DONE — #16 sunum/callback kapsamı; 439/439 host ve Android tablette 3/3 kabul PASS. Gerçek kalıcı karar ENG-16 kapsamındadır. [Ekran sözleşmesi](design/eng-15-swipe.md).

**Amaç:** Kullanıcının fotoğrafı inceleyip karar vereceği ana ekranı oluştur.

**Teknik bağlam:** Widget tree, gesture, accessibility.

**İlgili dosyalar:** `lib/features/cleaning/presentation/swipe_screen.dart`, `widgets/photo_card.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Fotoğraf kartı, ilerleme sayacı, sakla/silme adayı butonları ve geri dönme kontrolü oluştur.
2. Kartı aspect ratio korunarak göster
3. loading/error placeholder ekle.
4. GestureDetector, Stack, Transform ve AnimationController ile özel swipe bileşeni oluştur.
5. Hazır swipe paketi ekleme; eşik ve animasyon parametrelerini tek yerde tanımla.
6. Sağ/sol butonlarını ekran okuyucu etiketleriyle sun
7. renk tek anlam taşıyıcısı olmasın.
8. Şimdilik fake karar callback'iyle widget testi yap.

**Kabul kriteri:** Kart doğru görünüyor; butonlar aynı karar yoluna bağlanabilir; küçük ekran taşmıyor.

**Hata ayıklama:** Gesture ve scroll çatışmasını kontrol et; animasyon tamamlanmadan kartı iki kez ilerletme.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: build accessible swipe screen`

## ENG-16 — Karar motoru ve animasyon

**Planlanan gün:** 16 | **Bağımlılık:** ENG-15 | **Branch:** `feature/eng-16` | **Durum:** DONE — #17; PR #70 Android kabulü main içinde

[Karar sözleşmesi](decision-engine.md), [gerçek test kanıtı](test-evidence.md), [teslim taslağı](eng-16-delivery.md). İmplementasyon, cihaz kabulü veya issue'nun kapandığı anlamına gelmez.

**Amaç:** Her kaydırmanın tek, atomik karar üretmesini sağla.

**Teknik bağlam:** Idempotency, debounce, atomicity.

**İlgili dosyalar:** `lib/features/cleaning/application/record_decision.dart`, `swipe_controller.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Sağ KEEP, sol CANDIDATE
2. eşik altında hareket kartı eski konuma getirir.
3. Benzersiz eventId üret
4. session ACTIVE ve current mediaId kontrol et.
5. Decision event, session_item ve cursor aynı DB transaction içinde yazılsın.
6. Commit başarılı olmadan sonraki kartı kesinleştirme
7. hata olursa mevcut kartı koru.
8. Hızlı çift dokunma, eski callback ve DB failure testleri yaz.

**Kabul kriteri:** Bir hareket tek event; hiçbir swipe native silme çağrısı yapmıyor.

**Hata ayıklama:** UI callback iki kez tetiklenirse sadece debounce değil eventId ve state guard kullan.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: persist atomic swipe decisions`

## ENG-17 — Undo

**Planlanan gün:** 17 | **Bağımlılık:** ENG-16 | **Branch:** `feature/eng-17` | **Durum:** DONE — #18; PR #70 Android kabulü main içinde

ENG-16'nın commit öncesi kaynakları üzerine uygulanmıştır; merge veya issue kapanışı değildir. LIFO telafi, rollback/idempotency, ortak yazım kilidi ve incelemeden dönüş uygulanmıştır. [Sözleşme](undo-decisions.md), [teslim/PR taslağı](eng-17-delivery.md), [test kanıtı](test-evidence.md). Android **NOT RUN**, iOS **BLOCKED**; tam kabul tamamlanmış sayılmaz.

**Amaç:** Yanlış kaydırmayı güvenle geri al.

**Teknik bağlam:** Event history, inverse operation.

**İlgili dosyalar:** `lib/features/cleaning/application/undo_decision.dart`, `test/features/cleaning/undo_test.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Son geçerli karar olayını bul
2. önceki kararı ve cursor'u transaction ile geri yükle.
3. Geçmişi silme, ters karar olayını ekle
4. art arda undo davranışını açık tanımla.
5. Undo ile geri gelen kartın thumbnail'ini yükle.
6. Onay bekleyen veya tamamlanan silme işleminde undo devre dışı olsun.
7. İlk kart, çoklu undo, DB hatası ve review sonrası testleri yaz.

**Kabul kriteri:** Undo doğru kartı ve sayacı geri getiriyor; gerçek sistem silmesini geri alma vaadi yok.

**Hata ayıklama:** Ters event'i tekrar normal karar gibi undo ederek döngü oluşturma; undo hedefini ayrı izle.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: implement reversible swipe decisions`

## ENG-18 — Review ve aday listesi

**Planlanan gün:** 18 | **Bağımlılık:** ENG-17 | **Branch:** `feature/eng-18` | **Durum:** DONE — #19; PR #69/#70 main içinde

Sayfalı aday listesi, atomik tek/toplu çıkarma, DB özeti, favori/erişim kontrolü ve yürütme yapmayan onay önizlemesi uygulanmıştır. [Sözleşme](review-candidates.md), [teslim/PR taslağı](eng-18-delivery.md), [test kanıtı](test-evidence.md). ENG-17 bağımlılığı ve Android **NOT RUN** / iOS **BLOCKED** sınırları açıktır; issue kapanışı veya merge yoktur.

**Amaç:** Silmeden önce kullanıcının son kontrolünü sağla.

**Teknik bağlam:** Derived state, confirmation, snapshot.

**İlgili dosyalar:** `lib/features/cleaning/presentation/review_screen.dart`, `application/review_controller.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Yalnız CANDIDATE öğeleri sayfalı thumbnail grid/list olarak göster.
2. Tek aday çıkarma ve tüm adayları iptal etme işlemlerini ekle
3. karar değişikliğini DB'ye kaydet.
4. Adet, bilinen toplam byte ve bilinmeyen boyut sayısını göster.
5. Favori koruması destekleniyorsa aday eklemeyi engelle veya açık ayrı onay iste
6. desteklenmiyorsa belirt.
7. Onay butonu boş liste veya bekleyen işlemde disabled olsun
8. henüz fake gateway kullan.

**Kabul kriteri:** Çıkarılan aday silme snapshot'ına girmiyor; boş liste onaylanamıyor.

**Hata ayıklama:** Aday listesi ile UI sayacı farklıysa DB'den türetilen tek kaynak kullan.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: add deletion review`

## ENG-19 — Android native köprü

**Planlanan gün:** 19 | **Bağımlılık:** ENG-18 | **Branch:** `feature/eng-19` | **Durum:** Tamamlandı — #20; ek güvenlik teslimi PR #73

12 Aralık 2026: PR #71 güncel main üzerine native callback kalıcılığı, fiziksel
MediaStore kimliği, son izin/favori kontrolü ve lifecycle test düzeltmeleri eklendi.
SM-X610 Android16/API36: 100 fixture iptal, busy, Activity recreation iptali,
100 başarı ve process yeniden açılışında read-only makbuz doğrulandı.
Son birleşik commit c739459: 805 host / 40 Kotlin testi PASS. [Köprü kabulü](eng-19-android-acceptance.md),
[sözleşme](android-trash-bridge.md). Ürün yürütme kapısı kapalı kalır;
ENG-21/22 ürün orkestrasyonu ve iOS kabulü bu görevle kapanmaz.
**Amaç:** Prototipi üretim sözleşmesine dönüştür.

**Teknik bağlam:** MethodChannel, Activity lifecycle, typed result.

**İlgili dosyalar:** `lib/platform/trash_channel.dart`, `android/app/src/main/kotlin/` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Kanalı app.gallery/platform.v1 olarak tanımla
2. capability ve requestTrash çağrılarını sürümle.
3. operationId ve native medya referanslarını doğrula
4. arbitrary path kabul etme.
5. Tek aktif native istek kuralı uygula
6. Activity Result API ile onay sonucunu eşle.
7. Batch sınırını gerçek cihazda doğrula
8. başlangıç 100 aday, daha küçük gerekirse ayarla.
9. IS_TRASHED doğrulaması mümkün değilse UNKNOWN
10. ham exception/log yerine hata kodu dön.

**Kabul kriteri:** Test fotoğraflarında iptal/onay/busy/unsupported sonuçları doğru; fake channel testleri geçiyor.

**Hata ayıklama:** Activity yeniden yaratılırsa sonucu kaybetme ihtimalini reconcile ile yönet; timeout sonrası tekrar çağırma.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [x] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [x] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [x] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [x] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: productionize Android trash bridge`

## ENG-20 — iOS native köprü

**Planlanan gün:** 20 | **Bağımlılık:** ENG-19 | **Branch:** `feature/eng-20` | **Durum:** BLOCKED — Mac/Xcode ve iPhone native kabulü yok

12 Aralık 2026: PM sıradaki göreve geçilmesini istedi. Mac olmayan ortam için
Dart unsupported adaptör, Android'i koruyan platform seçimi ve test planı
hazırlandı. [Teslim](eng-20-delivery.md), [native kabul planı](ios-trash-validation.md).
Bu kapsam PhotoKit implementasyonu veya iOS tamamlandı anlamına gelmez.
ENG-19 Android köprü kabulü tamamlandı; iOS/PhotoKit kabulünün yerine geçmez.

**Amaç:** PhotoKit için aynı domain portunun platforma uygun karşılığını oluştur.

**Teknik bağlam:** Swift, PhotoKit, completion handler.

**İlgili dosyalar:** `ios/Runner/`, `lib/platform/trash_channel.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Mac varsa Swift handler ile capability ve requestTrash implement et
2. localIdentifier üzerinden PHAsset fetch yap.
3. readWrite ve limited yetkiyi yeniden kontrol et
4. erişilemeyen öğeleri ayır.
5. performChanges içinde deleteAssets kullan
6. sistem completion sonucunu platform sonucu olarak eşle.
7. iCloud etkisi ve Son Silinenler açıklamasını UI'da göster
8. Android IS_TRASHED semantiğini taklit etme.
9. Mac yoksa yalnız Dart fake/unsupported adapter ve test planı hazırla
10. iOS implementasyonu tamamlandı sayma.

**Kabul kriteri:** Gerçek iPhone testleri başarılı veya iOS açıkça BLOCKED; Android akışı etkilenmiyor.

**Hata ayıklama:** Swift derlenmediyse release-ready etiketi verme; signing ve PhotoKit izinlerini kontrol et.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: implement iOS trash adapter or document blocker`

## ENG-21 — Toplu onay ve silme orkestrasyonu

**Planlanan gün:** 21 | **Bağımlılık:** ENG-20 | **Branch:** `feature/eng-21` | **Durum:** Android orkestrasyon ve kontrollü Review cihaz kabulü PASS; PR #75 teslim/CI — #22

Yerel implementasyon: `ExecuteTrash`, v1 aggregate/parti journal'ı, tek kullanımlık
claim, ortak yazma kilidi ve Review bağlantısı hazırlandı. Ürün kapısı false;
Android ayrı UID'de gerçek çoklu parti ve kontrollü Review cihaz regresyonu PASS. Ürün recovery #23 ve son UI #50 açık; iOS #21 unsupported.
Bu kayıt issue'nun veya bağımlılıklarının tamamlandığı anlamına gelmez.
[Sözleşme](trash-orchestration.md), [güncel cihaz kanıtı](eng-21-android-acceptance.md), [tarihsel teslim](eng-21-delivery.md).

**Amaç:** Review'dan gerçek sistem işlemine kontrollü geçiş.

**Teknik bağlam:** Single-flight, operation ID, batch.

**İlgili dosyalar:** `lib/features/cleaning/application/execute_trash.dart`, `data/trash_operation_repository.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Review adaylarını tekrar resolve et
2. eksik/erişilemez öğeleri ayır.
3. Kullanıcı uygulama onayı verince immutable snapshot ve operationId oluştur
4. REQUESTED durumunu native çağrıdan önce transaction ile yaz.
5. Native capability yoksa işlemi durdur
6. desteklenmeyen durumda kalıcı silme yapma.
7. Batch'leri sırayla, her sistem onayı ve sonucu ayrı takip ederek işle
8. iptalde kalan batch'leri durdur.
9. Sonuçları item bazında kaydet
10. tümünü başarı sayma.

**Kabul kriteri:** Çift onay tek işlem; iptal kalan adayları koruyor; partial sonuç doğru.

**Hata ayıklama:** Native çağrı timeout olursa işlem iptal oldu varsayma; UNKNOWN ve reconciliation kullan.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: orchestrate confirmed trash operations`

## ENG-22 — Hata kurtarma ve doğrulama

**Planlanan gün:** 22 | **Bağımlılık:** ENG-21 | **Branch:** `feature/eng-22` | **Durum:** Kod/test hazır; Android sentetik recovery PASS, gerçek native lifecycle kabulü açık — #23

Startup/resume ve açık kontrol salt okunurdur; canlı executor ortak kilitle
korunur, kalıcı lease eski yanıtı reddeder. İzin ekranında da belirsizlik paneli
vardır; ek router refresh listener'ı yoktur. İlk analiz/test hataları giderildi
ve [teslim kaydında](eng-22-delivery.md) korunur. Üretim taşıma kapısı false kalır;
yeni commit'in temiz checkout doğrulaması henüz yoktur.

**Amaç:** Uygulama kapanırsa veri kaybı ve tekrar silme riskini engelle.

**Teknik bağlam:** Reconciliation, crash recovery, lifecycle.

**İlgili dosyalar:** `lib/features/cleaning/application/reconcile_trash.dart`, `lib/app/bootstrap.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Başlangıçta REQUESTED/UNKNOWN işlemleri bul
2. otomatik native silme çağrısı yapma.
3. İzin ve platform durumunu yeniden sorgula
4. doğrulanmış ve belirsiz sonuçları ayır.
5. Erişim kaybını silme kanıtı olarak kullanma
6. kullanıcıya belirsizlik açıklaması göster.
7. Uygulama kapanması, DB yazma hatası, native timeout ve izin iptali senaryolarını fake ile simüle et.
8. Test cihazında yalnız önemsiz fotoğraflarla foreground/background dönüşünü dene.

**Kabul kriteri:** Bekleyen işlem yeniden silme tetiklemiyor; sonuçlar doğru ve güvenli biçimde kurtarılıyor.

**Hata ayıklama:** Reconcile başarısızsa UNKNOWN kalır; kullanıcı yeni işlem başlatmadan önce durumu açıkça çözmelidir.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `fix: recover interrupted trash operations`

## ENG-23 — Kaldığı yerden devam

**Planlanan gün:** 23 | **Bağımlılık:** ENG-22 | **Branch:** `feature/eng-23` | **Durum:** Kod/test hazır; gerçek OS force-stop kabulü açık — #24

**Amaç:** Oturumu kapatıp açınca doğru fotoğraftan devam et.

**Teknik bağlam:** Persistence, lifecycle, stale reference.

**İlgili dosyalar:** `lib/features/cleaning/application/resume_session.dart`, `lib/features/cleaning/presentation/resume_card.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Home ekranında aktif/paused oturumları listele.
2. Resume sırasında izin ve sıradaki asset referansını kontrol et
3. eksik öğeyi güvenli atla ve kaydet.
4. Yeni galeri fotoğraflarını eski oturuma katma
5. yeni oturum öner.
6. Review durumunu geri yükle, bekleyen native işlem varsa önce reconcile yap.
7. Uygulamayı force stop edip yeniden açarak test et.

**Kabul kriteri:** Cursor ve kararlar korunuyor; dışarıdan silinen fotoğraf çökme oluşturmuyor.

**Hata ayıklama:** Sadece widget state'e güvenme; DB transaction sonucu tek gerçek kaynak.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: resume persisted sessions`

## ENG-24 — Sonuç ve geçmiş

**Planlanan gün:** 24 | **Bağımlılık:** ENG-23 | **Branch:** `feature/eng-24` | **Durum:** Özellik/test ve Android sentetik Result/History PASS; PR tesliminde kapanış adayı — #25

**Amaç:** Kullanıcının yaptığı temizliği dürüst biçimde özetle.

**Teknik bağlam:** Aggregation, nullable size, derived statistics.

**İlgili dosyalar:** `lib/features/cleaning/presentation/result_screen.dart`, `lib/features/settings/presentation/history_screen.dart` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. İncelenen, saklanan, aday, doğrulanmış trash/deleted, başarısız ve UNKNOWN sayıları ayrı hesapla.
2. Bilinen boyutları topla, bilinmeyen sayısını göster
3. potansiyel tasarruf ifadesi kullan.
4. Oturum geçmişini yerel DB'den listele
5. geçmiş temizleme gerçek fotoğraflara dokunmasın.
6. İstatistikleri decision_event sayısından değil son item kararından türet
7. undo çift sayılmasın.
8. Partial, cancelled, empty ve unknown boyut testlerini yaz.

**Kabul kriteri:** Sonuç ekranı DB ile tutarlı; çöp kutusu alanı hemen açıldı iddiası yok.

**Hata ayıklama:** Byte/MB/GB dönüşümünde kullanılan birimi açıkça belirt; null değerleri sıfır diye sunma.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: show honest cleaning statistics`

## ENG-25 — Onboarding, ayarlar ve yerelleştirme

**Planlanan gün:** 25 | **Bağımlılık:** ENG-24 | **Branch:** `feature/eng-25` | **Durum:** Kalıcı tercihler/ONB ve Android SQLite/UI PASS; PR tesliminde özellik kapanış adayı — #26; son TalkBack/VoiceOver kabulü #50

**Amaç:** Uygulamayı ilk kez gören kişinin yardım almadan kullanmasını sağla.

**Teknik bağlam:** Localization, theme, accessibility.

**İlgili dosyalar:** `lib/l10n/app_tr.arb`, `lib/l10n/app_en.arb`, `lib/app/theme.dart`, `lib/features/settings/` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Flutter gen-l10n resmi yapılandırmasını ekle
2. UI metinlerini ARB anahtarlarına taşı.
3. Onboarding'de sağ/sol, aday listesi, sistem onayı ve gizlilik mantığını anlat.
4. Tema system/light/dark ve dil tercihini DB'ye kaydet.
5. Favori koruma, geçmiş temizleme ve izin ayarlarına erişim ekle.
6. Büyük yazı, ekran okuyucu, azaltılmış hareket ve küçük ekran testi yap.

**Kabul kriteri:** TR/EN metinleri eksiksiz; tema yeniden açılışta korunuyor; butonlar erişilebilir.

**Hata ayıklama:** Çeviri placeholder tipleri ve plural kurallarını kontrol et; metin taşmasını font küçülterek gizleme.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `feat: polish onboarding and accessibility`

## ENG-26 — Unit ve widget testleri

**Planlanan gün:** 26 | **Bağımlılık:** ENG-25 | **Branch:** `feature/eng26` | **Durum:** 792/792 HOST + COVERAGE PASS; PR tesliminde kapanış adayı — #27

**Amaç:** İş kurallarını cihazdan bağımsız güvenceye al.

**Teknik bağlam:** Arrange Act Assert, fake, regression.

**İlgili dosyalar:** `test/core/`, `test/features/` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Gereksinim-test eşleştirmesini docs/traceability.md içine yaz.
2. Domain durum geçişleri, filtre, pagination, undo, transaction rollback ve idempotency testlerini tamamla.
3. Permission, swipe, review, result ekranlarında loading/error/empty ve erişilebilirlik testleri yaz.
4. `flutter test --coverage` çalıştır
5. coverage oranı tek başına kalite ölçüsü değildir.
6. Başarısız testin sebebini düzelt
7. assertion silerek geçirme.

**Kabul kriteri:** Tüm otomatik testler geçiyor; kritik güvenlik senaryoları test edilmiş.

**Hata ayıklama:** Flaky testte gerçek zaman yerine fake Clock ve kontrollü Future kullan.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `test: cover domain and presentation`

## ENG-27 — Integration ve güvenlik testleri

**Planlanan gün:** 27 | **Bağımlılık:** ENG-26 | **Branch:** `feature/eng-27` | **Durum:** HOST 818; Android normal/offline 5/5 + 5/5, izin-only lifecycle ve UID-log kontrolleri PASS — #28 / PR #74. Diğer platform ve ürün/yayın kapıları ayrı. [Güncel kabul kaydı](eng27-safety-acceptance.md).

**Amaç:** Gerçek işletim sistemi davranışlarını doğrula.

**Teknik bağlam:** Integration test, device matrix, privacy.

**İlgili dosyalar:** `integration_test/`, `docs/test-evidence.md` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Fake ile uçtan uca izin→filtre→swipe→undo→review→result akışını otomatik test et.
2. Gerçek Android cihazda yalnız test fotoğraflarıyla sistem onayı ve iptalini manuel doğrula.
3. Android 11–12, 13, 14+ ve farklı üreticileri erişim durumuna göre test et
4. iOS varsa limited/iCloud senaryoları ekle.
5. İzin iptali, dışarıdan silme, force stop, offline ve partial sonuçları kaydet.
6. Loglarda fotoğraf kimliği/yolu, DB içeriği veya kişisel görüntü bulunmadığını kontrol et
7. OS backup dışlama politikasını değerlendir.

**Kabul kriteri:** Kritik testlerde sıfır izinsiz silme; test edilmeyen cihazlar açıkça işaretli.

**Hata ayıklama:** Sistem popup otomasyonu güvenilir değilse manuel kanıt kullan; gerçek kişisel galeride test yapma.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `test: validate end-to-end safety`

## ENG-28 — Performans optimizasyonu

**Planlanan gün:** 28 | **Bağımlılık:** ENG-27 | **Branch:** `feature/eng28` | **Durum:** HOST 50K ölçümü PASS; gerçek cihaz profile/frame/memory açık — #29

**Amaç:** Büyük galeride akıcı ve düşük kaynak tüketimli deneyim sağla.

**Teknik bağlam:** Profiling, frame budget, memory.

**İlgili dosyalar:** `docs/performance.md`, `thumbnail ve paging bileşenleri` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. `flutter run --profile -d DEVICE_ID` ile gerçek cihazda ölçüm yap
2. debug FPS'i release performansı sayma.
3. DevTools timeline/memory ile kart geçişi, thumbnail decode ve uzun oturumu ölç.
4. Fake 50.000 metadata öğesiyle DB/pagination test et
5. gerçek büyük galeri testi ayrı raporlanır.
6. Cache sınırı, prefetch sayısı ve gereksiz rebuild'leri ölçüme göre iyileştir.
7. 60 Hz cihaz için 16.7 ms frame bütçesini hedefle
8. önce/sonra sonuçlarını yaz.

**Kabul kriteri:** Ölçülen darboğazlar ve iyileşmeler belgeli; bellek kontrol altında; güvenlik testleri hâlâ geçiyor.

**Hata ayıklama:** Ölçmeden optimizasyon yapma; cihaz sıcaklığı ve düşük RAM etkisini kaydet.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `perf: profile and optimize gallery flow`

## ENG-29 — CI ve beta paketleri

**Planlanan gün:** 29 | **Bağımlılık:** ENG-28 | **Branch:** `feature/eng29` | **Durum:** Workflow hazır; gerçek GitHub CI ve beta blocker raporu bekleniyor — #30

**Amaç:** Tekrarlanabilir derleme ve mağaza hazırlığı oluştur.

**Teknik bağlam:** CI, signing, AAB, TestFlight.

**İlgili dosyalar:** `.github/workflows/ci.yml`, `docs/release.md`, `privacy policy taslağı` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. CI'da doğrulanmış Flutter sürümüyle pub get, format check, analyze, test adımlarını kur
2. secret yazdırma.
3. Android applicationId, versionCode/versionName ve target SDK şartlarını resmi kaynaklardan doğrula.
4. Release signing anahtarını ekip sahibi güvenli saklasın
5. keystore ve key.properties Git dışında olsun.
6. `flutter build appbundle --release` ile AAB üret
7. signing yoksa yalnız debug/test artefact ve blocker raporla.
8. iOS Mac ve signing varsa `flutter build ipa --release` değerlendir
9. TestFlight ve Play test kanalı için güncel hesap şartlarını doğrula.
10. Gizlilik politikası, Data Safety/App Privacy, geniş fotoğraf erişimi gerekçesi, ikon ve mağaza ekran görüntülerini hazırla.

**Kabul kriteri:** CI yeşil; imzalı beta veya açık blocker; hiçbir secret commit edilmemiş.

**Hata ayıklama:** Mağaza politikası reddi olursa izinleri gizleme; gerekçeyi ve ürün kapsamını yeniden değerlendir.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `ci: prepare verified beta builds`

## ENG-30 — Son kabul ve teslim

**Planlanan gün:** 30 | **Bağımlılık:** ENG-29 | **Branch:** `feature/eng30` | **Durum:** Kod teslimi hazırlanıyor; native/cihaz/politika/signing kapıları nedeniyle yayın NO-GO — #31

**Amaç:** Yayınlanabilir beta için kanıta dayalı go/no-go kararı ver.

**Teknik bağlam:** Release gate, regression, handoff.

**İlgili dosyalar:** `README.md`, `CHANGELOG.md`, `docs/release-checklist.md`, `docs/known-issues.md` (mevcut yapıya göre uyarlanabilir).

**Uygulama sırası:**

1. Temiz checkout ile kurulum ve testleri tekrar çalıştır
2. sürüm ve commit hash kaydet.
3. İlk kullanıcı akışını gerçek cihazda baştan sona dene
4. silme testi yalnız önemsiz fotoğraflarla.
5. Tüm FR/NFR, test kanıtları, izin politikası, gizlilik ve imzalama kapılarını kontrol et.
6. Kritik açık varsa NO-GO
7. iOS blocker varsa Android-only kararını ayrı kaydet.
8. Ekip onayıyla beta dağıtımına geç
9. mağaza yükleme ve yayın için ayrıca açık onay al.
10. MVP 2 için kullanıcı geri bildirimlerini listele
11. AI kodu veya bağımlılığı ekleme.

**Kabul kriteri:** Kritik hata yok, güvenlik kapıları tamam, teslim belgeleri ve beta artefact mevcut; yayın kararı açık.

**Hata ayıklama:** Takvim bitti diye başarısız testleri kabul etme; eksikleri yeni issue olarak aç ve yayın kapısını kapalı tut.

**Teslimat:** İlgili kod, testler ve PR açıklaması. AGENTS.md kuralları geçerlidir.

**Definition of Done:**

- [ ] PR diff incelendi; kapsam dışı değişiklik ve güvenlik regresyonu yok.
- [ ] Kabul kriterini test ettim ve kanıtı docs/test-evidence.md içine yazdım.
- [ ] Analyze/test sonuçlarını kaydettim; çalıştırılmayan testleri işaretledim.
- [ ] Diff incelemesi yapıldı; açık blocker varsa sonraki bağımlı göreve geçilmedi.

**Commit önerisi:** `docs: finalize MVP1 release candidate`

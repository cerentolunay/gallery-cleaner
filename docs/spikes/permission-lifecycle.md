# ENG-08 — İzin lifecycle mantığı ve teknik test ekranı

Issue: [#9](https://github.com/cerentolunay/gallery-cleaner/issues/9). Bu teslim Android izin altyapısı, davranış kapısı ve geçici doğrulama ekranıdır. Onaylı ürün ekranı değildir; #46 tasarım kapısı, #47/#48 UI altyapısı, TR/EN ürün metinleri ve iOS doğrulaması açık kalır.

## Çalıştırma

Flutter 3.44.0 / Dart 3.12.0 ve mevcut lockfile ile:

```powershell
flutter pub get --offline --enforce-lockfile
flutter run --debug --target lib/main_permission_probe.dart -d DEVICE_ID
```

Normal lib/main.dart ve ENG-05/06 girişleri değiştirilmez. Yeni paket, native kod veya izin eklenmez. Android adaptörü photo_manager 3.12.0 kullanır; diğer platformlar açıkça unsupported, native çağrı sıfırdır. iOS ortam/fizibilitesi #8, izin adaptörü ve entegrasyonu #9 kapsamında ertelenmiştir; sorumlu @cerentolunay.

## Sözleşme ve davranış

- GalleryPermissionGateway saf Dart portudur: check/request/openSettings/manageSelectedPhotos. Fotoğraf kimliği, path, thumbnail, album veya silme yöntemi içermez; ENG-09 bunu GalleryRepository içine compose edebilir.
- Mevcut PermissionState korunur: unknown/loading/authorized/limited/denied/restricted. Loading yalnız application state'tir; native sonuç loading gelirse hata olarak kapalı kalır.
- Android check/getPermissionState yalnız okur. İstek RequestType.image ve mediaLocation=false ile kullanıcı aksiyonundan sonra yapılır. Limited full erişim diye gösterilmez; restricted/unsupported için istek açılmaz.
- Mevcut sabit plugin'in Android limited durumu API 34+ delegate'inden gelir. Manage selected photos yalnız güncel limited grant yeniden doğrulanınca presentLimited(type: image) çağırır. Cihaz/OS desteği olmayan durumda buton aktif edilmez.
- Controller her okumaya revision verir; eski async cevap, background'da tamamlanan okuma ve dispose sonrası sonuç yayınlanmaz. Refresh başlarken önceki grant kaldırılır; hata erişim vermeye dönüşmez.
- inactive/hidden/paused/detached kapıyı hemen kapatır. resumed yalnız check yapar; otomatik request veya tekrar izin penceresi yoktur.
- Bir anda tek kullanıcı aksiyonu yürür. Native popup sürerken resume, yeni mutasyon/check sonucu yayınlamaz; aksiyon bitince foreground'da yeni check yapılır. Native aksiyon sonucu tek başına erişimi açmaz.
- İzin aksiyonlarına timeout verip devam eden sistem penceresini iptal olmuş sayma. Aksiyon beklerken ikinci istek kapalıdır; kullanıcının sistem penceresini tamamlaması/iptali beklenir.
- Hatalar yalnız checkFailed/actionFailed olarak gösterilir; native hata mesajı ve medya bilgisi loglanmaz. Bilinen yeni grant, aksiyon başarısız olsa da yeniden check ile doğrulanabilir; hata ve erişim durumu ayrı tutulur.

## iOS devam işi · 7 Aralık 2026

**PM kararı:** iOS izin geliştirmesi ve gerçek cihaz doğrulamasını @cerentolunay gerçekleştirecek. Mac erişimi olmadığı kullanıcı tarafından doğrulandı; çalışma sonraya ertelendi. Native derleme ve cihaz testleri **BLOCKED — Mac/Xcode erişimi yok**. Bu karar Android'de tamamlanmış mantık ve testlerin durumunu değiştirmez.

Mevcut composition root yalnız Android adaptörünü bağlar; iOS unsupported kalır. iOS'ta yalnız cihaz testi değil, izin adaptörü ve Info.plist hazırlığı da eksiktir. #8 ortam/fizibilite takibidir; #9'un iOS izin kapsamı bu koşul sağlandığında devam eder. Diğer iOS görevlerinin sorumluluğu bu izin planlamasıyla değiştirilmez.

**Mac erişimi sağlanınca devam sırası:**

1. Projenin Flutter/lockfile ortamı, Xcode, geliştirme signing ve gerçek iPhone erişimini doğrula; signing işlemlerinden önce gereken açık yetkiyi al.
2. Gözden geçirilmiş ortak Android izin commit'ini taban al; iOS izin adaptörünü mevcut saf Dart porta ve provider'a bağla. NSPhotoLibraryUsageDescription ve limited seçimin açık kullanıcı aksiyonuyla yönetilmesini hazırla.
3. iOS adaptör/fake testlerini çalıştır; gerçek iPhone'da yalnız sentetik fixture ile ret, authorized/limited, seçim güncelleme, ayarlardan iptal ve foreground dönüşünü doğrula. Kişisel medya ve medya kimliği/path loglama yok.
4. Commit, cihaz/iOS/Xcode sürümü, komut ve gerçek PASS/FAIL/NOT RUN/BLOCKED sonuçlarını docs/test-evidence.md içine kaydet.

Üretim UI için #46/#47/#48 kapıları ayrıca devam eder. Bu erteleme ENG-08'in tamamlandığı veya iOS'un desteklendiği anlamına gelmez.

## UI entegrasyon sınırı ve ENG-09 teslim notu

GalleryPermissionGate görsel karar içermeyen bir lifecycle/erişim kapısıdır. Gallery yüzeyini dıştan, her zaman mount edilen noktadan sarın; lazy ListView içine koymayın. İlk mount/remount fresh check öncesinde kapalıdır. Her fresh grant erişime bağlı yerel widget state'ini yeniden oluşturur.

Gerçek galeri controller/repository okuyucuları da galleryPermissionProvider'ın grant + revision değerlerini izlemeli, eski Future sonuçlarını yok saymalı ve izin kaybında kendi cache/thumbnail state'ini bırakmalıdır. Sadece kapının bir child'ı gizlemesi global provider cache'ini temizlediği anlamına gelmez. Bu görev gerçek galeri okumaz; ENG-09 verisini bu kapıya bağlamak ayrı teslimdir.

Teknik ekran yalnız **Synthetic access marker** metnini gösterir. Bu işaret gerçek fotoğraf veya gerçek galeri sayacı değildir. İşaretin kaybolması kapının kapanma kanıtıdır; üretim galeri cache temizliği kanıtı diye sunulmaz.

## Manuel Android testi — yalnız fixture

1. Önce ekranda ENG-08 permission probe başlığını doğrula. İlk açılış check yapmalı; izin penceresi otomatik açılmamalı.
2. İzin zaten varsa Open app settings ile fotoğraf iznini İzin verme yap ve geri dön. Permission: denied, kapalı gate ve synthetic marker yokluğu beklenir; otomatik popup açılmaz.
3. Request photo access ile gerçek sistem penceresinde İzin verme seç. Denied korunur; elle yeni aksiyon olmadan tekrar popup açılmaz.
4. Tekrar Request photo access, cihazdaki Sınırlı erişime izin ver (etiket OS/OEM diline bağlı) yolu ile yalnız test için üretilmiş görselleri seç. Permission: limited, Limited access: selected photos only ve marker beklenir; full metni görünmemeli. Sistem tekrarlı retlerden sonra popup açmıyorsa tekrar tekrar isteme: Open app settings içindeki seçili fotoğraf seçeneğiyle devam et. Bu seçenek yoksa limited testini henüz tamamlandı sayma. Test teşhisinde yalnız geliştirme paketinin user-set/user-fixed ret bayrakları ADB ile temizlenebilir; bu manuel geliştirme komutu izin vermez veya uygulama verisini silmez. Uygulama kodu bu bayrakları temizlemez; ürün akışında ayarlara yönlendirme kullanılır.
5. Limited durumda Manage selected photos ile yalnız fixture seçimlerini düzenleyip bitir. Limited kalmalı, aksiyon kilidi açılmalı ve yeni check yapılmalı. Plugin/OS seçim davranışı gerçek telefonda kaydedilir; seçilmeyen eski erişimlerin iptal edildiği varsayılmaz.
6. Open app settings üzerinden tam fotoğraf erişimini verip uygulamaya dön. Authorized ve full açıklaması beklenir.
7. Yeniden ayarlardan izni kaldırıp dön. Denied, gate kapalı ve marker yok; Refresh sonrasında da otomatik popup yok.
8. Uygulamayı background/foreground yap; eski grant veya async sonuç erişimi geri açmamalı. İstek sürerken hızlı tekrar yalnız tek aksiyon üretmeli.

Gerçek izin seçimini kullanıcı yapar. Fixture için mevcut tools/create_eng05_fixtures.py üreticisiyle beş geometrik PNG oluşturulur; yeni GalleryCleaner_ENG08_Fixtures albümüne eklenir, mevcut dosya ezilmez. Test ekranı fotoğraf/albüm sorgulamadığı için uygulamaya verilen izin dışında medya okunmaz; kişisel fotoğraf seçmeyin. Sistem picker metni veya galeri içeriği dump/log edilmez. Yalnız uygulamanın sabit durum etiketleri ve ilgili permission boolean'ları kontrol edilir.

## Otomatik doğrulama

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub --target lib/main_permission_probe.dart
```

Controller testleri izin durumları, eski cevap, suspend/resume, açık kullanıcı aksiyonu, single-flight ve hata yollarını kapsar. Adapter testleri image-only argümanlarını, kapalı grant kontrolünü ve izin dışı native çağrı yapılmadığını kontrol eder. Pinned plugin presentLimited içinde dart:io Platform kullandığı için Windows unit testinde dar picker callback'i enjekte edilir; bu gerçek Android picker testi sayılmaz.

Widget testleri limited/full ayrımını, izin kaybında eski async child'ın dönmemesini, remount, duplicate action, küçük ekranda büyük yazı ve semantik etiketi kapsar. Sonuçlar ve ilk başarısız denemeler docs/test-evidence.md içinde kaydedilir.

## Resmi kaynaklar ve doğrulama sınırı

- [photo_manager 3.12.0 paket belgesi](https://pub.dev/packages/photo_manager/versions/3.12.0): permission check/request, app settings ve limited seçimi.
- [Android Selected Photos Access](https://developer.android.com/about/versions/14/changes/partial-photo-video-access): full/partial/denied ayrımı, açık kullanıcı aksiyonu ve resume'da yeniden kontrol.
- [Android permission denial](https://developer.android.com/training/permissions/requesting#handle-denial): tekrarlı ret sonrası sistem popup'ının yeniden gösterilmemesi. Gerçek cihazda sonraki tekrarlarda USER_FIXED görüldü; bayraklar temizlenmeden kısa süre açılıp kapanan activity, kullanıcının gerçek diyalog gördüğü kanıtı sayılmadı.
- [Flutter lifecycle callback](https://api.flutter.dev/flutter/widgets/WidgetsBindingObserver/didChangeAppLifecycleState.html).
- Mevcut lockfile ve kurulu photo_manager 3.12.0 kaynakları: PermissionDelegate/PermissionDelegate34 ve PhotoManager presentLimited/getPermissionState/openSetting implementasyonları okundu. Pub.dev API class ve GitHub v3.12.0 blob bağlantılarının doğrudan açılması başarısız oldu; okunmuş kaynak gibi sunulmadı.

Bu prototip üretim UI, gerçek kullanıcı araştırması, tam Android sürüm/OEM matrisi veya iOS cihaz kanıtı değildir.

## Değişen dosyalar

| Katman | Dosyalar |
|---|---|
| Domain | lib/features/gallery/domain/gallery_permission_gateway.dart |
| Veri ve composition | lib/features/gallery/data/android_gallery_permission_gateway.dart; lib/features/gallery/gallery_permission_providers.dart |
| Application | lib/features/gallery/application/gallery_permission_controller.dart |
| Presentation / test girişi | lib/features/gallery/presentation/gallery_permission_gate.dart; lib/features/gallery/presentation/gallery_permission_probe_screen.dart; lib/main_permission_probe.dart |
| Testler | test/features/gallery/android_gallery_permission_gateway_test.dart; gallery_permission_controller_test.dart; gallery_permission_gate_test.dart; support/fake_gallery_permission_gateway.dart |
| Belgeler | README.md; docs/test-evidence.md; docs/spikes/permission-lifecycle.md |

## PR açıklaması taslağı

**Başlık:** feat: add Android permission lifecycle core

**İlişki:** Refs #9. Bu kısmi teslim için otomatik kapanış anahtarı kullanılmaz; üretim permission UI ve iOS doğrulaması açık kalır.

İzin ayarlardan kaldırıldığında eski grant ve geç gelen async cevapların erişimi yeniden açmasını önleyen Android izin altyapısı ekler. Saf Dart permission portu, image-only photo_manager adaptörü ve Riverpod controller; kullanıcı aksiyonuyla request/settings/reselection, resume'da salt okunur kontrol ve tek aktif sistem aksiyonu sağlar. Limited durum tam erişim diye gösterilmez.

Davranış kapısı ve ayrı main_permission_probe girişi ürün tasarımından bağımsız doğrulama içindir. Normal uygulama girişi, ENG-05/06, native kod ve lockfile korunur. Galeri/thumbnail okuma veya silme içermez.

**Doğrulama:** SM-A336E Android 16/API 36: full/limited ayrımı, fixture ile seçim genişletme, gerçek ayarlardan iptal, Refresh ve denied durumunda aynı süreçte Home/dönüş PASS. Format 49 dosya/0 değişiklik; analyze temiz; 84/84 test (40 yeni); debug APK başarılı. Cihaz sonuçları ve ilk başarısız koşuların düzeltmeleri docs/test-evidence.md ENG-08 bölümünde ayrıştırılmıştır.

**Açık sınırlar:** #46 tasarım onayı, #47/#48 ortak UI ve TR/EN ekranları; iOS izin kapsamı #8/#9 (PM @cerentolunay; Mac/Xcode erişimi yok, ertelendi); Android sürüm/OEM matrisi; ENG-09 gerçek galeri okuyucusunun permission revision/cache entegrasyonu. Native picker davranışı fake testten çıkarılamaz. Schema/bağımlılık migrasyonu yok; ayrı test girişini kullanmamak prototipi devre dışı bırakır.

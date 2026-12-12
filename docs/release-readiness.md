# ENG-29 — CI ve beta hazırlığı taslağı

12 Aralık 2026. **Yayın kararı: NO-GO.** Bu klasörde yalnız hazırlanmış kaynak
dosyalar vardır. Workflow `.github/workflows/ci.yml` içine eklendi; GitHub'da
çalıştırılması **NOT RUN**. Bu hazırlık signing, dağıtım veya mağaza onayı değildir.

## Hazırlanan doğrulama

`ci.yml`, PR/main push ve elle çalıştırmada read-only contents izniyle çalışacak
şekilde hazırlandı. Checkout/Java/artifact action'ları resmî release commit'lerine
pinlidir. Flutter üçüncü taraf setup action'ı olmadan resmî depodan 3.44.0
revizyonuyla alınır; Dart 3.12.0 ve framework revision kontrol edilir.

Host job lockfile'ı zorunlu tutar; Drift/l10n üretir; generated diff, format,
analyze, host test/coverage ve token kontrolü yapar. Ayrı Android job normal
`lib/main.dart` debug APK'sını ve Kotlin unit testlerini derler. Yalnız sentetik
test coverage'ı, debug APK ve SHA-256 dosyası yedi gün saklanır. DB, fixture galeri,
cihaz logu, anahtar ve tüm workspace artefact olarak yüklenmez. Secret, signing,
release job, PR yorumlama, store upload veya `pull_request_target` yoktur.

Runner image ve Java 17 patch'i tam bit düzeyinde sabit değildir. İlk gerçek CI
run'ında image/JDK/Android paket sürümleri, workflow SHA, SDK revision ve artefact
digest kaydedilmeli. SDK paket kurulumu yeni lisans onayı isterse çalışma
durdurulmalı; otomatik `yes` ile lisans kabulü eklenmedi.

Yerel taslak kontrolü: Python/PyYAML ile YAML parse **PASS**; job bağımlılığı,
40 hex action SHA'ları, contents read ve secret/release komutu bulunmaması
kontrolleri **PASS**. Flutter/Dart/Gradle ve GitHub workflow runtime **NOT RUN**.

## Açık kapılar

| Alan | Durum | Tamamlanması gereken |
|---|---|---|
| CI çalışması | NOT RUN | ENG-29 dalında workflow'u incele; gerçek kaynak commit'iyle GitHub Actions sonuç/digest kaydet. İlk Linux run'ı Windows test sonucu sayılmaz |
| Android sistem taşıma | NOT RUN | Yalnız fixture ile sistem iptal/onay, çoklu parti, izin/favori değişimi, Activity recreation ve force-stop; UNKNOWN'da yeniden istek yok |
| Ürün taşıma kapısı | KAPALI | Native kabul kanıtı gelmeden provider'ı açma; capability kabul kanıtı değildir |
| Cihaz performans/erişilebilirlik | NOT RUN | ENG-27/28 gerçek Android profile, TalkBack, büyük yazı ve uçtan uca regresyon |
| iOS | BLOCKED | Mac/Xcode, gerçek iPhone, PhotoKit izin/limited/iCloud/trash kabulü; mevcut unsupported kapısını koru |
| Yayın kimliği | BLOCKED | PM'nin kalıcı Android applicationId/iOS bundleId, yayıncı ve marka kararı; mevcut test kimliğini yayın kimliği sayma |
| Sürüm | TASLAK | `0.1.0+1` mevcut kaynak değeri; her mağaza yüklemesi için uygun artan build numarası ve CHANGELOG onayı |
| Release signing | BLOCKED | Hesap sahibi kontrollü upload key/Play App Signing; Git dışı anahtarlar, izinli release iş akışı. Anahtar üretilmedi/okunmadı |
| Mağaza izin politikası | BLOCKED | READ_MEDIA_IMAGES temel işlev gerekçesi; declaration ve konsol incelemesi; izin onayı garanti edilmez |
| Hesap test koşulları | BLOCKED | Play hesap türü/oluşturma tarihi ve gerekli closed test kanıtı; varsayılan olarak 12/14 şartını herkese uygulama |
| Gizlilik/store listing | TASLAK | Yayıncı/iletişim, kalıcı HTTPS politika URL'si, app içi erişim, gerçek SDK audit, Data Safety/App Privacy, ikon ve sentetik ekran görüntüleri |
| iOS yükleme SDK'sı | BLOCKED | Güncel minimum Xcode 26/iOS 26 SDK kontrolü; Mac erişimi ve signing olmadan IPA kabulü yok |
| Dağıtım/yayın yetkisi | ALINMADI | İmzalama, beta dağıtımı ve mağaza yükleme öncesi ayrı açık yetki |

## Yayın sahibi için somut paket

1. ENG-29 dalında taslak CI dosyasını `.github/workflows/ci.yml` olarak inceleyip
   gerçek CI run'ını geçir; ENG-26/27/28 test kaynaklarını koru.
2. Kaynak commit'i, build modu, kapalı/açık feature gate, SHA-256 ve gerçek test
   sonucunu aynı teslim kaydına bağla. Debug APK'yı imzalı beta diye etiketleme.
3. Kalıcı kimlik, yayıncı hesabı, beta katılımcıları ve destek iletişimini PM
   belirlesin. Kimlik değişikliğinin mevcut debug kurulumundan farklı uygulama
   oluşturacağını planla; veri/native journal silme ile geçiş yapma.
4. Fotoğraf erişimi gerekçesi: temel işlev tekrar eden, kullanıcı yönlendirmeli
   albüm/tarih incelemesidir. Video, all-files veya arka plan taraması ekleme.
   Bu açıklama Play onayı değil, declaration için incelenecek taslaktır.
5. Gizlilik taslağındaki eksik yayıncı/iletişim/URL alanlarını doldur; SDK ve OS
   davranışını release artefact'ında denetle. Hesap bulunmadığı halde gereksiz
   hesap/backend/deletion endpoint'i ekleme.
6. Gerekli imza ve mağaza işlemleri için açık yetkiden sonra AAB/IPA hazırlanır.
   Bu görevde release komutu çalıştırılmadı.

Politika ve araç pinlerinin doğrulama bağlantıları [release-sources.md](release-sources.md) içindedir.

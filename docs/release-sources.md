# ENG-29 kaynak doğrulaması

Doğrulama tarihi: **12 Aralık 2026**. Resmî proje/depo ve platform belgeleri
tarayıcıyla okundu; CI, SDK, signing veya mağaza işlemi çalıştırılmadı. Bu dosya
bir CI PASS veya mağaza uygunluk kanıtı değildir. Yayın günü politikalar tekrar
kontrol edilmelidir. Aşağıdaki kısa sonuçlar kaynakların tamamının yerine geçmez.

| Konu | Doğrulanan sonuç | Birincil kaynak |
|---|---|---|
| GitHub least privilege | Workflow contents read; action tam commit SHA; kullanıcı PR koduna secret yok | [Secure use](https://docs.github.com/en/actions/reference/security/secure-use) |
| Checkout | v7.0.1 → `3d3c42e5aac5ba805825da76410c181273ba90b1`; persist-credentials false desteklenir | [Release](https://github.com/actions/checkout/releases/tag/v7.0.1), [commit](https://github.com/actions/checkout/commit/3d3c42e5aac5ba805825da76410c181273ba90b1), [README](https://github.com/actions/checkout/blob/v7.0.1/README.md) |
| Upload artifact | v7.0.2 → `cf430e030ddbb5b0abf93d22962f4752f3646cd9`; retention-days, include-hidden-files ve if-no-files-found desteklenir | [Releases](https://github.com/actions/upload-artifact/releases), [commit](https://github.com/actions/upload-artifact/commit/cf430e030ddbb5b0abf93d22962f4752f3646cd9), [README](https://github.com/actions/upload-artifact/blob/v7.0.2/README.md) |
| Java action | v6.3.0 → `d1374f8ac74474200d16ef8ecee22c7ae7a51880`; Temurin/17 desteklenir; JDK patch sürümü floating ve run logunda ayrıca kaydedilmeli | [Releases](https://github.com/actions/setup-java/releases), [commit](https://github.com/actions/setup-java/commit/d1374f8ac74474200d16ef8ecee22c7ae7a51880), [README](https://github.com/actions/setup-java/blob/v6.3.0/README.md) |
| Flutter | 3.44.0 etiketi → `559ffa3f75e7402d65a8def9c28389a9b2e6fe42`; CI resmî flutter/flutter deposunu indirir ve revizyonu kontrol eder | [Release](https://github.com/flutter/flutter/releases/tag/3.44.0), [commit](https://github.com/flutter/flutter/commit/559ffa3f75e7402d65a8def9c28389a9b2e6fe42), [SDK arşivi](https://docs.flutter.dev/install/archive) |
| Flutter Android varsayılanları | 3.44.0 kaynak kodu compile/target 36, min 24, NDK 28.2.13676358 tanımlar. Yerel SDK kaynağıyla da aynı değerler görüldü | [Sürüme bağlı FlutterExtension.kt](https://github.com/flutter/flutter/blob/3.44.0/packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt) |
| CI runner | ubuntu-24.04 imajı Android SDK ve ANDROID_HOME sağlar; imaj içeriği değişebilir, gerçek run gerekir | [GitHub runner image](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2404-Readme.md) |
| Android yayın | Kalıcı applicationId, yükselen versionCode, release upload key ve AAB gözden geçirilir. Debug APK mağaza paketi değildir | [Flutter Android yayın](https://docs.flutter.dev/deployment/android) |
| Play target API | 31 Ağustos 2026'dan itibaren yeni telefon uygulaması/güncellemesi Android 16/API 36 veya üstünü hedeflemelidir; istisna cihaz kategorileri bu ürün değildir | [Target API gereksinimi](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) |
| Geniş fotoğraf erişimi | READ_MEDIA_IMAGES için temel işlev gereksinimi ve picker alternatifinin neden yetmediği Play declaration ile incelenir; onay varsayılamaz | [Photo/video permission policy](https://support.google.com/googleplay/android-developer/answer/16558241?hl=en), [Developer policy](https://support.google.com/googleplay/android-developer/answer/18265346?hl=en) |
| Yeni kişisel Play hesabı | 13 Kasım 2023 sonrası açılan kişisel hesaplar için en az 12 kişinin kesintisiz 14 günlük closed test şartı ve production access başvurusu var; hesap türü/tarihi bilinmiyor | [Resmî test şartları](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) |
| Play veri açıklaması | Gizlilik politikası uygulama/mağazada erişilebilir olmalı; SDK davranışı ve Data Safety gerçek artefact'a göre denetlenmeli | [User Data](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en) |
| Apple SDK | 28 Nisan 2026 itibarıyla App Store Connect yüklemeleri Xcode 26+ ve iOS 26 SDK+ ile derlenmelidir; SDK sürümü ile deployment target ayrı kavramlardır | [Upcoming requirements](https://developer.apple.com/support/upcoming-requirements/), [SDK duyurusu](https://developer.apple.com/news/?id=ueeok6yw) |
| TestFlight | App Store Connect takım erişimi ve yüklenmiş beta build gerekir. İç testçiler takım üyeleridir; ilk dış build için beta App Review gerekir | [TestFlight](https://developer.apple.com/testflight/) |
| Apple privacy | App Privacy cevaplarına üçüncü taraf kod da dahildir; privacy manifest/SDK signature denetimi ayrı gerekir. “Data Not Collected” otomatik seçilemez | [App privacy details](https://developer.apple.com/app-store/app-privacy-details/) |

Repo okuması: pubspec `0.1.0+1`; Android applicationId
`test.gallerycleaner.gallery_cleaner`; compile/target/min/NDK Flutter'dan alınır;
release signing yapılandırması yok. Manifest görüntü erişimi ister; video/all-files
izni istemez. Android özel DB dizini backup/device-transfer dışlama XML'lerine
dahil. Bunlar kod okumasıdır; AAB/mağaza konsolu/gerçek cihaz doğrulaması değildir.

## Android CI bağımlılık indirmeleri · 14 Aralık 2026

- Android işi mevcut sabitlenmiş setup-java action'ının Gradle önbelleğini
  kullanır. Main önbelleğe yazar. PR işleri önbelleği okur.
  [GitHub Actions bağımlılık önbelleği](https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching)
- Android CI, Maven Central bağımlılıklarını Google Cloud'un barındırdığı
  aynadan alır. Gradle init betiği geçici GitHub çalıştırıcısına kurulur.
  [Google Cloud Maven Central aynası](https://docs.cloud.google.com/docs/buildpacks/java#google_cloud_hosted_maven_central_mirror)
  [Gradle init betiği yöntemi](https://blog.gradle.org/maven-central-mirror)

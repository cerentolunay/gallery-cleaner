# GitHub Actions tasarımı

ENG-02/29 sırasında gerçek Flutter SDK sürümü doğrulanıp workflow oluşturulur. PR ve main push tetikleyicisi; read-only contents izni; checkout ve Flutter setup action sürümleri doğrulanıp tercihen commit SHA ile pinlenir. Sıra: flutter pub get, dart format --output=none --set-exit-if-changed lib test, flutter analyze, flutter test. Native Android build ayrı job; iOS macOS runner ve signing gereksinimleri ayrı. PR job secret kullanmaz. Release job manuel onaylı ve korumalı environment üzerinden çalışır. Bu doküman çalışır workflow değildir; doğrulanmamış action veya SDK sürümü uydurmamak için YAML ENG-29 teslimatıdır.


## ENG-29 yerel uygulaması

[ci.yml](../.github/workflows/ci.yml) Flutter 3.44.0/Dart 3.12.0, lockfile,
codegen/l10n diff, format, analyze, coverage ve token kontrollerini; bağımlı job'da
Android debug APK/native unit testlerini tanımlar. Action'lar doğrulanmış tam SHA
ile pinlidir; contents read ve secretsız PR job kullanılır. Yalnız coverage/APK/digest
saklanır. Release/signing/upload job'ı yoktur. GitHub runtime NOT RUN; yerel kaynak
doğrulaması uzak yeşil CI sayılmaz. [Kaynaklar](release-sources.md).

## UI golden ortamı — 16 Aralık 2026

Swiss Modern görsel referansları sabitlenmiş Flutter 3.44.0 ve yerel Inter ile
Windows'ta üretildi. PR #81'in ilk Ubuntu koşusunda 885 test geçti, 24 golden
karşılaştırması farklı piksel çizimi nedeniyle başarısız oldu. Flutter'ın
[golden karşılaştırıcı belgesi](https://api.flutter.dev/flutter/flutter_test/GoldenFileComparator-class.html)
özel fontlu referansların işletim sistemleri arasında farklılaşabileceğini açıklar.

`verify` işi bu referansların platformuyla eşleşen `windows-2025` ve `pwsh`
kullanır; native Android derlemesi/testleri `ubuntu-24.04` üzerinde kalır.
SDK revision, lockfile, codegen diff, format, analiz, bütün host testleri,
coverage, token ve gizlilik kontrolleri korunur. Piksel toleransı artırılmaz,
golden karşılaştırması veya işlevsel test atlanmaz. Yeni referanslar aynı
SDK/font/host ortamında üretilip görsel olarak incelenmelidir.

Standart Windows ve Ubuntu runner etiketleri
[GitHub runner kaynağında](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)
doğrulandı. Bu bölüm yayın/signing işi eklemez; uzak sonuçlar PR'ın gerçek
check ve workflow kayıtlarından takip edilir.

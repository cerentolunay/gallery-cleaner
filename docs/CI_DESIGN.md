# GitHub Actions tasarımı

ENG-02/29 sırasında gerçek Flutter SDK sürümü doğrulanıp workflow oluşturulur. PR ve main push tetikleyicisi; read-only contents izni; checkout ve Flutter setup action sürümleri doğrulanıp tercihen commit SHA ile pinlenir. Sıra: flutter pub get, dart format --output=none --set-exit-if-changed lib test, flutter analyze, flutter test. Native Android build ayrı job; iOS macOS runner ve signing gereksinimleri ayrı. PR job secret kullanmaz. Release job manuel onaylı ve korumalı environment üzerinden çalışır. Bu doküman çalışır workflow değildir; doğrulanmamış action veya SDK sürümü uydurmamak için YAML ENG-29 teslimatıdır.


## ENG-29 yerel uygulaması

[ci.yml](../.github/workflows/ci.yml) Flutter 3.44.0/Dart 3.12.0, lockfile,
codegen/l10n diff, format, analyze, coverage ve token kontrollerini; bağımlı job'da
Android debug APK/native unit testlerini tanımlar. Action'lar doğrulanmış tam SHA
ile pinlidir; contents read ve secretsız PR job kullanılır. Yalnız coverage/APK/digest
saklanır. Release/signing/upload job'ı yoktur. GitHub runtime NOT RUN; yerel kaynak
doğrulaması uzak yeşil CI sayılmaz. [Kaynaklar](release-sources.md).

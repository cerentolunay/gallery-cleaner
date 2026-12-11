# ENG-14 doğrulama kapsamı

Ana kayıt: [test-evidence.md](test-evidence.md). Komutlar repository kökünde,
Flutter 3.44.0 / Dart 3.12.0 ve kilitli bağımlılıklarla çalıştırılır.

```powershell
flutter pub get
dart run build_runner build
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test
dart run tools/generate_design_tokens.dart --check
flutter build apk --debug --target integration_test/android_session_snapshot_test.dart
flutter build apk --debug --target lib/main.dart
```

Host DB testleri tekilleştirme/sıralama, canonical parent kimliğinin korunması,
yarım hazırlığın görünmemesi, storage hatasında tüm ürün yazılarının rollback'i,
iptal/commit yarışı, kaynak değişimi/cursor döngüsü, revision, bitmemiş işlem
kapısı, dosyadan yeniden açılış ve 50.000 üretilmiş metadata kaydını kapsar.
50k testi cihaz RAM/frame veya gerçek galeri performans ölçümü değildir.

Widget testleri hazırlık, tekrar başlatma kilidi, iptal sonucu bekleme, commit
kazandığında tek navigasyon, hata, izin kaybı ve ekran kapanışında iptal içerir.
TR/EN, 320×640 logical px, %200 metin, reduced motion ve iptal semantik etiketi
kontrol edilir. Normal welcome→home açılışı gerçek composition ile iki DB
factory'sini de çağırmaz. Review'dan çıkış, geçersiz pause istemeden kayıtlı
review durumunu korur.

Android hedefi fotoğraf API'si yerine sentetik `GalleryRepository` kullanır.
Üretim product/staging opener ve gerçek SQLite dosyalarıyla 123 öğe, sayfa
örtüşmesi/dedup, iptal, geçişler, close/reopen ve FK kontrolü yapar. Fixture
satırları yalnız o koşunun session kimlikleri ve sentetik canonical tuple'ları
ile temizlenir; ürün tablosuna toplu DELETE veya galeri silme yoktur.

Integration APK aynı geliştirme paketi olduğundan veriyi koruyan `adb install -r`
ile kurulur; uninstall/clear yapılmaz. Öncesinde native journal settled olmalıdır.
Driver kendi uygulamasına ait geçici VM bağlantısını kullanır. Test sonunda
normal APK aynı yöntemle geri kurulur; journal/bootstrap bütünlüğü, uygulamanın
açılması, geçici forward ve USB awake ayarının geri alınması kontrol edilir.
VM URL'si logdan redakte edilir; cihaz seri numarası ve medya metadata'sı
raporlanmaz. Debug APK'lar ve yerel loglar `build/` altında ignore edilir.

iOS build/cihaz doğrulaması Mac/Xcode yokluğu nedeniyle **BLOCKED**. TalkBack,
VoiceOver, gerçek galeride 50k benchmark, süreç öldürme kurtarması ve backup
transport restore **NOT RUN**. GitHub CI workflow'u ENG-29 kapsamında henüz yok;
yerel başarı CI veya insan PR onayı değildir.

İşlem atomikliği için [resmi Drift transaction sözleşmesi](https://drift.simonbinder.eu/dart_api/transactions/),
batch davranışı için [resmi yazma API'si](https://drift.simonbinder.eu/dart_api/writes/)
ve kurulu Drift 2.36.0 kaynakları esas alındı. Yeni paket/platform API eklenmedi.

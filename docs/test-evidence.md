# Test kanıtları

## ENG-01 · 4 Aralık 2026

- **Taban commit:** a8bf005
- **Ortam:** Windows 11 x64, Flutter 3.44.0, Dart 3.12.0, Android SDK API 36.
- **Test projesi:** Depo dışında Android hedefli geçici Flutter sayaç örneği. Depo bu commit'te ürün dokümantasyonu içeriyor.

| Komut | Durum | Sonuç |
|---|---|---|
| `git --version`, `flutter --version`, `dart --version` | **PASS** | Sürümler doğrulandı. |
| `flutter doctor -v`, `flutter devices` | Çalıştırıldı | Flutter ve Android SDK bulundu. Doctor, ek Android lisansları ve Windows masaüstü C++ araçları için uyarı verdi. |
| `flutter pub get` | **PASS** | Geçici örneğin bağımlılıkları çözüldü. |
| `flutter analyze --no-pub` | **PASS** | Analiz sorunu bulunmadı. |
| `flutter test --no-pub` | **PASS** | Sayaç widget testi geçti (1 test). |
| `gradlew.bat --version` | **PASS** | Gradle 9.1.0 ve Temurin 25.0.3 doğrulandı. |
| `flutter build apk --debug --no-pub` | **PASS** | Debug APK üretildi. `aapt dump badging` ile geçici örneğin paket kimliği doğrulandı. |
| `adb devices`, `adb install`, `adb shell am start -W`, UI Automator ve `adb shell input tap` | **PASS** | Samsung SM-A336E, Android 16 (API 36). APK kuruldu ve MainActivity açıldı. Sayaç ekranı ön planda doğrulandı. Düğmeye basıldığında sayaç 10 → 11 oldu. |
| Ürün uygulamasında analiz ve test | **NOT RUN** | Ürün Flutter projesi henüz oluşturulmadı. |
| iOS cihaz testi | **BLOCKED** | Windows ortamında Xcode ve iOS cihaz doğrulaması yapılamıyor. |

Geçici örneği yeniden oluşturmak için PowerShell'de aşağıdaki komutlar kullanılabilir. Çıktı dizini geçici bir konumdur.

```powershell
$smoke = Join-Path $env:TEMP ('gallery-cleaner-smoke-' + [guid]::NewGuid().ToString('N'))
flutter create --platforms=android --project-name gallery_cleaner_smoke $smoke
Set-Location -LiteralPath $smoke
flutter analyze
flutter test
flutter build apk --debug
adb devices
```

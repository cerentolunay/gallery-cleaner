# Ortam kaydı

## ENG-01 · 4 Aralık 2026

| Bileşen | Doğrulanan sürüm |
|---|---|
| İşletim sistemi | Windows 11 26H2, x64, 10.0.26300.10075 |
| Git | 2.52.0.windows.1 |
| Flutter / Dart | Flutter 3.44.0 stable / Dart 3.12.0 |
| Java / Gradle | Temurin 25.0.3 / Gradle 9.1.0 |
| Android SDK | Platform API 36 rev. 2, Build Tools 36.0.0, Command-line Tools 22.0 |
| Platform Tools / ADB | Platform Tools 37.0.3 / ADB 1.0.41 |
| Android native araçları | NDK 28.2.13676358 (r28c), CMake 3.22.1 |

Mevcut Flutter SDK'sı kullanıcıya ait bağımsız bir dizine kopyalandı. Kullanıcı PATH'ine %LOCALAPPDATA%\Flutter\sdk\bin ve %LOCALAPPDATA%\Android\Sdk\platform-tools eklendi. ANDROID_HOME, %LOCALAPPDATA%\Android\Sdk konumuna ayarlandı. Yeni terminal bu değişiklikleri alır.

Flutter Doctor SDK'yı buldu. Gerekli Android SDK lisansı kabul edildi ve debug derlemesi tamamlandı. Doctor ek Android lisansları için uyarı gösterdi. Windows masaüstü C++ bileşenleri eksik. Windows masaüstü derlemesi bu mobil doğrulamanın kapsamı dışında.

- **Android fiziksel cihaz — PASS.** Samsung SM-A336E, Android 16 (API 36). Geçici örnek kuruldu, sayaç ekranı açıldı ve artırma düğmesi cihazda doğrulandı.
- **iOS — BLOCKED.** Bu Windows ortamında Xcode ve iOS cihaz doğrulaması yapılamıyor.

Komutlar ve sonuçlar [test kanıtlarında](test-evidence.md).

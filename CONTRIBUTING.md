# Katkı ve geliştirme standardı

Tech Lead kapsamı ve ADR'leri onaylar, PR inceler. Developer implementasyon, debugging, test ve PR'dan sorumludur. Codex destek sağlar; yayın kararı vermez.

1. Issue bağımlılıklarını ve kabul kriterlerini kontrol et.
2. `git status` ile mevcut değişiklikleri kontrol et; temiz main üzerinden `git switch -c feature/eng-NN` oluştur. Mevcut branch varsa yeniden oluşturma.
3. Küçük ve kapsamlı diff üret; ilgili testleri aynı PR'a ekle.
4. `dart format lib test`, `flutter analyze`, `flutter test` çalıştır; mevcut klasörlere göre komutları uyarla. Native değişikliklerde tam yeniden derleme yap.
5. `git diff` ve `git diff --cached` incele; yalnız ilgili dosyaları stage et. Conventional Commits kullan (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
6. PR aç; issue, test kanıtı, cihaz/OS, risk ve rollback notu ekle. Tech Lead onayı ve CI sonrası merge.

Main koruması, zorunlu PR ve CI kontrolleri repository sahibi tarafından etkinleştirilir. Kod isimleri İngilizce, dokümanlar Türkçe. SemVer ve release tag kullan. Kritik güvenlik hatasında release durur; revert uygulama kodunu geri alır, silinen kullanıcı fotoğrafını geri getirmez.

ENG-14 gibi açık bir önceki PR'a bağımlı görevde, PM sonraki işe başlamayı
istediğinde ayrı dal önceki ENG dalı üzerine kurulabilir. PR tabanı aynı bağımlı
daldır; açıklamada önceki PR ve birleştirme sırası belirtilir. Bu, bağımlılığın
tamamlandığı veya merge onayı alındığı anlamına gelmez. Önceki PR main'e girdikten
sonra yeni PR'ın tabanı main'e alınır ve diff/kontroller yeniden değerlendirilir.

Temiz checkout doğrulaması: `flutter pub get`, `dart run build_runner build`,
`flutter gen-l10n`, `dart format --output=none --set-exit-if-changed lib test integration_test test_driver`,
`flutter analyze`, `flutter test`, `dart run tools/generate_design_tokens.dart --check`.
Marka/native simge değiştiğinde ayrıca `flutter test --no-pub tools/generate_brand_assets.dart`
ile vektör, renk ve PNG dışa aktarmalarının kaynakla aynı kaldığını doğrula.
Mevcut UI golden referansları Windows/Flutter 3.44.0 üzerinde üretilir ve CI'ın
Windows doğrulama işiyle birebir karşılaştırılır. Başka işletim sisteminde
font çizimi farkını ürün hatasıyla karıştırma; [CI ortamı](docs/CI_DESIGN.md#ui-golden-ortamı--16-aralık-2026).
Generated dosya ve lockfile farkı kalmamalı; sonuçlar `docs/test-evidence.md`
içinde gerçek commit'e bağlanır. Cihaz integration hedefi normal ürün APK'sının
yerine kurulursa test sonunda normal `lib/main.dart` APK'sı `adb install -r`
ile geri yüklenir; uninstall/clear fallback kullanılmaz. Native journal'da
bekleyen veya belirsiz işlem varsa APK değiştirme adımı durdurulur.

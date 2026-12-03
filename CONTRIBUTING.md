# Katkı ve geliştirme standardı

Tech Lead kapsamı ve ADR'leri onaylar, PR inceler. Developer implementasyon, debugging, test ve PR'dan sorumludur. Codex destek sağlar; yayın kararı vermez.

1. Issue bağımlılıklarını ve kabul kriterlerini kontrol et.
2. `git status` ile mevcut değişiklikleri kontrol et; temiz main üzerinden `git switch -c feature/eng-NN` oluştur. Mevcut branch varsa yeniden oluşturma.
3. Küçük ve kapsamlı diff üret; ilgili testleri aynı PR'a ekle.
4. `dart format lib test`, `flutter analyze`, `flutter test` çalıştır; mevcut klasörlere göre komutları uyarla. Native değişikliklerde tam yeniden derleme yap.
5. `git diff` ve `git diff --cached` incele; yalnız ilgili dosyaları stage et. Conventional Commits kullan (`feat:`, `fix:`, `test:`, `docs:`, `chore:`).
6. PR aç; issue, test kanıtı, cihaz/OS, risk ve rollback notu ekle. Tech Lead onayı ve CI sonrası merge.

Main koruması, zorunlu PR ve CI kontrolleri repository sahibi tarafından etkinleştirilir. Kod isimleri İngilizce, dokümanlar Türkçe. SemVer ve release tag kullan. Kritik güvenlik hatasında release durur; revert uygulama kodunu geri alır, silinen kullanıcı fotoğrafını geri getirmez.

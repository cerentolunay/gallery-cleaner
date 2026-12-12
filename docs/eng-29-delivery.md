> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-29 — CI ve beta hazırlığı

`.github/workflows/ci.yml` PR/main/manual tetikleyicisi, `contents: read`, tam
SHA ile sabitlenmiş action'lar ve doğrulanmış Flutter 3.44.0/Dart 3.12.0 kullanır.
Host kalite kapısından sonra Android normal debug APK ve native unit test job'ı
çalışır. Yalnız coverage, APK ve digest sınırlı süreyle artefact olarak saklanır.

Değişen dosyalar: workflow, [yayın hazırlığı](release-readiness.md),
[resmî kaynak kayıtları](release-sources.md), [gizlilik taslağı](privacy-policy-draft.md).
Paket/şema/app kimliği değişmedi. Secret/signing/mağaza işlemi yoktur.

Yerel YAML ve pin denetimi ile birleşik kaynak test/derleme sonuçları son
[teslimde](eng-30-delivery.md) kaydedilir. GitHub workflow runtime **NOT RUN**;
yerel Windows başarısı Linux CI başarısı sayılmaz. İmzalı beta **BLOCKED**:
kalıcı kimlik, anahtar, hesap/politika ve cihaz kabulü gerekli. iOS **BLOCKED**.

PR taslağı: `ci: verify locked Flutter sources and retain debug artifacts`.
Değişiklik codegen/format/analyze/test/token kapılarını ve Android debug/native
test job'ını kurar; yayın job'ı eklemez. İlk gerçek CI sonucu ve platform
kapıları açık kaldığından yayın kararı NO-GO'dur.

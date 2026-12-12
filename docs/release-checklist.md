# MVP 1 kabul kontrolü

**Karar: NO-GO — mağaza/beta dağıtımına hazır kabul edilmedi.**

| Kapı | Durum | Kanıt |
|---|---|---|
| Kurtarma, kalıcı resume, sonuç/geçmiş, ayarlar kodu | Yerel geliştirme | Son [otomatik sonuçlar](eng-30-delivery.md) |
| Gereksinim/test eşleştirmesi | Hazır | [Traceability](traceability.md) |
| Birleşik kaynak kalite ve debug build | PASS | 782 host + 25 app JUnit test; codegen/format/analyze/token/debug APK ve kaynak manifesti [teslimde](eng-30-delivery.md) |
| Gerçek Android kullanıcı/sistem akışı | NOT RUN | [E2E planı](e2e-safety.md), [açıklar](known-issues.md) |
| Gerçek Android profile/TalkBack | NOT RUN | [Performans](performance.md) |
| iOS native/build/cihaz | BLOCKED | [iOS kabul planı](ios-trash-validation.md) |
| GitHub CI yeşil | NOT RUN | `.github/workflows/ci.yml` yerel; uzakta çalıştırılmadı |
| Kalıcı uygulama kimliği/sürüm/marka | BLOCKED | PM kararı gerekli; geçici kimlikler korunuyor |
| Signing/AAB/IPA | BLOCKED | Anahtar veya release komutu kullanılmadı |
| Gizlilik/izin politikası/store açıklamaları | Taslak | [Yayın hazırlığı](release-readiness.md), [gizlilik taslağı](privacy-policy-draft.md) |
| Beta dağıtımı/mağaza yükleme yetkisi | Verilmedi | Ayrı açık ekip onayı gerekli |

Yayın için P0 açıklar kapanmalı ve PM/Tech Lead somut commit/artefact üzerinden
onay vermelidir. iOS engeli sürerse Android-only beta kararı ayrıca alınır.
Kodun yerelde tamamlanması, üretim taşıma kapısını veya yayın iznini açmaz.

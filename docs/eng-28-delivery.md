> Bu belge önceki snapshot teslim kaydıdır. Güncel entegrasyon, test ve issue durumları [kapanış incelemesindedir](mvp-completion-review.md).

# ENG-28 — Host performans senaryosu teslimi

12 Aralık 2026. Yerel kaynak hazırlığı; **issue tamamlandı/yayın hazır** beyanı
değildir. ENG-25/26/27 bağımlı kaynakları çalışma dalına aktarılmalıdır.

## Dosyalar ve gerekçe

- `test/performance/large_library_test.dart`: 50.000 metadata snapshot/sayfalama/
  resume/history ve 500 parti/50.000 receipt sonuç aggregation senaryoları.
- `docs/performance.md`: tekrar komutu, ölçüm sınırları, hotspot modeli ve gerçek
  cihazda kalan profile/memory/frame adımları.
- Bu teslim notu: komut/sonuç ve risk için kayıt alanı.

Gerçek SQLite kullanılır. Kaynak metadata 50'lik sayfalarla üretilir; tam
galeriyi tutan fake liste yoktur. Süreler Stopwatch ile, kimlik/path içermeyen
JSON olarak raporlanır. Latency üst sınır assertion'ı yoktur. Üretim dosyası,
paket veya schema değiştirilmedi. Ölçümden sonra sonuç adaptöründe üyelik taraması indekslendi.

## 12 Aralık yerel ölçümü

Flutter 3.44.0 / Dart 3.12.0, Windows host, gerçek in-memory SQLite; sentetik
metadata. Baseline iki test PASS / 45.9 s; optimizasyon sonrası iki test PASS /
34.7 s. Analyze PASS / 6.3 s; sonuç/geçmiş güvenlik regresyonları 28 PASS / 14.4 s.

| Ölçüm | Önce | Sonra |
|---|---:|---:|
| 50k receipt detail medyanı (3 örnek) | 1362.531 ms | 274.154 ms |
| 50k receipt history medyanı (3 örnek) | 929.471 ms | 264.431 ms |
| İzole üyelik modeli | 12.475.500 karşılaştırma | 50.000 ekleme + 500 lookup |
| Kaynak/Review sınırı | 50 öğe × 1.000 sayfa | 50 öğe × 1.000 sayfa |

Ölçülen tekrarlı `receipts.any` yerine aynı receipt geçişinde operasyon ID kümesi
toplanır; sonraki kontrol `.contains` olur. Receipt sınıflandırması, duplicate,
verified status/boyut ve tanınmayan journal koşulları değişmez. Kaynak üyeliği
indeksleme O(receipt + operation) olur; bütün sonuç özetine sabit bellek garantisi
verilmez. Gerçek SQL süresi, Dart projection ve cache etkileri bu toplamlardadır.
Üç örneklik host gözlemi cihaz SLA/FPS veya genellenebilir hız garantisi değildir.

Loglar `build/eng28/performance.log`, `performance-after.log`; ölçüm JSON'u
`benchmark-summary.json`. Baseline adaptörünün SHA-256'sı
`4de8464fdb68a3d074019726611edb9c03a2d4c078bf7a504ae2be5dcf7dd82f`; optimize adaptör
`feab2fbde6030915726a5e1b9a0d0e886a054f9204ea1f5807b833e9e035b161`. Baseline tüm kaynak manifesti önceden
pinlenmedi; bu satırlar adapter/log karşılaştırmasıdır. Son birleşik kaynak ve
artefact manifesti ayrı ENG-30 doğrulamasında kaydedilir.

İlk fixture sözdizimi ve unused import analiz hataları düzeltildi. Gerçek Android
profile/DevTools/frame/peak-memory NOT RUN; iOS BLOCKED. NFR-02 cihaz kabulü açık.


## Risk ve PR açıklaması taslağı

50.000 sentetik metadata ile sabit snapshot ve 50'lik Review sayfalarını
doğrulayan gerçek SQLite testi ekler. Ayrı 500 parti/50.000 receipt senaryosu
üretim sonuç adaptörünün detail/history sürelerini ve üyelik indekslemesini önce/sonra ölçer. Bu değişiklik performans ölçüm altyapısıdır; cihaz frame/RAM
kanıtı, optimizasyon veya native taşıma doğrulaması değildir. Doğrulama sonuçları
gerçek çalıştırmadan sonra doldurulacaktır.

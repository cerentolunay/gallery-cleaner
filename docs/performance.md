# ENG-28 — Performans ölçüm protokolü

Bu kayıt **host/sentetik metadata** ile gerçek cihaz performansını ayrı tutar.
Windows üzerinde çalışan gerçek SQLite testi, Android/iOS frame veya bellek
profilinin yerine geçmez. Debug FPS, release performansı sayılmaz.

## Tekrarlanabilir host senaryoları

`test/performance/large_library_test.dart` iki senaryo içerir. Yalnız generated
metadata vardır; galeri izni isteme, thumbnail/orijinal fotoğraf okuma ve native
taşıma yapılmaz. SQLite `NativeDatabase.memory()` gerçek SQL/FK/transaction
motorudur; disk ve cihaz depolama gecikmesini ölçmez.

1. 50.000 metadata, kaynak başına en çok 50 referans ve 1.000 sayfayla kalıcı
   oturuma aktarılır. Staging temizliği, benzersiz/sıralı ordinal, sabit snapshot,
   yeni galeri kayıtlarının eski oturuma katılmaması ve mevcut cursor doğrulanır.
   Resume sentetik metadata'yı O(1) çözümler; fake'in doğrusal araması gerçek
   uygulama gecikmesine karıştırılmaz. Review tüm 50.000 adayı 50'şer okuyarak
   cursor gap/tekrar denetler. Geçmiş 25 sentetik tamamlanmış oturumu 20'şer
   sayfalar. Test, bütün metadata kümesini Dart listesinde tutmaz.
2. Ayrı DB'de 500 parti ve 50.000 sentetik terminal receipt oluşturulur. Üretim
   `DriftSessionResultsRepository.detail/history` üçer kez zamanlanır; doğru adet,
   doğrulanmış boyut ve bilinmeyen boyut sayıları kontrol edilir. Bu yapay başarı
   kayıtları native sistem işlemi/testi yapılmış anlamına gelmez.

JSON çıktısı yalnız senaryo/phase, adet ve mikro saniye ölçümleri içerir. Medya
kimliği, fotoğraf yolu/içeriği, session ID veya DB satırları loglanmaz. Operasyonel
test timeout'u üç dakikadır; **latency kabul eşiği yoktur**. Makine yüküne bağlı
zamanlar assertion ile PASS/FAIL yapılmaz.

```sh
flutter test test/performance/large_library_test.dart --reporter expanded --dart-define=PERF_PHASE=baseline
```

## Ölçülecek aggregation darboğazı

ENG-24 adaptöründe her parti için `receipts.any(operationId == batchId)` taraması
bulunur. 500 parti, parti başına 100 receipt ve sıralı input modelinde ilk eşleşme
aramaları **12.475.500** karşılaştırma yapar. Test bu eski döngünün izole modelini
de sayar/zamanlar. Bu sayı gerçek SQL query planının veya üretim döngüsünün
ölçülmüş invocation sayısı değildir; deterministik algoritma maliyeti modelidir.
Üretim detail/history süreleri ayrıca raporlanır; seed süresi bu ölçümlere girmez.

İkinci senaryo bilerek 50.000 küçük integer'lık baseline listesi ve üretim
adaptörünün receipt projection'ını kullanır. Sonuç adaptörüne sabit bellek
garantisi verilmez. Kaynak sayfalamasının 50'lik sınırı, sonuç aggregation'ının
RAM ölçümü olarak sunulamaz.

Baseline ölçümü sonrası receipt geçişinde operasyon üyelik kümesi uygulandı. Aynı test/fixture ve
makinede before/after ölçümü alınır; güvenlik regresyonları korunur.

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


## Gerçek cihazda kalan ölçüm

Doğrulanmış kaynak commit'i ve cihaz/OS/RAM ile `flutter run --profile -d DEVICE_ID`
başlatılır. Yalnız sentetik fixture galeri kullanılır. DevTools timeline/memory
ile ilk açılış, filtre sayfalama, uzun swipe/undo, Review ve sonuç ekranı ayrı
ölçülür. 60 Hz için 16,7 ms frame bütçesi hedeftir; host testinden sağlandı
sonucu çıkarılmaz. Isınma, başlangıç/son bellek, GC, dropped frame, cache/prefetch
sınırları ve ölçüm süresi kaydedilir. Bellek leak sonucu ancak uzun cihaz koşusu
ve ölçümle verilebilir.

Önce/sonra aynı build modu, fixture sayısı ve cihaz koşullarında karşılaştırılır.
Darboğaz görülmeden cache sınırı veya prefetch artırılmaz. Gerçek kişisel galeri
ve fotoğraf yollarını içeren DevTools/cihaz çıktıları teslim edilmez.

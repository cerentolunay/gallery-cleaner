# ENG-27 — Sentetik uçtan uca güvenlik senaryoları

13 Aralık güncellemesi: mevcut iki akış korunup üç negatif tam-app senaryosu,
native kanal fence'i, driver sonuç kontratı ve gizlilik regresyonları eklendi.
Güncel komutlar, izolasyon ve fiziksel kabul matrisi
[ENG-27 kabul kaydındadır](eng27-safety-acceptance.md). Aşağıdaki ilk koşu
sayıları önceki snapshot'a aittir. Aynı gün USB düzeltildikten sonra ayrı test
paketinde normal/offline **5/5 + 5/5** ve izin-only lifecycle kabulü tamamlandı.

## Host akışının sınırı

`test/app/mvp_flow_test.dart`, gerçek `GalleryCleanerApp`, GoRouter, Riverpod
controller/use case'leri, repository'ler ve ürün SQLite şeması üzerinden iki
senaryo çalıştırmak üzere eklenmiştir. Yalnız galeri, izin ve native trash
sınırları fake'tir. Ürün DB'si testin benzersiz geçici dizinindeki gerçek SQLite
dosyasına, snapshot staging gerçek in-memory SQLite'a bağlanır. Üç referansın
PNG önizlemesi testte çizilir; kişisel galeri, cihaz veya gerçek native kanal
kullanılmaz.

Üretimde `trashExecutionEnabledProvider=false` korunur. Test bu kapıyı yalnız
izole ProviderContainer içinde fake gateway için `true` yapar. Beklenmeyen
`app.gallery/platform.v1` çağrısı ayrıca sayılır ve hata üretir. Bu testin
başarısı kapıyı üretimde açma yetkisi veya gerçek platform kabulü değildir.

## Senaryo 1 — Açık onay ve kısmi sonuç

1. Gerçek welcome ekranından Devam, permission ekranında açık izin eylemi,
   Home → filtre → üç fixture'lı sabit oturum.
2. İlk öğeyi Tut, Undo ile aynı öğeye dön, iki öğeyi aday yap, sonuncuyu Tut.
   Beş kalıcı karar/telafi eventi ve iki aday doğrulanır.
3. Review uygulama onayını açıp Vazgeç. Native istek/capability çağrısı ve
   `trash_operation` kaydı sayısının sıfır kaldığı kontrol edilir.
4. Review'u yeniden açıkça onayla. Fake native sınırı çağrıldığı anda DB'de
   aggregate ve parti REQUESTED, oturum executing olmalıdır. Fake bir başarı ve
   bir sistem iptali sonucu döndürür; üretim orkestrasyonu bunları kaydeder.
5. Sonuç route admission'ıyla gerçek Result ekranı, ardından History ve salt
   okunur ayrıntı açılır. Kısmi durum ve ayrı başarı/iptal sayıları DB/UI ile
   karşılaştırılır; ikinci native istek veya galeri okuması oluşmamalıdır.

Fake cevabın `cancelled` olması gerçek Android sistem iptalinin doğrulandığı
anlamına gelmez. Bu senaryo uygulama sınırları arasındaki veri/çağrı akışını
test eder.

## Senaryo 2 — UNKNOWN, yeniden açılış ve salt okunur kontrol

Aynı gerçek UI/DB akışının açık taşıma onayı bu kez UNKNOWN döndürür. Oturumun
recoveryRequired ve yeni işlem kapısının kapalı olduğu; welcome tamamlanmasının
kalıcı olduğu kontrol edilir. Uygulama widget'ı kaldırılır, ProviderContainer ve
SQLite bağlantısı kapatılır. Aynı dosya yeni AppDatabase ve yeni controller/router
scope'u ile yeniden açılır.

Başlangıç mevcut izni ve unresolved journal'ı okur; yalnız orijinal çocuk parti
kimliği ve sabit item kümesiyle `reconcile` çağrılabilir. Yeni izin isteği veya
ikinci `requestTrash` olmamalıdır. Fake önce belirsizliği korur; kullanıcı
**İşlem durumunu kontrol et** dediğinde fake doğrulanmış başarı döndürür. Kalıcı
item/aggregate/session sonucu, verifiedAt, finishedAt, unchanged karar geçmişi
ve global kilidin çözülmesi denetlenir.

Bu bir host düzeyinde DB close/reopen + yeni uygulama scope'u senaryosudur.
İşletim sistemi force-stop'u, Activity yeniden oluşturulması veya gerçek native
journal process-death davranışı olarak sunulmaz. Fake sınırın önceki isteği
hatırlaması üretim native kalıcılığını test etmiş sayılmaz.

## Yerel çalıştırma ve kanıt

Üst ENG-23/24/25/26 kaynaklarıyla hedefli iki senaryo **PASS / 20.8 s**.
`flutter analyze --no-pub` **PASS / 6.7 s**. Loglar `build/eng27/` altındadır.
İlk analizde cihaz testlerinde eksik provider importları bulundu ve düzeltildi.
Hedefli komut:

```sh
flutter test --no-pub test/app/mvp_flow_test.dart --reporter expanded
```

Tam birleşik regresyon ve kaynak manifesti son teslimde kaydedilir. Geçici test
dosyası yalnız kendi benzersiz `gallery-mvp-e2e-` dizininde temizlenir; ürün
dosyaları ve galeriye dokunulmaz.

## Cihaz kabulü

13 Aralık yeni koşusunda gerçek izin penceresinde ret, aynı süreçte foreground
izin güncellemesi, izin-only force-stop/yeni süreç ve izin iptali PASS.
Normal/offline tam-app sentetik suite 5/5 + 5/5 ve UID-log marker denetimi PASS.
Bu koşuda gerçek sistem trash onayı/iptali ve fixture taşıma tekrarlanmadı;
değişmeyen native kaynak için önceki ENG-19 kanıtına başvurulur. Ürün/native
işlem sırasında OS process death ve gerçek medya ile tam-app kabulü NOT RUN.
Yalnız hash'i doğrulanmış üretilmiş fixture ve kullanıcıdan fixture'a özel açık
yetkiyle ilgili platform kabul planları uygulanmalıdır. Unresolved native
journal varken veri temizleme veya istek tekrarı yapılmaz.

iOS build, PhotoKit, gerçek iPhone lifecycle ve VoiceOver **BLOCKED — Mac/Xcode
ve cihaz doğrulaması yok**. Host E2E veya Android APK derlemesi bu kanıtların
yerine geçmez. Gerçek kişisel fotoğraf kullanılmaz; fotoğraf kimliği/yolu/içeriği
ürün UI/loglarına eklenmez. Testteki sentetik referanslar gerçek medya değildir.

## Statik gizlilik incelemesi

12 Aralık kaynak taramasında ürün `lib`, Android main ve iOS Runner kaynaklarında
`print/debugPrint/debugPrintStack/NSLog/Log.d-e-i-v-w` çağrısı bulunmadı.
PhotoManager logları adaptörde kapatılıyor; native journal `noBackupFilesDir`
kullanıyor. Ana manifest INTERNET istemiyor; debug/profile manifestlerinde
geliştirme izni var. Backup XML sözleşmesi mevcut otomatik testlerle korunuyor.
Bu 12 Aralık statik bulguları tek başına cihaz kabulü değildir. 13 Aralıkta
release merged manifest ve kendi UID/zaman penceresinde log marker denetimi
[ayrıca PASS oldu](eng27-safety-acceptance.md). Gerçek ağ paket yakalama ve
OS backup/restore hâlâ NOT RUN; bütün OS logları için garanti verilmez.

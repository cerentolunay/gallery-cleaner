# ENG-10 — Albüm ve tarih filtreleri

Issue #11 · feature/eng-10 · taban main 1cc9f5b. Onaylı spec 0.8, FIL / FIL-EMPTY frame'leri ve FLT kontrol sözleşmesi; token 0.2, ortak ThemeData ve GalleryAction/Notice/PhotoPreview kullanılır. Yeni paket veya native API eklenmez. Tüm yeni ürün metinleri TR/EN ARB ve l10n-key-map.json içinde; kelime eşleşmeleri copy.md içindedir.

## Davranış ve veri

Home → Yeni oturum → /filter artık gerçek FilterScreen'i açar. Seçimler sayfa taslağıdır; Geri ile atılır, galeriye yazılmaz. Albüm seçenekleri GalleryRepository.listAlbums üzerinden galleryAlbumsProvider'a gelir. Albüm null değeri açık Erişilebilir tüm fotoğraflar seçimidir; sentetik ID/sentinel ile albüm kimliklerine karıştırılmaz. Albüm yoksa veya erişilemiyorsa tüm galeriye otomatik fallback yoktur.

Tüm tarihler / Ay ve yıl / Tarih aralığı seçenekleri vardır. Takvim aralığında her iki seçilen gün dahildir: yerel ilk gün gece yarısı ve son günün ertesi takvim günü gece yarısı ayrı kurulur, sonra UTC'ye çevrilir. Üst sınır exclusive'dir. Ay filtresi sonraki ayın başlangıcında biter; 23:59:59 veya UTC anına 24 saat ekleme kullanılmaz. CalendarMidnight test seam'i 23/25 saatlik günleri paket eklemeden doğrular; bu, gerçek cihazın her IANA saat dilimiyle test edildiği iddiası değildir.

Tarihi bilinmeyen fotoğraflar yalnız tarih sınırı yokken görünür ve sonda sıralanır. Tarih filtresinde dışlanır. ENG-09'un tarih azalan + kimlik artan tie-breaker sırası ve byte/kimlik sözleşmesi korunur; native adapter SQL'i değiştirilmez. GalleryFilter değer eşitliği UTC sınırlar ve albüme dayanır.

Fotoğrafları göster açık kullanıcı eylemiyle ilk en fazla 50 sonucu yükler. ListView ile görünür satırlarda thumbnail provider kullanılır; orijinal dosya veya boyut hesabı yoktur. Devam cursor'ı varsa ilk 50'nin önizleme olduğu açıklanır. Bu teslim toplam galeri sayısı, tam pagination/prefetch/cache veya temizlik oturumu başlatmaz. ENG-11 sayfalama, ENG-14 oturum start ve ENG-15 swipe bağlantısı ayrı kalır. Geçici session, fake sayaç veya etkin native işlem düğmesi eklenmedi.

## Yarışlar, izin ve durumlar

Bir kontrol değiştiğinde eski uygulanan filtre ve sonuç/thumbnail aboneliği hemen bırakılır. Yeni arama null cursor ile başlar. Otomatik dispose family + filtre değeri değişimi eski cevapların yeni filtreye karışmasını engeller. Yükleniyor veya hatada önceki AsyncData gösterilmez.

Albüm listesi ve fotoğraflar aynı permission revision/repository scope'unu izler. İzin kapanınca bütün form/önizleme kaldırılır; yeni grant/revision (aynı limited enum olsa da) yeni taslak açar. Calendar picker yanıtı mounted + işlem generation + permission revision ile kontrol edilir; geç yanıt sorgu başlatmaz. Albüm listesi değişip seçili albüm kaybolursa alan açık uyarı verir ve Uygula pasif olur; kullanıcı yeni albüm seçer. Albüm yüklenirken seçenekler sunulmaz. Fotoğraf yüklenirken kullanıcı yeni filtre seçebilir; eski arama sonucu atılır.

Loading / albüm veya fotoğraf hatası + açık retry / başarılı boş sonuç / limited açıklaması / geçersiz seçim / readonly data ayrı görünür. Retry özel native hata metni göstermez. Reduced motion, focus, semantik yükleme ve sonuç duyurusu ortak altyapıyı kullanır. Dropdown yükseklikleri büyük yazıda esnektir. Tarih seçici Flutter'ın locale/theme alanını kullanır.

## Doğrulama

10 yeni domain + 17 widget testi: gece yarısı, UTC+3, ay/yıl sonu, artık gün, 23/25 saatlik gün, null tarih, eşit tarih sırası, boş/kayıp albüm, UTC değer eşitliği, uygulanmamış taslak, yeni filtreye eski cevabın karışmaması, null cursor, gerçek SDK aralık girişi/iptal, izin kaybında geç picker cevabı, retry, limited ve eşit-enum yeni revision, TR/EN × açık/koyu × 320px/2× yazı. Dokunuş hedefi kaçırma uyarıları testte fail kabul edilir; görünmeyen butona dokunulmuş gibi raporlanmaz.

İlk ENG-10 tesliminin birleşik suite sonucu 222/222 PASS ve statik analiz temiz. Gerçek komutlar/Android build sonucu docs/test-evidence.md içinde. 9 Aralıkta bu ekran üzerinde 15 cihaz koşusu ve gerçek izin akışları PASS; 11 Aralık güncel ENG-11/12 main tabanında 7/7 native ve 265/265 host tekrarlandı. [Tarihli Android kabulü](../android-filter-acceptance.md) önceki NOT RUN kaydını günceller. iOS build/native Windows'ta BLOCKED; TalkBack/VoiceOver ve katılımcılı test NOT RUN. ENG-08'in bu tablet için limited kabulü doğrulandı; iOS kapsamı #9 altında açık kalır.

## Tekrarlanabilir tablet kabulü

Yalnız üretilmiş ENG-05 fixture albümünü seçin; kişisel fotoğrafla test yapmayın. Aynı geliştirme kimliği install -r ile korunmalı, uygulama verisi/trash journal sıfırlanmamalı. Pending/UNKNOWN sistem işlemi varsa kurulum yapılmaz.

1. Home → Yeni oturum; albüm listesinin loading ve veri durumunu kontrol edin. İzin kendiliğinden istenmemeli.
2. Ayrılmış fixture albümünü seçip Tüm tarihler ile Fotoğrafları göster: erişime açık beş farklı fixture görünmeli. Boyut/orijinal okuma veya native trash yok.
3. Fixture'ların yerel takvim gününü aralık olarak seçin; son gün dahil olmalı. Gelecekteki boş tarih aralığı sonuç vermemeli; iptal taslağı değiştirmemeli.
4. Hızlı albüm/tarih değişimi, background/foreground ve izin kaybında eski sonuç/thumbnail kalmamalı. Albüm kaybı tüm galeriye geçirmemeli.
5. TR/EN, açık/koyu, büyük yazı ve geri tuşunu kontrol edin. Normal ürün girişi kullanılmalı; başarılı filtre önizlemesi aktif swipe/temizlik oturumu değildir.

## Kaynaklar ve geri alma

[Dart DateTime](https://api.dart.dev/dart-core/DateTime-class.html) yerel/UTC dönüşümü ve DST'de iki gece yarısının 24 saat olmayabileceğini açıklar. [Flutter showDateRangePicker](https://api.flutter.dev/flutter/material/showDateRangePicker.html) takvim bileşenleri, iptal null ve locale/theme sözleşmesi için incelendi. Kurulu Flutter 3.44 date_picker.dart / material_localizations.dart ile inputDateModeButtonLabel ve input onay davranışı ayrıca doğrulandı; güncel web belgesinden sürümde olmayan API eklenmedi.

Geri alma bu PR kodunu geri alır; DB şeması/medya/journal değişikliği yoktur. Eski UX çalışma klasörleri değiştirilmedi. Otomatik testler fiziksel cihaz veya iOS kabulü yerine geçmez.
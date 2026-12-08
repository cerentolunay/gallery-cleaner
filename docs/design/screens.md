# UX-05 · Ekran spesifikasyonları

[UX-05 #42](https://github.com/cerentolunay/gallery-cleaner/issues/42) · [Yüksek doğruluklu export](high-fidelity/index.html#swp) · [TR/EN metinleri](copy.md)

Öneri sahibi **Özgür (@ozgurdagli)**. İnceleme bekliyor. Tek sütun fotoğrafa alan bırakır; tablette içerik okunabilir bir genişlikle ortalanır. Üst ve alt güvenli alan için inset uygulanır. Uzun metin alanı genişletir ve akış dikey kaydırılabilir. Açık ve koyu örnekler aynı anlamı taşır. Durum, her zaman metinle verilir.

| ID | Yerleşim | Veri / koşullar | Eylemler | Önerilen focus sırası | Tasarım kabulü |
|---|---|---|---|---|---|
| [ONB](high-fidelity/index.html#onb) | Ortalanmış başlık, kısa açıklama ve fotoğraf örneği, ardından bir ana eylem. | Gizlilik bilgisi ve ilk kullanım durumu | Devam → PER; Çık → platform davranışı | Başlık, açıklama, Devam, Çık | Erişim istemeden önce gerekçe görünür |
| [PER](high-fidelity/index.html#per) | Tek sütun; durum metni ve erişim eylemi ayrı. | Tam, reddedilmiş, kısıtlı, restricted veya geri alınmış izin | Erişim iste/yönet; geri → önceki güvenli ekran | Başlık, durum, izin eylemi, geri | İzin otomatik tekrarlanmaz; limited erişim açıkça etiketlenir |
| [HOM](high-fidelity/index.html#hom) | Genişlik sınırlı tek sütun; kayıt varsa devam eylemi yukarıda. | Albüm ve oturum ilerlemesi, erişim durumu | Yeni oturum ya da Devam; geçmiş, ayarlar | Başlık, Devam/Yeni, Geçmiş, Ayarlar | Yükleniyor, boş ve devam durumları ayrılır |
| [FIL](high-fidelity/index.html#fil) | Albüm ve tarih alanları üst üste, ardından uygula ve geri. | Albüm, başlangıç dahil ve bitiş hariç tarih | Fotoğrafları göster → SWP; boşta filtreyi değiştir; geri → HOM | Başlık, albüm, başlangıç, bitiş, uygula, geri | Boş filtre oturum başlatmaz; geçersiz aralık etiketli hata gösterir |
| [SWP](high-fidelity/index.html#swp) | Fotoğraf oranı korunur; ilerleme ve kararlar fotoğrafın dışında. | Fotoğraf, albüm, tarih, oturum ilerlemesi ve koruma durumu | Tut/Aday; Undo, incele, atla veya duraklat | Başlık, ilerleme, fotoğraf, Tut, Aday, Undo, İncele, Duraklat | Kaydırma ve buton tek karar kaydeder. Korunan öğe aday olmaz. Beklerken kayıt tekrarlanmaz |
| [REV](high-fidelity/index.html#rev) | Satırların yanında açık çıkarma eylemi; aday sayısı ve onay adımı. | Aday listesi ve uygunluk sayısı | Listeden çıkar, tümünü iptal et, geri → SWP; açık onay → sistem | Başlık, adet, aday satırları, Onaya geç, İptal, Geri | Aday yoksa ilerleme kapalı. Liste değişince sayı güncellenir. Native onay yalnız açık onayı izler |
| [RES](high-fidelity/index.html#res) | Durum ve ayrı sonuç sayıları, ardından güvenli çıkış. | Doğrulanan, iptal ve doğrulanamayan öğe adedi; varsa potansiyel alan | Bitti, geçmiş, gerekiyorsa yalnız durumu kontrol et | Başlık, sonuç mesajı, sayılar, güvenli eylem, çıkış | UNKNOWN başarı sayılmaz. Boyut bilinmiyorsa tahmin yok. Sistem isteği tekrar gönderilmez |
| [HIS](high-fidelity/index.html#his) | Oturum satırları ve salt okunur sonuç bağlantısı. | Oturum tarihi ve doğrulanan öğeler | Oturumu görüntüle → RES; geri → önceki ekran | Başlık, son oturum, ayrıntı, geri | Sonuçlar geçmişte belirsizlik durumlarıyla birlikte korunur |
| [SET](high-fidelity/index.html#set) | Sistem/Açık/Koyu, dil ve erişim seçenekleri üst üste. | Görünüm tercihi, uygulama dili ve izin durumu | Dil, görünüm, erişim yönetimi; geri → HOM | Başlık, görünüm, dil, fotoğraf erişimi, geri | TR/EN ve tema geçişi ayrı tercihtir; sistem ayarlarından dönüşte izin kontrol edilir |

## Ekran durumlarının uygulanması

| Ekran | Pasif / yükleniyor | Hata / boş | Kısıtlı erişim |
|---|---|---|---|
| ONB | Açıklama statik. İzin isteği PER ekranındaki eylemle başlar. | Fotoğraf yüklemediği için galeri hata/boş durumu PER veya HOM’da gösterilir. | Erişim kapsamı PER’de açıklanır. |
| PER | Sistem isteği açıkken ikinci istek kapalı. | PER-DENIED ve PER-RESTRICTED. | PER-LIMITED yalnız seçili öğelerle devamı sunar; PER-REVOKED oturumu durdurur. |
| HOM | HOM-LOADING sırasında yeni oturum kapalı. | HOM-EMPTY ve PER-REVOKED güvenli çıkış sağlar. | Filtre ve devam yalnız erişilebilir öğeleri kullanır. |
| FIL | Albümler yüklenirken uygula kapalı. | FIL-EMPTY, geçersiz tarihte FLT hata metni. | Albüm seçenekleri erişilen fotoğraflarla sınırlı. |
| SWP | SWP-LOCKED eylemleri tekrar kullanılamaz. | SWP-IMAGE, SWP-MISSING, SWP-CLOUD ve SWP-DB. | Erişim kaybında PER-REVOKED ve oturum kaydı korunur. |
| REV | Uygunluk doğrulanırken onay kapalı. | REV-EMPTY, REV-ONE ve REV-CANCEL. | Görünürlük kaybı olan ve korunan öğeler sistem isteğine dahil edilmez. |
| RES | RES-BUSY sırasında ikinci sistem isteği kapalı. | RES-FAILED, RES-UNKNOWN, RES-PARTIAL ve RES-SIZE-UNKNOWN. | Salt okunur sonuç korunur. Erişim kaybı başarı kanıtı sayılmaz. |
| HIS | Yerel geçmiş yüklenirken satırlar henüz açılmaz. | İlk kullanımda geçmiş olmadığını açıkla; yerel okuma hatasında tekrar yükle veya geri dön. | Salt okunur kayıt erişim durumundan bağımsızdır. |
| SET | Sistem ayarları açıkken yeni izin çağrısı yok. | Sistem yolu erişilemiyorsa hata metni ve geri eylemi. | PER-LIMITED veya PER-REVOKED üzerinden erişimi yönet. |

## Kritik durumlar ve çıkışlar

| ID | Frame | Giriş ve güvenli çıkış |
|---|---|---|
| PER-DENIED | [Fotoğraf erişimi reddedildi](high-fidelity/index.html#per-denied) | İzin reddi → PER. Geri → güvenli önceki ekran. |
| PER-LIMITED | [Seçili fotoğraflara erişim](high-fidelity/index.html#per-limited) | Sistem sınırlı izin → PER. Devam → HOM; erişimi yönet → desteklenen sistem yolu. |
| PER-RESTRICTED | [Erişim kısıtlanmış](high-fidelity/index.html#per-restricted) | Restricted izin → PER. Sistem isteği tekrarlanmaz. Geri → güvenli önceki ekran. |
| PER-REVOKED | [Erişim değişti](high-fidelity/index.html#per-revoked) | Oturum sürerken izin kaybı → PER. Geri → HOM, oturum kaydı korunur. |
| HOM-LOADING | [Galeri hazırlanıyor](high-fidelity/index.html#hom-loading) | Açılış → yükleniyor. Sonuç → HOM veya izin ekranı. Geri → çıkış. |
| HOM-EMPTY | [Gösterilecek fotoğraf yok](high-fidelity/index.html#hom-empty) | Yetki kontrolü → boş galeri. Erişim → PER. Geri → çıkış. |
| HOM-RESUME | [Oturuma devam et](high-fidelity/index.html#hom-resume) | Kayıtlı oturum → HOM. Devam → izin ve öğe kontrolü, sonra SWP veya REV. Geri → çıkış. |
| FIL-EMPTY | [Bu filtreyle fotoğraf yok](high-fidelity/index.html#fil-empty) | FIL → boş sonuç. Değiştir → FIL. Geri → HOM. |
| SWP-IMAGE | [Önizleme yüklenemedi](high-fidelity/index.html#swp-image) | SWP → thumbnail hatası. Yenile yalnız görseli yükler. Geri/Duraklat → HOM. |
| SWP-MISSING | [Fotoğraf artık erişilebilir değil](high-fidelity/index.html#swp-missing) | SWP → öğe erişilemiyor. Adaydan çıkar. Geri → oturumu duraklat, HOM. |
| SWP-CLOUD | [Fotoğraf çevrim dışı](high-fidelity/index.html#swp-cloud) | iOS önizleme erişilemiyor → SWP. Atla → sıradaki. Geri → HOM. |
| SWP-FAVORITE | [Favori fotoğraf korunuyor](high-fidelity/index.html#swp-favorite) | Favori → SWP. Aday eylemi kapalı. Geri → HOM. |
| SWP-NO-FAVORITE | [Favori durumu bilinmiyor](high-fidelity/index.html#swp-no-favorite) | Metadata belirsiz → SWP. Aday eylemi kapalı. Geri → HOM. |
| SWP-DB | [Karar kaydedilemedi](high-fidelity/index.html#swp-db) | Yerel DB hatası → SWP. Yeniden dene yalnız yerel kaydı etkiler. Geri → HOM. |
| REV-EMPTY | [İncelenecek aday yok](high-fidelity/index.html#rev-empty) | Son aday çıkarıldı → REV. Fotoğraflar → SWP. Geri → SWP. |
| REV-CONFIRM | [2 adayla devam et?](high-fidelity/index.html#rev-confirm) | REV → uygulama onayı. Açık onay → OS-AUTH. Vazgeç veya geri → REV. |
| OS-AUTH | [Sistem onayı](high-fidelity/index.html#os-auth) | Yalnız uygulama onayı sonrası. Sistem iptali → RES-CANCELLED. Görünüm işletim sistemine ait. |
| RES-BUSY | [Sistem sonucu bekleniyor](high-fidelity/index.html#res-busy) | Sistem isteği sürüyor → RES. Geri → HOM, işlem kaydı korunur. İkinci istek kapalı. |
| RES-CANCELLED | [Sistem işlemi iptal edildi](high-fidelity/index.html#res-cancelled) | Sistem iptali → RES. Liste → REV; geri → HOM. |
| RES-FAILED | [İşlem tamamlanamadı](high-fidelity/index.html#res-failed) | Sistem hata sonucu → RES. Geri → HOM. |
| RES-PARTIAL | [Bazı öğeler işlenemedi](high-fidelity/index.html#res-partial) | Karışık sonuç → RES. Doğrulanamayan ayrıntılar yalnız okunur. Geri → HOM. |
| RES-UNKNOWN | [Bazı sonuçlar doğrulanamadı](high-fidelity/index.html#res-unknown) | Belirsiz sonuç → RES. Kontrol yalnız sorgular. Geri → HOM. |
| RES-RECOVERY | [Bekleyen işlem var](high-fidelity/index.html#res-recovery) | Kesinti sonrası HOM → RES. Kontrol → doğrulanmış veya UNKNOWN. Geri → HOM. |
| SWP-CANDIDATE | [Aday olarak işaretlendi](high-fidelity/index.html#swp-candidate) | SWP → son aday işaretlendi. Geri al → SWP. İncele → REV. |
| RES-SIZE-UNKNOWN | [Oturum sonucu](high-fidelity/index.html#res-size-unknown) | Sonuç doğrulandı, boyut bilinmiyor. Geri → HOM. |
| REV-CANCEL | [Aday listesini iptal et?](high-fidelity/index.html#rev-cancel) | REV → uygulama iptali. Onay → REV-EMPTY. Geri → REV. |
| SWP-LOCKED | [Karar kaydediliyor](high-fidelity/index.html#swp-locked) | SWP → yerel kayıt bekleniyor. Karar eylemleri pasif. Geri → güvenli duraklatma. |
| REV-ONE | [Adayları incele](high-fidelity/index.html#rev-one) | REV → bir aday çıkarıldı. Geri → SWP. |
| REV-CONFIRM-ONE | [1 adayla devam et?](high-fidelity/index.html#rev-confirm-one) | REV-ONE → ayrı uygulama onayı. Geri → REV-ONE. |
| SWP-KEPT | [Fotoğraf tutuldu](high-fidelity/index.html#swp-kept) | SWP → Tut kararı kaydedildi. Undo → SWP. İncele → REV. |

## Platform farkı

Android’de sınırlı medya erişimi destekleniyorsa seçili öğeler kullanılır; sistem ayarlarından dönüldüğünde erişim yenilenir. iOS seçili erişim ve iCloud önizlemesi, platform yeteneğine göre ayrı durumlardır. OS-AUTH bir tasarım sınır işaretidir. İzin ve native onay arayüzünü işletim sistemi sunar. Bu export gerçek cihaz veya iOS onayı kanıtı olarak sayılmaz. Geri davranışı için [navigasyon envanteri](flows.md#ekran-ve-yol-envanteri).

## Görsel kaynak

[coast.png](high-fidelity/coast.png) yerel tasarım fixture’ıdır. OpenAI’nin yerleşik imagegen aracıyla 7 Aralık 2026’da bu çalışma için üretildi. Kişisel fotoğraf, harici fotoğraf paketi, font dosyası veya ikon varlığı kullanılmadı. Ekran çekimleri aynı sentetik fotoğrafı farklı örneklerde kullanır. Bu dosyanın kapsamı ürün önizlemesidir.

Üretim istemi:

> Use case: photorealistic-natural. Asset type: synthetic sample photo for a Turkish mobile photo gallery design, not user media. Generate one full-bleed landscape photograph, 4:3 or similar, of a quiet rocky Aegean inlet and deep teal water, a wind-shaped pine branch high on the right and pale stone on the left, photographed on an ordinary phone during soft autumn morning light. Natural tonal range, subtle realistic textures, no symmetry or heavy processing. Composition visibly reads across thumbnail and large preview. No people, animals, buildings, logos, text, borders, watermarks, interface or collage.

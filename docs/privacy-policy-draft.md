# Gallery Cleaner — Gizlilik politikası taslağı

**Yayınlanmaya hazır değildir.** Hazırlık tarihi: 12 Aralık 2026. Yayıncı, iletişim,
etkinlik tarihi, hizmet verilen ülkeler ve kalıcı politika adresi henüz
belirlenmedi. Metin, mevcut MVP kaynak kodunun davranışını yayıncı incelemesine
sunar; mevzuata uygunluk veya mağaza kabulü beyanı oluşturmaz.

Yayıncı/işletmeci: **[PM tarafından doldurulacak]**  
Gizlilik iletişimi: **[Geçerli iletişim adresi]**  
Politika URL'si: **[Yayıncı tarafından barındırılan kalıcı HTTPS adresi]**  
Yürürlük tarihi: **[Onaylanan release için belirlenecek]**

## Uygulamanın işlevi

Gallery Cleaner, kullanıcının cihazındaki fotoğrafları albüm veya tarih seçimiyle
incelemesine, tutma/aday kararlarını kaydetmesine ve yarım oturumuna devam
etmesine yardımcı olur. Aday olarak işaretleme fotoğrafı silmez. Favori veya
favori durumu bilinmeyen fotoğraflar aday olarak işaretlenemez.

Sistem çöp kutusuna taşıma yalnız davranışı doğrulanmış platformda, uygulama
içi açık kullanıcı onayı ve işletim sistemi yetkilendirmesiyle kullanılabilir.
İncelenen geliştirme sürümünde bu ürün kapısı kapalıdır; iOS taşıma desteği
sunulmaz. Uygulama kalıcı silme, çöp kutusunu boşaltma veya belirsiz işlemi
otomatik tekrar gönderme yapmaz. Sistem çöp kutusunun saklama/geri yükleme
koşullarını işletim sistemi ve galeri sağlayıcısı belirler; geri yükleme garantisi
veya hemen depolama alanı kazanımı verilmez.

## Cihazda işlenen bilgiler

İzin verdiğiniz erişim kapsamında fotoğraf önizlemesi ve fotoğraf metadata'sı
işlenir. Yerel oturum kayıtları; platform medya referansı, albüm/tarih filtresi,
fotoğrafın biliniyorsa zamanı/boyutları/bayt değeri/favori durumu, sabit oturum
sırası, cursor, Tut/Aday kararları ve geri alma geçmişini içerir. Önizleme
önbelleği sınırlıdır; fotoğraf orijinalleri uygulama veritabanına kopyalanmaz.

Sistem işlemi kullanıldığında güvenli tekrar önleme ve sonucun doğrulanması için
işlem/parti referansları ile başarı, iptal, hata veya belirsizlik durumları yerel
journal'da tutulur. Belirsiz sonuç fotoğrafın silindiği anlamına gelmez. Tema,
dil ve ilk kullanım tercihleri cihazda saklanır.

## Aktarım ve üçüncü taraflar

Mevcut MVP uygulama mimarisinde fotoğraf yükleme sunucusu, kullanıcı hesabı,
reklam, abonelik, analitik veya uygulama içi takip servisi bulunmaz. Fotoğraf
içeriğini, medya kimliğini veya dosya yolunu uygulama loglarına yazmak ürün
kuralına aykırıdır. Release öncesi tüm üçüncü taraf paketler ve gerçek ağ/log
davranışı ayrıca denetlenecektir; bu taslak denetim yapılmış sayılmaz.

İşletim sistemi, galeri sağlayıcısı veya kullanıcının etkinleştirdiği iCloud/
benzeri sistem hizmetleri kendi koşullarıyla çalışabilir. Bu hizmetler uygulama
tarafından işletilen backend değildir. Sistem hizmetlerinin tüm davranışının
uygulama tarafından engellendiği veya denetlendiği iddia edilmez.

## Kontrol, saklama ve silme

Fotoğraf iznini işletim sistemi uygulama ayarlarından değiştirebilir veya
kaldırabilirsiniz. Sınırlı izin destekleniyorsa yalnız erişilebilir seçim
kullanılır. İzin kaldırıldığında önizlemeler gizlenir; bu işlem fotoğrafların
silindiği kanıtı değildir.

Geçmiş görünümünden kayıtları kaldırmak gerçek fotoğrafları veya sistem çöp
kutusunu etkilemez. Güvenli kurtarma için gereken işlem kayıtları, görünüm
geçmişi temizlense de korunabilir. Fotoğrafların cihaz galerisi içindeki
saklanması kullanıcı ve işletim sistemi kontrolündedir.

Yerel kayıtlar için belirlenmiş bir süreye dayalı otomatik imha politikası
uygulanmış değildir. Uygulama verisini işletim sisteminden temizlemek veya
uygulamayı kaldırmak yerel oturum/kurtarma bilgilerini kaybettirebilir;
fotoğrafları geri yüklemez. Devam eden/belirsiz sistem işlemi varken bunlar bir
kurtarma yöntemi olarak önerilmez. SQLite için şifreleme veya fiziksel güvenli
silme garantisi verilmez. Android özel DB dizini uygulamanın backup/device-transfer
hariç tutma kurallarına alınmıştır; iOS veri/backup davranışı henüz doğrulanmadı.

## Yayıncı incelemesi

Yayıncı; yürürlükteki mevzuata göre iletişim, kullanıcı hakları ve gerekli diğer
açıklamaları tamamlamalı; gerçek sürümün Data Safety/App Privacy cevapları ve bu
metinle tutarlı olduğunu kontrol etmelidir. Uygulamada hesap yoktur; hesap
silme hizmeti varmış gibi beyan eklenmez. Değişen veri işleme davranışları yeni
release ve politika incelemesi gerektirir.

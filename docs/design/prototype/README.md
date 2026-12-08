# UX-06 · Tıklanabilir prototip

[UX-06 #43](https://github.com/cerentolunay/gallery-cleaner/issues/43) · [Prototipi aç](index.html) · [Statik alternatif](../high-fidelity/index.html#swp) · [Akış haritası](../flows.md)

Yerel export, `index.html` dosyasını tarayıcıda açarak çalıştırılır. JavaScript, CSS ve sentetik görsel aynı depo ağacında olmalıdır. Prototip bir sekmede oturum durumunu bellekte tutar. Sekmeyi yeniden yüklemek başlangıç durumuna döndürür. USB üzerinden tablet önizlemesi kurulabilir; bu bağlantı ekip için kalıcı bir URL yerine dağıtımdan bağımsız yerel doğrulamadır.

| Deneme | İzlenecek yol |
|---|---|
| Temel oturum | Başla → Tüm örnek fotoğraflar → Yeni oturum → Fotoğrafları göster → Tut veya Aday → Adayları incele → Uygulama onayı → Sistem simülasyonu → Sonuç |
| Kaydırma ve Undo | Fotoğraf üzerinde kısa yatay hareket eşik altı iptal verir. Sağ Tut, sol Aday. Düğmeler de aynı kararı kaydeder. Undo sıralamayı ve aday listesini geri alır. |
| İzin / sınırlı erişim | İzni reddet → Erişimi yönet → Seçili örnek fotoğraflar. Filtre sonuçları üç seçili örneğe göre değişir. |
| Aday kontrolü | Review’da Çıkar bir öğeyi düşürür. Tüm adayları iptal ayrı bir seçimdir. Boş liste onaya geçemez. |
| Sistem iptali / kısmi | Uygulama onayı sonrası sistem sonucu seçilir. Kısmi için en az iki aday gerekir. Sistem iptalinden review’a dönülebilir. |
| Belirsiz / recovery | Belirsiz sonucu seç veya sonuç beklerken kesintiyi canlandır. Durumu yeniden sorgula yalnız mevcut sonucu okur. Yeni sistem isteği yoktur. |
| Duraklatma / geri | SWP’de Geri veya Duraklat, oturumu Home’a taşır. Devam kararları ve cursor’u korur. Prototip içindeki Geri kontrollü dönüşü gösterir; tarayıcı geri düğmesi tarayıcı gezinmesidir. |

Android ve iOS seçicisi, gerçek sistem onayı sınırının iki platformda da işletim sistemine ait olduğunu açıklar. Prototipteki panel bir **simülasyon** adımıdır. Sistem diyaloğunun arayüzü kopyalanmaz. Tarayıcı galeri izni, ADB isteği, gerçek silme ve yeniden deneme çağrısı yoktur. Kullanılan fotoğraf UX-05’teki [sentetik asset’tir](../screens.md#görsel-kaynak).

Güncel fixture seti yedi farklı fotoğraf içerir. İlk üç öğe aday yapılabilir. Dördüncü favori, beşinci favori durumu bilinmeyen örnektir. Her iki koruma durumunda Tut veya sağa kaydır ile devam edilir.

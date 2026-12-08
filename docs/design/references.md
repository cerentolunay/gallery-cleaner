# UX-01 · Referans incelemesi

[UX-01 #38](https://github.com/cerentolunay/gallery-cleaner/issues/38) · 7 Aralık 2026. Resmi yardım ve tasarım belgeleri masa başında incelendi. Uygulamalar cihazda çalıştırılmadı. Hedef kullanıcı hipotezleri ve tasarım çıkarımları kullanıcı görüşmesiyle doğrulanmadı. Kaynaklardan arayüz varlığı alınmadı.

| Örnek ve kaynak | Belgede gözlenen güçlü yön | Sorun veya fırsat | Gallery Cleaner için çıkarım |
|---|---|---|---|
| [Google Photos · Android silme akışı](https://support.google.com/photos/answer/6128858?co=GENIE.Platform%3DAndroid) | Birden çok öğe seçiliyor ve çöp kutusu eylemi ayrı. Yardım metni bağlı kopyaların etkisini açıklıyor. | Seçim, çöp kutusu ve bulut kapsamı kolayca birbirine karışabilir. | Seçilen aday adedini review’da göster. Adayı ayrı adımla çıkar. Yerel oturum kararını, sistem isteğini ve doğrulanmış sonucu ayrı adlandır. |
| [Files by Google · Temizleme kartı](https://support.google.com/files/answer/9713869) | Tek görev kartı ve ayrı temizleme onayı var. | Depolama miktarını ana eyleme taşımak kesin kazanım beklentisi oluşturabilir. Belgelenen kalıcı silme bu MVP’nin davranışına uygun değil. | Home’da tek sonraki eylem ve oturum devam kartı. Sonuçta doğrulanmış öğe sayısı ile varsa potansiyel alan tahminini ayrı göster. |
| [Apple Photos · Silme ve Son Silinenler](https://support.apple.com/en-gb/104967) | Sistem albümü ve eşitlenen cihazlara etki ayrı açıklanıyor. | Kullanıcı platforma bağlı bir geri yükleme garantisi varsayabilir. | Uygulama içi Undo yalnız oturum kararını geri alır. Sonuç metninde platforma bağlı sınırlamalar yazılır. Geri yükleme garantisi verilmez. |
| [Android erişilebilirlik · Views](https://developer.android.com/guide/topics/ui/accessibility/views/apps-views) | Etiketli kontroller ve en az 48 × 48 dp dokunma hedefi öneriliyor. | Sadece kaydırma veya renk üzerinden karar vermek bazı kullanıcılar için eylemi erişilemez kılar. | Kaydırma ve buton aynı kararı üretir. İki eylem de metinle tanımlanır. Küçük ekran ve büyük yazıda katlanabilen yerleşim kullanılır. |

[Ürün yönü ve hedefler](UI_UX_DESIGN_SPEC.md#1-ürün-yönü) · [Akışlar](flows.md)

## İnceleme yöntemi referansı

[Unslop · Damir Sokolovsky](https://github.com/heydamir/unslop) (CC BY 4.0, erişim 7 Aralık 2026) kullanıcının önerisiyle tasarım inceleme referansı olarak okundu. Taslaklara yansıyan çıkarımlar, her ekranda ana eylemi belirgin tutmak, yazıyı karar veya durum bilgisiyle sınırlamak ve görsel odağı fotoğrafa vermek oldu. Wireframe’ler özgün, gri tonlu ve dış varlıksızdır.
